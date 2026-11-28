#!/usr/bin/env bash
# 04-first-run.sh: let Steam download and install its first update, then
# stop it. On the first launch Steam replaces itself with a ~240 MB update,
# and under Wine the updater sometimes hangs on "Update complete, launching
# Steam..." instead of starting the new client. Doing the update here, then
# stopping Steam, means the player's first real launch goes straight to the
# sign-in window.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
ensure_dirs
# The update doesn't need D3DMetal; keep Steam on Wine's own renderer here.
GRAPHICS_BACKEND="wined3d"
require_wine
check_translator

[ -f "$STEAM_EXE" ] || die "Steam isn't installed. Run scripts/03-install-steam.sh first."
steam_dir="$(dirname "$STEAM_EXE")"
boot_log="$steam_dir/logs/bootstrap_log.txt"
marker="$PREFIX_DIR/.msw-steam-updated"

step "Steam's first update"
if [ -f "$marker" ] && [ "${1:-}" != "--force" ]; then
  ok "Already done"
  exit 0
fi

log="$LOG_DIR/first-run-$(timestamp).log"
info "Downloading Steam's update (about 240 MB). This takes a few minutes..."
start_lines=$( [ -f "$boot_log" ] && wc -l < "$boot_log" || echo 0 )

# shellcheck disable=SC2206  # STEAM_ARGS is a space-separated list on purpose
args=( $STEAM_ARGS )
( wine_env; trap '' HUP; exec "$WINE" "$STEAM_EXE" "${args[@]}" ) >>"$log" 2>&1 </dev/null &
pid=$!

result="timeout"
for _ in $(seq 1 180); do   # up to 15 minutes
  sleep 5
  new="$(tail -n +"$((start_lines + 1))" "$boot_log" 2>/dev/null || true)"
  case "$new" in
    *"Update complete"*)               result="updated"; break ;;
    *"Nothing to do"*|*"Verification complete"*) result="current"; [ -f "$steam_dir/logs/webhelper.txt" ] && break ;;
  esac
  if [ -f "$steam_dir/logs/webhelper.txt" ]; then result="current"; break; fi
  kill -0 "$pid" 2>/dev/null || { result="exited"; break; }
done

# Give the updater a moment to finish writing files, then stop everything.
sleep 10
run_wineserver -k 2>/dev/null || true
wait "$pid" 2>/dev/null || true
sleep 2

case "$result" in
  updated|current)
    touch "$marker"
    ok "Steam is up to date" ;;
  exited)
    touch "$marker"
    warn "Steam exited during its update. It will finish updating on first launch." ;;
  *)
    warn "Steam's update didn't finish within 15 minutes. It will continue on first launch."
    warn "Log: $log" ;;
esac
