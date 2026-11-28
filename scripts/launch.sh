#!/usr/bin/env bash
# launch.sh: start Windows Steam (or a game) in the bottle.
#
#   launch.sh                 open Steam
#   launch.sh --game 632360   open Steam and start a game by Steam app ID
#                             (632360 = Risk of Rain 2)
#   launch.sh --fps           show the Metal FPS overlay this time
#   launch.sh --background    detach from Terminal (used by the .app)
#   launch.sh --stop          force-quit Steam and everything in the bottle
#   launch.sh --winecfg       open Wine settings for the bottle
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
ensure_dirs
require_wine

BACKGROUND=0
GAME_ID=""
ACTION="steam"
while [ $# -gt 0 ]; do
  case "$1" in
    --game)       GAME_ID="${2:?--game needs a Steam app ID}"; shift ;;
    --fps)        export SHOW_FPS=1 ;;
    --background) BACKGROUND=1 ;;
    --stop)       ACTION="stop" ;;
    --winecfg)    ACTION="winecfg" ;;
    -h|--help)    sed -n '2,10p' "$0"; exit 0 ;;
    *)            die "Unknown option: $1" ;;
  esac
  shift
done

case "$ACTION" in
  stop)
    bash "$MSW_ROOT/scripts/game-watch.sh" --stop 2>/dev/null || true
    run_wineserver -k 2>/dev/null || true
    ok "Stopped everything in the bottle"
    exit 0 ;;
  winecfg)
    run_wine winecfg
    exit 0 ;;
esac

check_translator
check_backend
[ -f "$STEAM_EXE" ] || die "Steam isn't installed. Run install.sh first."

# shellcheck disable=SC2206  # STEAM_ARGS is a space-separated list on purpose
args=( $STEAM_ARGS )
[ -n "$GAME_ID" ] && args+=( -applaunch "$GAME_ID" )

log="$LOG_DIR/launch-$(timestamp).log"
ln -sf "$log" "$LOG_DIR/latest.log"
# Keep the 10 newest launch logs.
find "$LOG_DIR" -name 'launch-*.log' -type f | sort -r | tail -n +11 | while read -r old; do rm -f "$old"; done

{
  echo "# $(date)  macOS $(sw_vers -productVersion)  backend=$GRAPHICS_BACKEND translator=$X86_TRANSLATOR sync=$SYNC_MODE"
  echo "# wine: $WINE"
  echo "# args: ${args[*]}"
} >"$log"

step "Starting Steam"
info "Log: $log"
# Background watcher that notices games starting and stopping (see
# game-watch.sh). It exits by itself once Steam quits, and only one runs.
( trap '' HUP; exec bash "$MSW_ROOT/scripts/game-watch.sh" ) >/dev/null 2>&1 </dev/null &
disown
if [ "$BACKGROUND" -eq 1 ]; then
  wine_env
  # Not nohup: macOS would strip the DYLD_* variables Wine needs.
  ( trap '' HUP; exec "$WINE" "$STEAM_EXE" "${args[@]}" ) >>"$log" 2>&1 </dev/null &
  disown
  ok "Steam is starting. The first launch updates Steam and can take a few minutes."
else
  info "The first launch updates Steam and can take a few minutes."
  info "Keep this Terminal window open while you play, or use the MacSteamWrapper app instead."
  run_wine "$STEAM_EXE" "${args[@]}" >>"$log" 2>&1 || warn "Steam exited with an error. See $log"
fi
