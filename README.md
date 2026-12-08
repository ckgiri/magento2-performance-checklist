<h1 align="center">⚡ Magento 2 Performance Checklist</h1>

<p align="center">
  <b>A practical, prioritized checklist for making Magento 2 / Adobe Commerce stores fast.</b><br>
  Server, caching, configuration, frontend, code and database. Every item has the command, config path or file you need.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/Magento-2.4.x-orange.svg" alt="Magento 2.4.x">
  <img src="https://img.shields.io/badge/Adobe%20Commerce-supported-red.svg" alt="Adobe Commerce">
  <a href="CONTRIBUTING.md"><img src="https://img.shields.io/badge/PRs-welcome-brightgreen.svg" alt="PRs welcome"></a>
  <a href="https://github.com/ckgiri/magento2-performance-checklist/stargazers"><img src="https://img.shields.io/github/stars/ckgiri/magento2-performance-checklist?style=social" alt="GitHub stars"></a>
</p>

---

## Why this checklist?

A slow Magento store loses sales. Every extra second of load time costs conversions, and Google uses Core Web Vitals as a ranking signal. Magento can be very fast, but only when the server, caches, configuration and code are all set up correctly, and the defaults are not.

This checklist puts everything in one place:

- ✅ **Prioritized.** Every section is rated by impact, so you start with what matters most.
- ✅ **Actionable.** Every item has the exact command, config path or file.
- ✅ **Ready-made configs** for PHP, Redis, MySQL, Varnish and Nginx in [`examples/`](examples/).
- ✅ **A read-only audit script** that finds the most common problems in seconds.
- ✅ **Troubleshooting table**: symptom → cause → fix.

**Who it's for:** Magento developers, agencies, DevOps engineers and store owners on Magento Open Source or Adobe Commerce **2.4.x**.

---

## 🚀 Quick start: audit your store in 30 seconds

Run this from your Magento root directory. The script only reads; it changes nothing.

```bash
curl -fsSL https://raw.githubusercontent.com/ckgiri/magento2-performance-checklist/main/scripts/m2-perf-audit.sh -o m2-perf-audit.sh
bash m2-perf-audit.sh
```

<details>
<summary><b>Example output</b> (shortened)</summary>

```text
Mode and deployment
  [OK]   Production mode
  [OK]   generated/code exists (DI compiled)

PHP and OPcache (CLI values; check PHP-FPM php.ini too)
  PHP 8.3.14
  [OK]   Xdebug not loaded
  [OK]   OPcache extension loaded
  [WARN] opcache.memory_consumption=128 (recommend 512)
  [OK]   opcache.save_comments=1

Cache
  [OK]   All cache types enabled
  [WARN] Full page cache is not Varnish (value: 1 built-in)
  [OK]   Redis configured in env.php (cache)
  [WARN] Sessions are not stored in Redis

Indexers and cron
  [WARN] Indexers on 'Update on Save':
           Catalog Search: Update on Save
  [OK]   Magento cron found in crontab

Admin configuration
  [WARN] Async order email: sales_email/general/async_sending=unset (recommend 1)
  [OK]   Built-in JS bundling off (dev/js/enable_js_bundling=0)

Code
  [WARN] Layouts with cacheable="false" (these pages bypass full page cache):
           app/code/Vendor/Module/view/frontend/layout/catalog_product_view.xml

Summary: 14 ok, 7 warnings, 0 failures
```
</details>

---

## 🏆 Top 10 quick wins

If you only have one afternoon, do these. Together they usually give the biggest improvement.

