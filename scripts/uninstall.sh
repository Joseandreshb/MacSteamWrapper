#!/usr/bin/env bash
# uninstall.sh: remove MacSteamWrapper, its bottle (including installed games)
# and the launcher app. Rosetta 2 is left alone.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

case "$MSW_HOME" in
  *MacSteamWrapper*) ;;
  *) die "MSW_HOME ($MSW_HOME) doesn't look like a MacSteamWrapper folder. Not deleting it." ;;
esac

warn "This deletes $MSW_HOME"
warn "including Steam and EVERY game installed through it, and $APP_PATH."
if [ "${1:-}" != "--yes" ]; then
  printf 'Type "delete" to continue: '
  read -r answer
  [ "$answer" = "delete" ] || { info "Cancelled."; exit 0; }
fi

if w="$(find_wine)"; then
  WINEPREFIX="$PREFIX_DIR" "$(dirname "$w")/wineserver" -k 2>/dev/null || true
fi
rm -rf "$MSW_HOME" "$APP_PATH"
ok "Removed"
