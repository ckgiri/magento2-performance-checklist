#!/usr/bin/env bash
# m2-perf-audit.sh - read-only performance audit for Magento 2 / Adobe Commerce
# https://github.com/ckgiri/magento2-performance-checklist
#
# Usage: run from the Magento root directory
#   bash m2-perf-audit.sh
#
# This script changes nothing. It only reads configuration and prints findings.

set -u

MAGENTO="php bin/magento"
PASS=0; WARN=0; FAIL=0

if [ -t 1 ]; then G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'; else G=; Y=; R=; B=; N=; fi

ok()   { echo "  ${G}[OK]${N}   $1"; PASS=$((PASS+1)); }
warn() { echo "  ${Y}[WARN]${N} $1"; WARN=$((WARN+1)); }
bad()  { echo "  ${R}[FAIL]${N} $1"; FAIL=$((FAIL+1)); }
head_() { echo; echo "${B}$1${N}"; }

if [ ! -f bin/magento ] || [ ! -f app/etc/env.php ]; then
  echo "Run this script from the Magento root directory (bin/magento and app/etc/env.php not found)." >&2
  exit 1
fi

# Read a config value; prints empty string if not set.
cfg() { $MAGENTO config:show "$1" 2>/dev/null | tr -d '\r' || true; }

# ---------------------------------------------------------------- mode
head_ "Mode and deployment"
MODE=$($MAGENTO deploy:mode:show 2>/dev/null | tr -d '\r')
case "$MODE" in
  *production*) ok "Production mode" ;;
  *) bad "Not in production mode: ${MODE:-unknown}  ->  bin/magento deploy:mode:set production" ;;
esac
if [ -d generated/code ] && [ -n "$(ls -A generated/code 2>/dev/null)" ]; then
  ok "generated/code exists (DI compiled)"
else
  warn "generated/code is empty  ->  bin/magento setup:di:compile"
fi

# ---------------------------------------------------------------- php
head_ "PHP and OPcache (CLI values; check PHP-FPM php.ini too)"
PHPV=$(php -r 'echo PHP_VERSION;')
echo "  PHP $PHPV"
ini() { php -r "echo ini_get('$1');"; }
if php -m | grep -qi '^xdebug$'; then bad "Xdebug is loaded (disable it in production)"; else ok "Xdebug not loaded"; fi
if php -m | grep -qi 'opcache'; then
  ok "OPcache extension loaded"
  MEM=$(ini opcache.memory_consumption); [ "${MEM:-0}" -ge 512 ] 2>/dev/null && ok "opcache.memory_consumption=$MEM" || warn "opcache.memory_consumption=${MEM:-?} (recommend 512)"
  MAF=$(ini opcache.max_accelerated_files); [ "${MAF:-0}" -ge 60000 ] 2>/dev/null && ok "opcache.max_accelerated_files=$MAF" || warn "opcache.max_accelerated_files=${MAF:-?} (recommend 130986)"
  SC=$(ini opcache.save_comments); [ "$SC" = "1" ] && ok "opcache.save_comments=1" || bad "opcache.save_comments must be 1 for Magento"
else
  warn "OPcache not loaded in CLI (make sure it is enabled for PHP-FPM)"
fi
RPC=$(ini realpath_cache_size); echo "  realpath_cache_size=$RPC (recommend 10M)"
echo "  memory_limit=$(ini memory_limit) (CLI)"

# ---------------------------------------------------------------- caches
head_ "Cache"
DISABLED=$($MAGENTO cache:status 2>/dev/null | grep -E ': 0' | sed 's/^ *//')
if [ -z "$DISABLED" ]; then ok "All cache types enabled"; else bad "Disabled cache types:"; echo "$DISABLED" | sed 's/^/           /'; fi

FPC=$(cfg system/full_page_cache/caching_application)
if [ "$FPC" = "2" ]; then ok "Full page cache: Varnish"; else warn "Full page cache is not Varnish (value: ${FPC:-1 built-in})"; fi

if grep -q "Redis" app/etc/env.php || grep -q "'backend' => 'redis'" app/etc/env.php || grep -q "Cm_Cache_Backend_Redis" app/etc/env.php; then
  ok "Redis configured in env.php (cache)"
else
  warn "No Redis cache backend found in env.php"
fi
if grep -A2 "'session'" app/etc/env.php | grep -q "'save' => 'redis'"; then
  ok "Sessions stored in Redis"
else
  warn "Sessions are not stored in Redis"
fi

# ---------------------------------------------------------------- indexers
head_ "Indexers and cron"
SAVE=$($MAGENTO indexer:show-mode 2>/dev/null | grep -i 'Update on Save' | grep -vi 'customer grid')
if [ -z "$SAVE" ]; then ok "Indexers on 'Update by Schedule' (customer_grid excepted)"; else warn "Indexers on 'Update on Save':"; echo "$SAVE" | sed 's/^/           /'; fi
INVALID=$($MAGENTO indexer:status 2>/dev/null | grep -iE 'reindex required|invalid')
if [ -z "$INVALID" ]; then ok "No indexers need reindex"; else warn "Indexers need reindex:"; echo "$INVALID" | sed 's/^/           /'; fi
if crontab -l 2>/dev/null | grep -q "cron:run"; then ok "Magento cron found in crontab"; else warn "No 'bin/magento cron:run' in this user's crontab"; fi

# ---------------------------------------------------------------- config
head_ "Admin configuration"
check_cfg() { # path expected label
  local v; v=$(cfg "$1")
  if [ "$v" = "$2" ]; then ok "$3 ($1=$v)"; else warn "$3: $1=${v:-unset} (recommend $2)"; fi
}
check_cfg sales_email/general/async_sending 1 "Async order email"
check_cfg dev/grid/async_indexing 1 "Async grid indexing"
check_cfg catalog/frontend/flat_catalog_product 0 "Flat catalog (product) off"
check_cfg catalog/frontend/flat_catalog_category 0 "Flat catalog (category) off"
check_cfg dev/js/enable_js_bundling 0 "Built-in JS bundling off"
check_cfg dev/js/minify_files 1 "Minify JS"
check_cfg dev/css/minify_files 1 "Minify CSS"
check_cfg dev/template/minify_html 1 "Minify HTML"
check_cfg dev/static/sign 1 "Static file signing"

# ---------------------------------------------------------------- code
head_ "Code"
NC=$(grep -rln 'cacheable="false"' app/code app/design vendor --include=*.xml 2>/dev/null | grep -v '/magento/module-' | grep -v '/Magento/' || true)
if [ -z "$NC" ]; then
  ok "No custom/third-party layout with cacheable=\"false\""
else
  warn "Layouts with cacheable=\"false\" (these pages bypass full page cache):"
  echo "$NC" | head -20 | sed 's/^/           /'
fi

# ---------------------------------------------------------------- summary
echo
echo "${B}Summary:${N} ${G}$PASS ok${N}, ${Y}$WARN warnings${N}, ${R}$FAIL failures${N}"
echo "Details for each item: https://github.com/ckgiri/magento2-performance-checklist"