| # | Action | Impact | Effort | Section |
|---|---|:---:|:---:|---|
| 1 | Switch to **production mode** | 🔴 High | 🟢 Low | [§2](#2-mode-and-deployment) |
| 2 | Put **Varnish** in front for full page cache | 🔴 High | 🟡 Medium | [§4](#4-full-page-cache-varnish) |
| 3 | Move cache and sessions to **Redis** | 🔴 High | 🟢 Low | [§5](#5-redis-or-valkey-cache-and-sessions) |
| 4 | **Tune OPcache** (512 MB, `validate_timestamps=0`) | 🔴 High | 🟢 Low | [§3](#3-php-and-opcache) |
| 5 | Remove **`cacheable="false"`** from layouts | 🔴 High | 🟡 Medium | [§13](#13-extensions-and-custom-code) |
| 6 | Set indexers to **Update by Schedule** and fix cron | 🔴 High | 🟢 Low | [§8](#8-indexers-cron-and-message-queues) |
| 7 | Size **`innodb_buffer_pool_size`** correctly | 🟠 Medium-high | 🟢 Low | [§6](#6-database-mysql--mariadb) |
| 8 | Turn on **async email** and **async grid indexing** | 🟠 Medium | 🟢 Low | [§9](#9-admin-configuration) |
| 9 | **Preload the LCP image** and defer third-party JS | 🟠 Medium-high | 🟡 Medium | [§10](#10-frontend-and-core-web-vitals) |
| 10 | Serve **WebP/AVIF images** from a **CDN** | 🟠 Medium | 🟡 Medium | [§11](#11-images-and-media) |

---

## 📋 Contents

| # | Section | Impact |
|---|---|:---:|
| 1 | [Baseline: measure first](#1-baseline-measure-first) | — |
| 2 | [Mode and deployment](#2-mode-and-deployment) | 🔴 |
| 3 | [PHP and OPcache](#3-php-and-opcache) | 🔴 |
| 4 | [Full page cache (Varnish)](#4-full-page-cache-varnish) | 🔴 |
| 5 | [Redis or Valkey: cache and sessions](#5-redis-or-valkey-cache-and-sessions) | 🔴 |
| 6 | [Database (MySQL / MariaDB)](#6-database-mysql--mariadb) | 🟠 |
| 7 | [Search (OpenSearch)](#7-search-opensearch) | 🟡 |
| 8 | [Indexers, cron and message queues](#8-indexers-cron-and-message-queues) | 🔴 |
| 9 | [Admin configuration](#9-admin-configuration) | 🟠 |
| 10 | [Frontend and Core Web Vitals](#10-frontend-and-core-web-vitals) | 🔴 |
| 11 | [Images and media](#11-images-and-media) | 🟠 |
| 12 | [Web server, HTTP and CDN](#12-web-server-http-and-cdn) | 🟠 |
| 13 | [Extensions and custom code](#13-extensions-and-custom-code) | 🔴 |
| 14 | [Database housekeeping](#14-database-housekeeping) | 🟡 |
| 15 | [Monitoring and load testing](#15-monitoring-and-load-testing) | 🟠 |
| 16 | [Troubleshooting: symptom → fix](#16-troubleshooting-symptom--fix) | — |
| 17 | [Pre-launch checklist](#17-pre-launch-checklist) | — |
| — | [Ready-made config files](#-ready-made-config-files) · [FAQ](#-faq) · [Tools](#-tools) · [Further reading](#-further-reading) | |

**Impact legend:** 🔴 High · 🟠 Medium · 🟡 Low, but worth doing

---

## 1. Baseline: measure first

You can't improve what you don't measure. Record numbers before changing anything.

- [ ] **Measure server response time (TTFB)** for five key pages: home, category, product, cart, checkout.
  - **Cached:** the second request to the same URL.
  - **Uncached:** add a random query string (`?nocache=123`) or bypass Varnish.
  ```bash
  curl -s -o /dev/null -w "TTFB: %{time_starttransfer}s  Total: %{time_total}s\n" https://example.com/
  ```
- [ ] **Measure Core Web Vitals** (LCP, INP, CLS) with [PageSpeed Insights](https://pagespeed.web.dev/), and real-user data from Search Console (CrUX).
- [ ] **Profile uncached requests** with [Blackfire](https://www.blackfire.io/), [Tideways](https://tideways.com/) or New Relic APM. In a non-production copy you can also use the built-in profiler: `bin/magento dev:profiler:enable html`.
- [ ] **Change one thing at a time**, then measure again.

**Targets**

| Metric | Good | Needs work |
|---|---|---|
| TTFB (cached, Varnish) | < 200 ms | > 500 ms |
| TTFB (uncached category/product) | < 1 s | > 2 s |
| LCP | < 2.5 s | > 4 s |
| INP | < 200 ms | > 500 ms |
| CLS | < 0.1 | > 0.25 |
| Varnish hit rate (catalog pages) | > 80% | < 50% |

## 2. Mode and deployment

**Impact: 🔴 High.** Developer and default modes compile code and static files on every request.

- [ ] **Run in production mode:**
  ```bash
  bin/magento deploy:mode:show
  bin/magento deploy:mode:set production
  ```
- [ ] **Compile DI and optimize the autoloader** in every deployment:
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
- [ ] **Build on a build server, not on the live server.** Use zero-downtime deployment (for example [Deployer](https://deployer.org/) with its Magento recipe), so customers never see a half-built site.
- [ ] **Warm the cache after every deployment** by crawling your sitemap or your top 500 URLs from analytics.
- [ ] **Avoid `cache:flush` on a busy store.** Clean only the types you changed: `bin/magento cache:clean config layout`.

## 3. PHP and OPcache

**Impact: 🔴 High.** Magento loads thousands of PHP files per request. OPcache keeps them compiled in memory. 📄 Ready-made file: [`examples/php-opcache.ini`](examples/php-opcache.ini)

- [ ] **Use a supported PHP version** for your Magento release (see the [system requirements](https://experienceleague.adobe.com/en/docs/commerce-operations/installation-guide/system-requirements)). Every new PHP version is faster.
- [ ] **Tune OPcache** in the **PHP-FPM** `php.ini`, not only the CLI one:
  ```ini
  opcache.enable=1
  opcache.memory_consumption=512
  opcache.interned_strings_buffer=32
  opcache.max_accelerated_files=130986
  opcache.validate_timestamps=0      ; reload PHP-FPM after each deployment
  opcache.consistency_checks=0
  opcache.save_comments=1            ; required by Magento
  ```
- [ ] **Raise the realpath cache:** `realpath_cache_size=10M`, `realpath_cache_ttl=7200`.
- [ ] **Set memory limits:** `memory_limit=2G` for the CLI (compile and deploy steps need it), and 756M or more for PHP-FPM.
- [ ] **Size PHP-FPM workers to your RAM.** `pm.max_children` ≈ (RAM free for PHP) ÷ (average worker memory, often 80–150 MB). Use `pm = static` on dedicated servers. Too many workers cause swapping, which is worse than queueing.
- [ ] **Remove Xdebug in production.** Even when idle it slows PHP considerably.
- [ ] **Check OPcache isn't full:** if `opcache_get_status()` shows `cache_full` or a high restart count, raise `memory_consumption`.

## 4. Full page cache (Varnish)

**Impact: 🔴 High.** A cached page is served in milliseconds without PHP or the database. Without full page cache, every visitor hits PHP. 📄 Ready-made file: [`examples/varnish.service.override.conf`](examples/varnish.service.override.conf)

- [ ] **Use Varnish instead of the built-in file-based full page cache:**
  ```bash
  bin/magento config:set system/full_page_cache/caching_application 2
  bin/magento varnish:vcl:generate --export-version=6 > default.vcl
  ```
  Generate the VCL for your Varnish major version and review it before use.
- [ ] **Increase header size limits**, because large `X-Magento-Tags` headers cause 503 errors:
  `-p http_resp_hdr_len=65536 -p http_resp_size=98304 -p workspace_backend=256k`
- [ ] **Turn on grace mode** and point the health check at `pub/health_check.php`, so visitors get a slightly old page instead of an error when the backend is slow.
- [ ] **Measure your hit rate:**
  ```bash
  varnishstat -1 -f MAIN.cache_hit -f MAIN.cache_miss
  ```
  A low hit rate usually means `cacheable="false"` blocks ([§13](#13-extensions-and-custom-code)), or cookies and query strings breaking the cache.
- [ ] **Strip marketing query parameters** (`utm_*`, `gclid`, `fbclid`, `msclkid` and others) in VCL, so they don't create separate cache entries.
- [ ] **Set the cache TTL** to match how often your catalog changes (`system/full_page_cache/ttl`; the default is 86400 seconds).
- [ ] **Check that a page is actually cached:** the second request should show an `Age` header greater than 0.
  ```bash
  curl -sI https://example.com/some-product.html | grep -iE "age|x-magento-cache|cache-control"
  ```

## 5. Redis or Valkey: cache and sessions

**Impact: 🔴 High.** A file-based cache and sessions are slow and can't be shared between servers. 📄 Ready-made files: [`examples/env.php-redis.php`](examples/env.php-redis.php), [`examples/redis.conf`](examples/redis.conf)

- [ ] **Store the default cache in Redis** (or Valkey, the open-source fork):
  ```bash
  bin/magento setup:config:set --cache-backend=redis \
    --cache-backend-redis-server=127.0.0.1 --cache-backend-redis-db=0
  ```
- [ ] **Store sessions in Redis**, on a **separate instance** from the cache:
  ```bash
  bin/magento setup:config:set --session-save=redis \
    --session-save-redis-host=127.0.0.1 --session-save-redis-port=6380 --session-save-redis-db=0
  ```
- [ ] **Don't let sessions be evicted.** On the session instance, set `maxmemory-policy noeviction`. Cache instances can use `allkeys-lru`.
- [ ] **On multiple web nodes, use the L2 cache:** a local copy on each node in `/dev/shm`, kept in sync through Redis. This removes most network round-trips. See the example file.
- [ ] **Turn on compression** for cache data (`compress_data`).
- [ ] **Raise `max_concurrency` for sessions** on busy stores. Session lock waits show up as slow AJAX calls (`customer/section/load`).
- [ ] **Keep Redis close to PHP**, with under 1 ms latency. A Redis server in another region cancels out the benefit.
- [ ] **Look at stale cache and key preloading** in Adobe's [cache documentation](https://experienceleague.adobe.com/en/docs/commerce-operations/configuration-guide/cache/level-two-cache), to avoid "cache stampedes" when the cache is cleaned.

## 6. Database (MySQL / MariaDB)

**Impact: 🟠 Medium.** This is critical for uncached pages, checkout, the admin and indexing. 📄 Ready-made file: [`examples/my.cnf`](examples/my.cnf)

- [ ] **Use a supported MySQL or MariaDB version** for your Magento release.
- [ ] **`innodb_buffer_pool_size`:** about 60–70% of RAM on a dedicated DB server. Aim for the whole working dataset to fit in memory.
- [ ] **`innodb_buffer_pool_instances`:** 8 or more for pools larger than 8 GB.
- [ ] **Redo log:** `innodb_redo_log_capacity` (MySQL 8.0.30+) or `innodb_log_file_size` set to 1–2 GB, so reindexes and imports don't stall.
- [ ] **`innodb_flush_log_at_trx_commit=2`**: much faster writes. Use it only if you accept losing up to about a second of transactions in a crash.
- [ ] **`max_connections`** must be higher than PHP-FPM workers plus cron plus consumers.
- [ ] **Turn on the slow query log** (`long_query_time=1`) and review it weekly:
  ```bash
  pt-query-digest /var/log/mysql/slow.log | head -100
  ```
- [ ] **Use SSD or NVMe storage**, with low latency between web and DB servers.
- [ ] **Large stores:** consider a read replica (Adobe Commerce supports split database and replicas).

## 7. Search (OpenSearch)

**Impact: 🟡 Low to medium.** It affects search, category pages and indexing speed.

- [ ] **Run OpenSearch** (or the engine your Magento version supports) on a dedicated node or managed service. Give it a JVM heap of about 50% of that node's RAM, at most 31 GB.
- [ ] **Remove unused searchable attributes.** Only set "Use in Search", "Use in Layered Navigation" and "Used for Sorting in Product Listing" where you really need them. Each one adds indexing and query cost.
- [ ] **Test the connection:** Stores → Configuration → Catalog → Catalog Search → **Test Connection**.

## 8. Indexers, cron and message queues

**Impact: 🔴 High.** Indexers set to "Update on Save" and a broken cron are among the most common causes of a slow admin and a stale storefront.

- [ ] **Set indexers to "Update by Schedule"**, so saving a product doesn't trigger heavy reindexing:
  ```bash
  bin/magento indexer:set-mode schedule
  bin/magento indexer:show-mode
  ```
  Exception: `customer_grid` doesn't support schedule mode.
- [ ] **Make sure cron runs every minute:**
  ```cron
  * * * * * /usr/bin/php /var/www/magento/bin/magento cron:run 2>&1 | grep -v "Ran jobs by schedule" >> /var/www/magento/var/log/magento.cron.log
  ```
- [ ] **Check indexers aren't stuck:** `bin/magento indexer:status`. "Reindex required" or a growing backlog means cron or a lock is broken.
- [ ] **Run queue consumers.** Either have cron start them (`cron_consumers_runner` in `env.php`), or run them permanently under Supervisor/systemd. Use **RabbitMQ** instead of the MySQL queue for high-volume queues.
- [ ] **Move heavy work to queues:** async order email, async grid indexing, bulk and async APIs (`/async/V1/...`), and mass actions.
- [ ] **Keep the cron history small** so `cron_schedule` doesn't grow (Stores → Configuration → Advanced → System → Cron).

## 9. Admin configuration

**Impact: 🟠 Medium.** In production mode the Developer tab is hidden in the admin. Use `bin/magento config:set`.

| Setting | Config path | Recommended | Why |
|---|---|---|---|
| Asynchronous order email | `sales_email/general/async_sending` | `1` | Checkout doesn't wait for SMTP |
| Asynchronous grid indexing | `dev/grid/async_indexing` | `1` | Faster order placement |
| Flat catalog (product) | `catalog/frontend/flat_catalog_product` | `0` | Deprecated; slower with modern indexers |
| Flat catalog (category) | `catalog/frontend/flat_catalog_category` | `0` | Same as above |
| Use categories path for product URLs | `catalog/seo/product_use_categories` | `0` | Fewer URL rewrites |
| Generate "category/product" URL rewrites | `catalog/seo/generate_category_product_rewrites` | `0` | Much smaller `url_rewrite` table |
| Minify HTML / JS / CSS | `dev/template/minify_html`, `dev/js/minify_files`, `dev/css/minify_files` | `1` | Smaller downloads |
| Merge JS / CSS | `dev/js/merge_files`, `dev/css/merge_css_files` | `0` with HTTP/2 | Test both ways |
| Built-in JS bundling | `dev/js/enable_js_bundling` | `0` | Creates huge bundles ([§10](#10-frontend-and-core-web-vitals)) |
| Move JS to bottom | `dev/js/move_script_to_bottom` | `1` | Unblocks rendering; test with your extensions |
| Critical CSS | `dev/css/use_css_critical_path` | `1` | Needs a real critical CSS file in the theme |
| Static file signing | `dev/static/sign` | `1` | Allows long browser caching |
| Layered navigation product count | `catalog/layered_navigation/display_product_count` | `0` on large catalogs | Saves queries |

```bash
bin/magento config:set sales_email/general/async_sending 1
bin/magento config:set dev/grid/async_indexing 1
bin/magento config:set dev/js/enable_js_bundling 0
bin/magento config:set catalog/seo/generate_category_product_rewrites 0
bin/magento cache:clean config
```

- [ ] **Disable modules you don't use**, for example MSI/Inventory on a single-source store, or unused payment, shipping, analytics and B2B modules. Test on staging, because modules depend on each other.
  ```bash
  bin/magento module:status
  bin/magento module:disable Vendor_UnusedModule && bin/magento setup:upgrade
  ```
- [ ] **All cache types enabled:** `bin/magento cache:status` should show `1` for every type.

## 10. Frontend and Core Web Vitals

**Impact: 🔴 High.** This is what shoppers and Google actually experience.

- [ ] **Consider a lightweight theme.** Luma loads RequireJS, Knockout and jQuery, often over 1 MB of JS. [Hyvä](https://www.hyva.io/) and similar Tailwind + Alpine.js themes usually give the biggest Core Web Vitals gain of any single change.

  | | Luma | Hyvä-style themes |
  |---|---|---|
  | JS stack | RequireJS + Knockout + jQuery | Alpine.js |
  | Typical JS size | Large (often 1 MB+) | Small (tens of KB) |
  | Extension compatibility | Everything works | Needs compatibility modules |
  | Effort | — | A theme rebuild |

- [ ] **Staying on Luma? Bundle properly.** Turn off Magento's built-in bundling and use advanced bundling, for example [MagePack](https://github.com/magesuite/magepack), so each page type loads only the JS it needs.
- [ ] **Improve LCP (Largest Contentful Paint):**
  - Preload the LCP image (hero banner or main product image) and give it `fetchpriority="high"`.
  - **Never** lazy-load the LCP image.
  - Inline critical CSS and load the rest asynchronously.
  - Self-host fonts, preload the main font file, and use `font-display: swap`.
- [ ] **Improve INP (Interaction to Next Paint):** run less JS on page load. Defer chat widgets, review widgets and tag managers until the user interacts or the browser is idle.
- [ ] **Prevent CLS (layout shift):** set `width`/`height` or `aspect-ratio` on every image, banner and iframe, and reserve space for cookie banners and promo bars.
- [ ] **Audit third-party tags.** Every marketing pixel costs speed. Remove the ones nobody uses, and load the rest through a single tag manager.
- [ ] **Keep customer data off cached HTML.** Load cart, name and wishlist through `customer-data` sections or AJAX. Never make the page uncacheable to show them.

## 11. Images and media

**Impact: 🟠 Medium.** Images are usually the heaviest part of the page.

- [ ] **Serve WebP or AVIF** with a JPEG/PNG fallback, through the CDN, an image module, or the web server.
- [ ] **Serve images at the size they're displayed at.** Set image sizes in your theme's `etc/view.xml` and generate them ahead of time:
  ```bash
  bin/magento catalog:images:resize
  ```
- [ ] **Lazy-load images below the fold** (`loading="lazy"`), but never the LCP image.
- [ ] **Compress originals.** Strip metadata and recompress large uploads (for example with `jpegoptim`, `oxipng` or `cwebp`).
- [ ] **Serve media and static files from a CDN**, or at least directly from Nginx without going through PHP. Set the base URLs under Stores → Configuration → General → Web.

## 12. Web server, HTTP and CDN

**Impact: 🟠 Medium.** 📄 Ready-made file: [`examples/nginx-performance.conf`](examples/nginx-performance.conf)

- [ ] **Start from Magento's official `nginx.conf.sample`.** It handles static file versioning, long expiry headers, and blocking sensitive paths.
- [ ] **Turn on HTTP/2** (and HTTP/3 where available) with TLS 1.3.
- [ ] **Turn on Brotli** (or at least gzip) for HTML, CSS, JS, SVG and JSON.
- [ ] **Cache static files for a long time.** Keep static file signing on, so `/static/` files can be cached for a year.
- [ ] **Use a CDN** for static and media files, and optionally for HTML in front of Varnish (with proper purge integration).
- [ ] **Block or rate-limit bad bots and aggressive crawlers.** Bots crawling uncached layered navigation (`?color=…&size=…&price=…`) are one of the most common causes of high server load. Add `Disallow` rules for filter parameters in `robots.txt` and rate-limit at the edge.
- [ ] **Separate admin traffic** on large stores (its own node or URL), so heavy admin work doesn't slow down shoppers.

## 13. Extensions and custom code

**Impact: 🔴 High.** One bad extension can undo every other optimization.

- [ ] **Find `cacheable="false"`.** A single block marked this way makes the **whole page** uncacheable:
  ```bash
  grep -rn 'cacheable="false"' app/code app/design vendor --include=*.xml | grep -v '/magento/module-'
  ```
  Magento itself uses it only on pages that should never be cached (cart, checkout, customer account). On product, category or CMS pages it's almost always a bug.
- [ ] **Audit third-party extensions.** Remove the ones you don't use. For the rest, profile what each one adds per request (observers, plugins, extra queries).
- [ ] **No database queries inside loops.** Load collections once, and select only the attributes you need instead of `addAttributeToSelect('*')`.
- [ ] **Avoid `$model->load()` in loops.** Use collections, or repositories with search criteria.
- [ ] **Watch plugins on hot paths** (product loading, prices, layout rendering). Prefer `before`/`after` plugins to `around`.
- [ ] **Keep observers fast.** Move slow work (API calls, emails, exports) to a message queue.
- [ ] **Never call external APIs synchronously** while rendering a page or during checkout without timeouts and caching.
- [ ] **Cache expensive results** with `\Magento\Framework\App\CacheInterface`, using proper cache tags.
- [ ] **Check the logs.** If `var/log/system.log` or `exception.log` grows fast, work is being wasted on every request.

## 14. Database housekeeping

**Impact: 🟡 Low to medium.** Huge tables slow down queries, backups and deployments.

- [ ] **Find your largest tables:**
  ```sql
  SELECT table_name, ROUND((data_length + index_length) / 1024 / 1024) AS size_mb
  FROM information_schema.tables WHERE table_schema = DATABASE()
  ORDER BY size_mb DESC LIMIT 20;
  ```
- [ ] **Usual suspects:** `url_rewrite`, `cron_schedule`, `customer_visitor`, `quote` / `quote_item` (old guest carts), `report_event`, `search_query`, `sales_*_grid`, `*_cl` changelog tables, and log tables from third-party extensions.
- [ ] **Clean up old carts.** Set Stores → Configuration → Sales → Checkout → Shopping Cart → **Quote Lifetime (days)** and make sure cron runs.
- [ ] **Turn off reports you don't use** (Stores → Configuration → General → Reports) so `report_event` stops growing.
- [ ] **Watch the `*_cl` tables.** If they keep growing, the `indexer_update_all_views` cron job isn't running.
- [ ] **Always back up first**, and test cleanups on staging.

## 15. Monitoring and load testing

**Impact: 🟠 Medium.** Performance gets worse over time unless you watch it.

- [ ] **Application monitoring:** New Relic, Tideways, Blackfire or Datadog for slow transactions, plus Sentry for errors.
- [ ] **Infrastructure:** CPU, RAM, swap, disk I/O, PHP-FPM queue (`listen queue`), Varnish hit rate, Redis memory and evictions, MySQL slow queries.
- [ ] **Uptime and synthetic checks** for home, category, product, cart and checkout.
- [ ] **Real-user Core Web Vitals** from Search Console / CrUX, or a RUM tool.
- [ ] **Load-test before peaks** (sales, Black Friday) on a production-like environment:
  - Generate test data: `bin/magento setup:performance:generate-fixtures setup/performance-toolkit/profiles/ce/small.xml`
  - Run [k6](https://k6.io/), [JMeter](https://jmeter.apache.org/) or [Locust](https://locust.io/) scenarios that mix browsing, search, add-to-cart and checkout.
- [ ] **Alerts** on TTFB, error rate, and drops in checkout conversion.

## 16. Troubleshooting: symptom → fix

| Symptom | Likely cause | Fix |
|---|---|---|
| Every page is slow, even repeat visits | Full page cache missing or bypassed | Varnish ([§4](#4-full-page-cache-varnish)); look for `cacheable="false"` ([§13](#13-extensions-and-custom-code)) |
| Product pages never cached, category pages are | `cacheable="false"` in a product layout | Remove it; load dynamic parts with AJAX or `customer-data` |
| Random 503 errors from Varnish | Headers too large (`X-Magento-Tags`) | Raise `http_resp_hdr_len` / `http_resp_size` |
| Slow after each deployment | Cold caches, OPcache reset | Warm the cache; deploy without downtime ([§2](#2-mode-and-deployment)) |
| Admin product save takes 30 s+ | Indexers on "Update on Save" | `bin/magento indexer:set-mode schedule` |
| Prices or stock outdated on the storefront | Cron not running, indexers stuck | Check crontab and `bin/magento indexer:status` |
| Slow `customer/section/load` AJAX calls | Session locking | Redis sessions, raise `max_concurrency` |
| Slow checkout "Place Order" | Synchronous email or grid indexing, slow payment/ERP calls | Async email and grid indexing; queue external calls |
| High CPU, low traffic in analytics | Bots crawling layered navigation | `robots.txt` rules, rate limiting, a bot filter at the CDN |
| Database CPU at 100% | Missing buffer pool memory, slow queries | Tune `innodb_buffer_pool_size`; check the slow log |
| Server swapping, sudden slowdowns | Too many PHP-FPM workers | Lower `pm.max_children` to fit RAM |
| Good lab scores, bad real-user INP | Third-party scripts on interaction | Defer and remove tags; profile in Chrome DevTools |
| `url_rewrite` table has millions of rows | Category/product URL rewrites | Set `generate_category_product_rewrites` to `0` and regenerate |

## 17. Pre-launch checklist

- [ ] Production mode, DI compiled, static content deployed
- [ ] OPcache tuned, `validate_timestamps=0`, Xdebug off
- [ ] Varnish on, hit rate over 80% on catalog pages
- [ ] Redis for cache, with sessions on a separate instance
- [ ] Indexers on "Update by Schedule" (except `customer_grid`), cron every minute
- [ ] Queue consumers running
- [ ] Async email and async grid indexing on
- [ ] No unexpected `cacheable="false"` in custom or third-party layouts
- [ ] Images resized, WebP/AVIF, LCP image preloaded
- [ ] HTTP/2, Brotli/gzip, long cache headers, CDN
- [ ] Bot protection and rate limiting
- [ ] Monitoring, alerts, and a load test done
- [ ] Rollback plan tested

---

## 📁 Ready-made config files

These are starting points: adjust them to your server size and test on staging first.

| File | What it is |
|---|---|
| [`examples/php-opcache.ini`](examples/php-opcache.ini) | PHP-FPM settings: OPcache, realpath cache, limits |
| [`examples/env.php-redis.php`](examples/env.php-redis.php) | `env.php` snippets: Redis cache, L2 cache, Redis sessions, queue consumers |
| [`examples/redis.conf`](examples/redis.conf) | Separate Redis instances for cache and sessions |
| [`examples/my.cnf`](examples/my.cnf) | MySQL/MariaDB settings for a 16 GB DB server |
| [`examples/varnish.service.override.conf`](examples/varnish.service.override.conf) | Varnish systemd override with larger header limits |
| [`examples/nginx-performance.conf`](examples/nginx-performance.conf) | Additions to `nginx.conf.sample`: HTTP/2, Brotli, buffers, rate limiting |
| [`scripts/m2-perf-audit.sh`](scripts/m2-perf-audit.sh) | Read-only audit script |

## ❓ FAQ

<details>
<summary><b>How fast can a Magento 2 store be?</b></summary>

With Varnish, cached pages are typically served in under 100–200 ms. Uncached category and product pages should load in under 1 second on well-tuned hardware. With a lightweight theme, passing Core Web Vitals on mobile is realistic.
</details>

<details>
<summary><b>Do I need Varnish if I use a CDN like Cloudflare or Fastly?</b></summary>

Adobe Commerce Cloud uses Fastly, which replaces Varnish. With a generic CDN, you still want Varnish (or another full page cache that understands Magento's cache tags and purges) at the origin. Otherwise the CDN either can't cache HTML or serves stale pages after changes.
</details>

<details>
<summary><b>Should I enable JS/CSS merging and bundling?</b></summary>

Usually not the built-in bundling: it creates a few very large files. With HTTP/2, many small files load fine. Test merging on and off for your store. For real gains, use advanced bundling (MagePack) or a lighter theme.
</details>

<details>
<summary><b>Is the flat catalog still recommended?</b></summary>

No. Adobe deprecated it, and with current indexers it usually hurts performance and causes indexing problems. Keep it off.
</details>

<details>
<summary><b>Redis or Valkey?</b></summary>

Both work with Magento's Redis cache backend. Valkey is the open-source fork made after Redis changed its license. Check which one your Magento version officially supports.
</details>

<details>
<summary><b>Is it safe to run the audit script on production?</b></summary>

Yes. It only reads configuration (`bin/magento ... :show`, `php -i`, grep) and changes nothing. It runs a few `bin/magento` commands, so it takes a few seconds of CPU.
</details>

## 🧰 Tools

| Purpose | Tools |
|---|---|
| Profiling | [Blackfire](https://www.blackfire.io/), [Tideways](https://tideways.com/), New Relic, Xdebug profiler (non-production only) |
| Frontend | [PageSpeed Insights](https://pagespeed.web.dev/), [WebPageTest](https://www.webpagetest.org/), Chrome DevTools, Lighthouse CI |
| Load testing | [k6](https://k6.io/), [JMeter](https://jmeter.apache.org/), [Locust](https://locust.io/), Magento performance toolkit |
| Database | `pt-query-digest`, [MySQLTuner](https://github.com/major/MySQLTuner-perl), slow query log |
| Magento CLI | [n98-magerun2](https://github.com/netz98/n98-magerun2) |
| Errors | [Sentry](https://sentry.io/) |
| JS bundling | [MagePack](https://github.com/magesuite/magepack) |

## 📚 Further reading

- [Adobe Commerce performance best practices](https://experienceleague.adobe.com/en/docs/commerce-operations/performance-best-practices/overview)
- [System requirements](https://experienceleague.adobe.com/en/docs/commerce-operations/installation-guide/system-requirements)
- [Configure Varnish](https://experienceleague.adobe.com/en/docs/commerce-operations/configuration-guide/cache/varnish/config-varnish)
- [Redis for cache and sessions](https://experienceleague.adobe.com/en/docs/commerce-operations/configuration-guide/cache/redis/config-redis)
- [Core Web Vitals (web.dev)](https://web.dev/articles/vitals)

## 🔗 Related checklists

- 🔒 [Magento 2 Security Checklist](https://github.com/ckgiri/magento2-security-checklist)
- 🔍 [Magento 2 SEO Checklist](https://github.com/ckgiri/magento2-seo-checklist)

---

## 🤝 Contributing

Corrections, new tips and benchmark results are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md). Every tip should say **what**, **why**, and **how to verify it**.

## 📄 License

[MIT](LICENSE) © CK Giri

<p align="center">
  <b>If this checklist made your store faster, please ⭐ star the repo</b> so other Magento developers can find it.
</p>
