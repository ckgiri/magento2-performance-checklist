# Magento 2 Performance Checklist

A practical, copy-paste-friendly checklist for making **Magento 2 / Adobe Commerce 2.4.x** stores fast. It covers infrastructure, caching, configuration, frontend, custom code, the database, and how to measure the results.

Each item says **what** to do and **why**, and gives the command or config path where one exists. Go through the sections in order: the first ones usually give the biggest gains.

> **Quick audit:** run [`scripts/m2-perf-audit.sh`](scripts/m2-perf-audit.sh) from your Magento root. It is read-only and checks the most common problems in a few seconds.

```bash
curl -fsSL https://raw.githubusercontent.com/ckgiri/magento2-performance-checklist/main/scripts/m2-perf-audit.sh -o m2-perf-audit.sh
bash m2-perf-audit.sh
```

---

## Contents

1. [Baseline: measure first](#1-baseline-measure-first)
2. [Mode and deployment](#2-mode-and-deployment)
3. [PHP and OPcache](#3-php-and-opcache)
4. [Full page cache (Varnish)](#4-full-page-cache-varnish)
5. [Redis or Valkey: cache and sessions](#5-redis-or-valkey-cache-and-sessions)
6. [Database (MySQL / MariaDB)](#6-database-mysql--mariadb)
7. [Search (OpenSearch)](#7-search-opensearch)
8. [Indexers, cron and message queues](#8-indexers-cron-and-message-queues)
9. [Admin configuration](#9-admin-configuration)
10. [Frontend and Core Web Vitals](#10-frontend-and-core-web-vitals)
11. [Images and media](#11-images-and-media)
12. [Web server, HTTP and CDN](#12-web-server-http-and-cdn)
13. [Extensions and custom code](#13-extensions-and-custom-code)
14. [Database housekeeping](#14-database-housekeeping)
15. [Monitoring and load testing](#15-monitoring-and-load-testing)
16. [Pre-launch checklist](#16-pre-launch-checklist)

---

## 1. Baseline: measure first

- [ ] **Record a baseline before you change anything.** Without one, you can't tell which change helped.
  - Server response time (TTFB) for: home, a category page, a product page, cart, checkout.
  - Do this both **cached** (second request) and **uncached** (add `?nocache=$RANDOM` or bypass Varnish).
  - Core Web Vitals (LCP, INP, CLS) from [PageSpeed Insights](https://pagespeed.web.dev/) and real-user data (CrUX / Search Console).
- [ ] **Profile uncached requests.** Use [Blackfire](https://www.blackfire.io/), [Tideways](https://tideways.com/), New Relic APM, or Magento's built-in profiler (`bin/magento dev:profiler:enable html`) in a non-production copy.
- [ ] **Change one thing at a time** and measure again.

**Targets to aim for:** cached TTFB under 200 ms, uncached category or product page under 1 s, LCP under 2.5 s, INP under 200 ms, CLS under 0.1.

## 2. Mode and deployment

- [ ] **Run in production mode.** Developer and default modes compile code and static files on the fly.
  ```bash
  bin/magento deploy:mode:show
  bin/magento deploy:mode:set production
  ```
- [ ] **Compile DI and generate an optimized autoloader** during every deployment:
  ```bash
  composer install --no-dev --optimize-autoloader
  bin/magento setup:di:compile
  composer dump-autoload --optimize --apcu   # --apcu only if the APCu extension is installed
  ```
- [ ] **Deploy only the locales and themes you use**, in parallel, with the compact strategy:
  ```bash
  bin/magento setup:static-content:deploy en_US -j 4 -s compact \
    --theme Magento/backend --theme Vendor/theme
  ```
- [ ] **Build on a build server, not on the live server.** Use zero-downtime deployment (for example [Deployer](https://deployer.org/) with a Magento recipe) so customers never see a half-built site or an empty cache.
- [ ] **Warm the cache after each deployment** by crawling your top URLs (sitemap or analytics top pages).
- [ ] **Never run `cache:flush` on a busy store without a reason.** Use `cache:clean` for specific types instead.

## 3. PHP and OPcache

- [ ] **Use a currently supported PHP version** for your Magento release (see the [system requirements](https://experienceleague.adobe.com/en/docs/commerce-operations/installation-guide/system-requirements)). Newer PHP versions are noticeably faster.
- [ ] **Tune OPcache** (in the PHP-FPM `php.ini`, not only the CLI one):
  ```ini
  opcache.enable=1
  opcache.memory_consumption=512
  opcache.interned_strings_buffer=32
  opcache.max_accelerated_files=130986
  opcache.validate_timestamps=0      ; production: reset OPcache on deploy instead
  opcache.consistency_checks=0
  opcache.save_comments=1            ; required by Magento
  ```
  With `validate_timestamps=0`, reload PHP-FPM (or call `opcache_reset()`) after each deployment.
- [ ] **Raise the realpath cache.** Magento includes thousands of files.
  ```ini
  realpath_cache_size=10M
  realpath_cache_ttl=7200
  ```
- [ ] **Set memory limits:** `memory_limit=2G` for the CLI (compile and deploy steps need it), and 756M or more for PHP-FPM.
- [ ] **Size PHP-FPM workers to the RAM you have.** `pm.max_children` ≈ (RAM available for PHP) ÷ (average worker memory). Use `pm = static` on dedicated servers. Too many workers cause swapping, and swapping makes everything slow.
- [ ] **Disable Xdebug in production.** Even when idle, it slows PHP down a lot.
- [ ] **Install APCu** if you use `composer dump-autoload --apcu`.

## 4. Full page cache (Varnish)

- [ ] **Use Varnish, not the built-in file cache, for full page cache.**
  ```bash
  bin/magento config:set system/full_page_cache/caching_application 2
  bin/magento varnish:vcl:generate --export-version=6 > default.vcl
  ```
  Generate the VCL for your Varnish major version, then review it before use.
- [ ] **Increase header size limits.** Large `X-Magento-Tags` headers otherwise cause 503 errors:
  ```
  -p http_resp_hdr_len=65536 -p http_resp_size=98304 -p workspace_backend=256k
  ```
- [ ] **Turn on grace mode** and point the health check at `pub/health_check.php`, so visitors get stale pages instead of errors while the backend is busy.
- [ ] **Measure your hit rate** with `varnishstat`. Aim for over 80% on catalog pages. A low hit rate usually means a `cacheable="false"` block (see [section 13](#13-extensions-and-custom-code)) or cookies and query strings breaking the cache.
- [ ] **Strip marketing query parameters** (`utm_*`, `gclid`, `fbclid`, and so on) in VCL so they don't create separate cache entries.
- [ ] **Set the FPC TTL** to match how often your catalog changes (`system/full_page_cache/ttl`; the default is 86400).
- [ ] **Check which pages are cacheable:** a product page should return `X-Magento-Cache-Debug: HIT` (in developer mode) or show `Age > 0` on the second request.

## 5. Redis or Valkey: cache and sessions

- [ ] **Store the default cache in Redis** (or Valkey), not on the filesystem.
  ```bash
  bin/magento setup:config:set --cache-backend=redis --cache-backend-redis-server=127.0.0.1 --cache-backend-redis-db=0
  ```
- [ ] **Store sessions in Redis**, in a **separate instance or database** from the cache:
  ```bash
  bin/magento setup:config:set --session-save=redis --session-save-redis-host=127.0.0.1 --session-save-redis-db=2
  ```
- [ ] **Keep sessions from being evicted.** Run sessions on their own Redis instance with enough `maxmemory`. Cache instances can use `maxmemory-policy allkeys-lru`.
- [ ] **On multiple web nodes, use the L2 cache:** a local cache on each node, kept in sync through Redis (`\Magento\Framework\Cache\Backend\RemoteSynchronizedCache`). This cuts network round-trips.
- [ ] **Preload frequently used keys and allow stale cache** (2.4.x options in `env.php`) to avoid cache stampedes when the cache is cleaned.
- [ ] **Turn on compression** for large cache entries (`compress_data` with `lz4` or `zstd` where supported).
- [ ] **Put Redis close to PHP** (same host or private network, under 1 ms latency). A remote Redis in another region cancels out its benefit.

## 6. Database (MySQL / MariaDB)

- [ ] **Use a supported MySQL or MariaDB version** for your Magento release.
- [ ] **`innodb_buffer_pool_size`:** about 60–70% of RAM on a dedicated DB server. Aim for the whole working dataset to fit in memory.
- [ ] **`innodb_buffer_pool_instances`:** 8 or more for buffer pools larger than 8 GB.
- [ ] **`innodb_log_file_size`** (or `innodb_redo_log_capacity` on MySQL 8.0.30+): large enough for write bursts during reindexing and imports, for example 1–2 GB.
- [ ] **Set `innodb_flush_log_at_trx_commit=2`** only if you accept losing up to about a second of transactions in a crash. It gives a big write speedup.
- [ ] **Set `max_connections`** above your total PHP-FPM workers plus cron and consumers.
- [ ] **Enable the slow query log** (`long_query_time=1`) and review it weekly with `pt-query-digest`.
- [ ] **Keep the DB on SSD or NVMe** storage, with low latency to the web nodes.
- [ ] **Consider a read replica** for very large stores (Adobe Commerce supports split database and replicas).

## 7. Search (OpenSearch)

- [ ] **Use OpenSearch** (or the search engine your Magento version supports) on a dedicated node or service, with enough heap (about 50% of that node's RAM, at most 31 GB).
- [ ] **Remove unused searchable attributes.** Set "Use in Search", "Use in Layered Navigation" and "Used for Sorting in Product Listing" only where needed. Each one makes indexing and queries slower.
- [ ] **Check the search engine connection** from the admin (Stores → Configuration → Catalog → Catalog Search → Test Connection).

## 8. Indexers, cron and message queues

- [ ] **Set every indexer to "Update by Schedule"**, so saving products in the admin doesn't trigger full reindexes:
  ```bash
  bin/magento indexer:set-mode schedule
  bin/magento indexer:show-mode
  ```
  Exception: `customer_grid` doesn't support schedule mode, so leave it on "Update on Save".
- [ ] **Make sure cron runs every minute:**
  ```cron
  * * * * * /usr/bin/php /var/www/magento/bin/magento cron:run 2>&1 | grep -v "Ran jobs by schedule" >> /var/www/magento/var/log/magento.cron.log
  ```
- [ ] **Check the indexers aren't stuck:** `bin/magento indexer:status`. "Reindex required" or a growing backlog means cron or a lock is broken.
- [ ] **Run queue consumers properly.** Either let cron start them (`cron_consumers_runner` in `env.php`, with `max_messages` set), or run them permanently under Supervisor/systemd. Use RabbitMQ (or ActiveMQ) instead of the MySQL queue for high-volume queues.
- [ ] **Send heavy work to queues.** Async order email, async grid indexing, bulk/async APIs (`/async/V1/...`) and mass actions.
- [ ] **Trim the cron history** so `cron_schedule` stays small (Stores → Configuration → Advanced → System → Cron: lower success and failure history lifetime).

## 9. Admin configuration

In production mode the Developer tab is hidden in the admin. Use `bin/magento config:set` instead.

| Setting | Path | Recommended |
|---|---|---|
| Asynchronous order email | `sales_email/general/async_sending` | `1` |
| Asynchronous grid indexing | `dev/grid/async_indexing` | `1` |
| Flat catalog (product) | `catalog/frontend/flat_catalog_product` | `0` (deprecated, slower with modern indexers) |
| Flat catalog (category) | `catalog/frontend/flat_catalog_category` | `0` |
| Use categories path for product URLs | `catalog/seo/product_use_categories` | `0` (fewer URL rewrites) |
| Generate "category/product" URL rewrites | `catalog/seo/generate_category_product_rewrites` | `0` (much smaller `url_rewrite` table) |
| Minify HTML | `dev/template/minify_html` | `1` |
| Minify JS | `dev/js/minify_files` | `1` |
| Minify CSS | `dev/css/minify_files` | `1` |
| Merge JS / CSS | `dev/js/merge_files`, `dev/css/merge_css_files` | `0` with HTTP/2 (test both) |
| Built-in JS bundling | `dev/js/enable_js_bundling` | `0` (creates huge bundles; see section 10) |
| Move JS to bottom | `dev/js/move_script_to_bottom` | `1` (test with your extensions) |
| Critical CSS | `dev/css/use_css_critical_path` | `1` with a real critical CSS file |
| Layered navigation product count | `catalog/layered_navigation/display_product_count` | `0` on large catalogs |

```bash
bin/magento config:set sales_email/general/async_sending 1
bin/magento config:set dev/grid/async_indexing 1
bin/magento config:set dev/js/enable_js_bundling 0
bin/magento cache:clean config
```

- [ ] **Disable modules you don't use** (for example the Inventory/MSI modules on a single-source store, or unused payment, shipping, analytics and B2B modules). Test this on staging first, because modules depend on each other.
  ```bash
  bin/magento module:status
  bin/magento module:disable Vendor_UnusedModule
  ```
- [ ] **Disable the cache types only during debugging**, never on production. `bin/magento cache:status` should show every type enabled.

## 10. Frontend and Core Web Vitals

- [ ] **Consider a lightweight theme.** [Hyvä](https://www.hyva.io/) and similar Tailwind/Alpine.js themes replace Luma's RequireJS + Knockout + jQuery stack and usually improve Core Web Vitals the most.
- [ ] **If you stay on Luma, bundle properly.** Disable Magento's built-in bundling and use advanced bundling, for example [MagePack](https://github.com/magesuite/magepack), so each page type loads only the JS it needs.
- [ ] **Speed up LCP:**
  - Preload the LCP image (hero banner or main product image) and set `fetchpriority="high"` on it.
  - Never lazy-load the LCP image.
  - Inline critical CSS and load the rest asynchronously.
  - Self-host fonts, preload the main font file, and use `font-display: swap`.
- [ ] **Improve INP:** cut the JS run on page load. Defer third-party scripts (chat, reviews, tag managers) until the user interacts or the browser is idle.
- [ ] **Prevent CLS:** set `width`/`height` (or `aspect-ratio`) on every image, banner and iframe, and reserve space for cookie banners and promo bars.
- [ ] **Audit third-party tags.** Every marketing pixel costs speed. Remove ones nobody looks at, and load the rest through a single tag manager.
- [ ] **Keep private content off cached pages.** Load customer-specific data (cart, name, wishlist) through `customer-data` sections or AJAX, never by making the page uncacheable.

## 11. Images and media

- [ ] **Serve modern formats** (WebP or AVIF) with a JPEG/PNG fallback, through the CDN, an image module, or the web server.
- [ ] **Serve images at the size they're displayed at.** Configure image sizes in your theme's `etc/view.xml` and generate them ahead of time:
  ```bash
  bin/magento catalog:images:resize
  ```
- [ ] **Lazy-load images below the fold** (`loading="lazy"`), but never the LCP image.
- [ ] **Compress uploads.** Strip metadata and recompress large originals before or after upload.
- [ ] **Serve media and static files from a CDN**, or at least directly from Nginx without going through PHP. Set the base URL for static and media files under Stores → Configuration → General → Web.

## 12. Web server, HTTP and CDN

- [ ] **Use Nginx with the official `nginx.conf.sample`** as the base. It handles static file versioning and denies access to sensitive paths.
- [ ] **Turn on HTTP/2** (and HTTP/3 where available) and TLS 1.3.
- [ ] **Turn on Brotli** (or at least gzip) for HTML, CSS, JS, SVG and JSON.
- [ ] **Cache static files for a long time.** Keep static file signing on (`dev/static/sign = 1`) and send `Cache-Control: public, max-age=31536000, immutable` for `/static/` and `/media/`.
- [ ] **Use a CDN** for static and media files, and optionally in front of Varnish for HTML (with proper purge integration).
- [ ] **Block or rate-limit bad bots and aggressive crawlers.** Uncached faceted-navigation crawling is a very common cause of high server load.
- [ ] **Serve the admin from a separate URL or node** on large stores, so heavy admin work doesn't slow down shoppers.

## 13. Extensions and custom code

- [ ] **Look for `cacheable="false"`.** One block marked this way makes the **whole page** uncacheable by Varnish:
  ```bash
  grep -rn 'cacheable="false"' app/code app/design vendor --include=*.xml | grep -v '/Magento/'
  ```
- [ ] **Audit third-party extensions.** Remove unused ones. For the rest, profile what they add per request (observers, plugins, extra queries).
- [ ] **No queries inside loops.** Load collections once, and use `addAttributeToSelect` only for the attributes you need, instead of `*`.
- [ ] **Avoid `->load()` on models in loops.** Use collections or repositories with search criteria.
- [ ] **Watch plugins on hot paths** (product loading, price calculation, layout rendering). Every `around` plugin adds overhead. Prefer `before`/`after` plugins.
- [ ] **Keep observers fast.** Move slow work (API calls, emails, exports) to a message queue.
- [ ] **Never call external APIs synchronously** during page rendering or checkout without timeouts and caching.
- [ ] **Cache expensive results** with Magento's cache (`\Magento\Framework\App\CacheInterface`) and proper cache tags.
- [ ] **Check the logs.** A `var/log/system.log` or `exception.log` that grows quickly means wasted work on every request.

## 14. Database housekeeping

- [ ] **Find your largest tables:**
  ```sql
  SELECT table_name, ROUND((data_length + index_length) / 1024 / 1024) AS size_mb
  FROM information_schema.tables WHERE table_schema = DATABASE()
  ORDER BY size_mb DESC LIMIT 20;
  ```
- [ ] **Usual suspects:** `url_rewrite`, `cron_schedule`, `customer_visitor`, `quote` / `quote_item` (old guest carts), `report_event`, `search_query`, `sales_*_grid`, `*_cl` changelog tables, and logging tables from third-party extensions.
- [ ] **Clean old quotes.** Set Stores → Configuration → Sales → Checkout → Shopping Cart → Quote Lifetime (days), and make sure the cleanup cron runs.
- [ ] **Turn off reports you don't use** (Stores → Configuration → General → Reports) so `report_event` stops growing.
- [ ] **Check the indexer changelog tables** (`*_cl`). If they keep growing, cron or `indexer_update_all_views` isn't running.
- [ ] **Back up before deleting anything.** Do cleanups on staging first.

## 15. Monitoring and load testing

- [ ] **Monitor the application:** New Relic, Tideways, Blackfire or Datadog for slow transactions, plus Sentry for errors.
- [ ] **Monitor the infrastructure:** CPU, RAM, swap, disk I/O, PHP-FPM queue length, Varnish hit rate, Redis memory and evictions, MySQL slow queries.
- [ ] **Monitor uptime and synthetic checks** for home, category, product, cart and checkout.
- [ ] **Track real-user Core Web Vitals** (CrUX / Search Console, or a RUM tool).
- [ ] **Load-test before peaks** (sales, Black Friday) on a production-like environment:
  - Generate test data with Magento's performance toolkit (`bin/magento setup:performance:generate-fixtures setup/performance-toolkit/profiles/ce/small.xml`).
  - Run [k6](https://k6.io/), [JMeter](https://jmeter.apache.org/) or [Locust](https://locust.io/) scenarios that mix browsing, search, add-to-cart and checkout.
- [ ] **Set alerts** on TTFB, error rate, and checkout conversion drops.

## 16. Pre-launch checklist

- [ ] Production mode, DI compiled, static content deployed
- [ ] OPcache tuned, `validate_timestamps=0`, Xdebug off
- [ ] Varnish active with a hit rate over 80% on catalog pages
- [ ] Redis for cache, with sessions on a separate instance
- [ ] All indexers on "Update by Schedule" (except `customer_grid`), cron running every minute
- [ ] Queue consumers running
- [ ] Async email and async grid indexing on
- [ ] No unexpected `cacheable="false"` in custom or third-party layouts
- [ ] Images resized, modern formats, LCP image preloaded
- [ ] HTTP/2, Brotli/gzip, long cache headers, CDN
- [ ] Monitoring, alerts and a load test done
- [ ] Rollback plan tested

---

## Contributing

Corrections, new tips and benchmark results are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first. Every tip should say **what**, **why**, and **how to verify it**.

## License

[MIT](LICENSE) © CK Giri

If this checklist saved you time, please ⭐ the repo so other Magento developers can find it.
