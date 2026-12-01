#!/usr/bin/env bash
# Background services for the native setup, run as systemd user units
# (enabled at boot thanks to lingering): queue worker and Vite dev server.
# Usage: scripts/native/dev.sh install|up|down|restart|status|logs
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
UNITS=(native-panjinvest-queue.service native-panjinvest-vite.service)
UNIT_DIR="$HOME/.config/systemd/user"

case "${1:-}" in
  install)
    mkdir -p "$UNIT_DIR"
    for u in "${UNITS[@]}"; do install -m 644 "deploy/native/$u" "$UNIT_DIR/$u"; done
    systemctl --user daemon-reload
    systemctl --user enable --now "${UNITS[@]}"
    loginctl show-user "$USER" -p Linger | grep -q yes \
      || echo "Note: lingering is off, so services start at login, not boot. Enable: sudo loginctl enable-linger $USER"
    ;;
  up)      systemctl --user start "${UNITS[@]}" ;;
  down)    systemctl --user stop "${UNITS[@]}"; rm -f public/hot ;;
  restart) systemctl --user restart "${UNITS[@]}" ;;
  logs)    journalctl --user -f -u "${UNITS[0]}" -u "${UNITS[1]}" ;;
  status)
    for u in "${UNITS[@]}"; do
      printf '%-36s %s / %s\n' "$u" "$(systemctl --user is-enabled "$u" 2>/dev/null)" "$(systemctl --user is-active "$u" 2>/dev/null)"
    done
    if [ -S /run/php/panjinvest-native.sock ]; then echo "php-fpm socket: present"; else echo "php-fpm socket: MISSING (run make native-install)"; fi
    printf 'http://panjinvest.test: '; curl -s -o /dev/null -w '%{http_code}\n' http://panjinvest.test/ || echo unreachable
    ;;
  *) echo "Usage: $0 install|up|down|restart|status|logs" >&2; exit 1 ;;
esac
