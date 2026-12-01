#!/usr/bin/env bash
# Installs the native nginx vhost and PHP-FPM pool for http://panjinvest.test.
# Run with sudo from the project root: sudo scripts/native/install-system.sh
# Touches only panjinvest-native files; other sites' configs are left alone.
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo $0" >&2; exit 1; }

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OWNER="${SUDO_USER:-aghafforov}"
OWNER_HOME="$(getent passwd "$OWNER" | cut -d: -f6)"
NATIVE_CONF="$OWNER_HOME/.local/share/native-dev/conf"

# Keep native-dev/conf as the single source copy, like the other sites.
install -d -o "$OWNER" -g "$OWNER" -m 700 "$NATIVE_CONF"
install -o "$OWNER" -g "$OWNER" -m 600 "$PROJECT_DIR/deploy/native/panjinvest.nginx" "$NATIVE_CONF/panjinvest.nginx"
install -o "$OWNER" -g "$OWNER" -m 600 "$PROJECT_DIR/deploy/native/panjinvest.pool" "$NATIVE_CONF/panjinvest.pool"

install -o root -g root -m 644 "$NATIVE_CONF/panjinvest.nginx" /etc/nginx/sites-available/panjinvest-native
ln -sfn /etc/nginx/sites-available/panjinvest-native /etc/nginx/sites-enabled/panjinvest-native
install -o root -g root -m 644 "$NATIVE_CONF/panjinvest.pool" /etc/php/8.4/fpm/pool.d/panjinvest-native.conf

grep -qE '^127\.0\.0\.1[[:space:]]+panjinvest\.test([[:space:]]|$)' /etc/hosts \
  || echo '127.0.0.1 panjinvest.test' >> /etc/hosts

nginx -t
php-fpm8.4 -t
systemctl reload php8.4-fpm
systemctl reload nginx
echo "Installed. Open http://panjinvest.test"
