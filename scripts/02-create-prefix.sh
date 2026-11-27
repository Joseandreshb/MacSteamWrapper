#!/usr/bin/env bash
# 02-create-prefix.sh: create the Windows "bottle" that Steam and games live in.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
ensure_dirs
require_wine
check_translator

if [ "${1:-}" = "--reset" ]; then
  warn "Deleting the existing bottle, including any installed games: $PREFIX_DIR"
  [ -x "$WINESERVER" ] && WINEPREFIX="$PREFIX_DIR" "$WINESERVER" -k 2>/dev/null || true
  rm -rf "$PREFIX_DIR"
fi

step "Windows bottle"
engine_id="$(head -n 1 "$RUNTIME_DIR/VERSION")"
if [ -f "$PREFIX_DIR/system.reg" ]; then
  ok "Already exists: $PREFIX_DIR"
  if [ "$(cat "$PREFIX_DIR/.msw-engine" 2>/dev/null)" != "$engine_id" ]; then
    info "Updating the bottle for the new Wine version (takes a minute)..."
    run_wine wineboot -u >>"$LOG_DIR/prefix.log" 2>&1 \
      || die "Updating the bottle failed. See $LOG_DIR/prefix.log"
    "$WINESERVER" -w
    ok "Bottle updated"
  fi
else
  info "Creating $PREFIX_DIR (takes a minute the first time)..."
  mkdir -p "$PREFIX_DIR"
  { echo "# $(date) wineboot --init with $WINE"; (wine_env; env | grep -E '^(WINE|DYLD|GST|CX_|ROSETTA|XDG)' | sort); } >>"$LOG_DIR/prefix.log"
  run_wine wineboot --init >>"$LOG_DIR/prefix.log" 2>&1 \
    || die "wineboot failed. See $LOG_DIR/prefix.log"
  "$WINESERVER" -w
  [ -f "$PREFIX_DIR/system.reg" ] || die "The bottle wasn't created. See $LOG_DIR/prefix.log"
  ok "Created"
fi
printf '%s\n' "$engine_id" > "$PREFIX_DIR/.msw-engine"

step "Bottle settings"
run_wine winecfg -v "$WINDOWS_VERSION" >>"$LOG_DIR/prefix.log" 2>&1 \
  || warn "Couldn't set Windows version to $WINDOWS_VERSION"
ok "Windows version: $WINDOWS_VERSION"

# Retina: let games render at native resolution instead of being upscaled.
run_wine reg add 'HKCU\Software\Wine\Mac Driver' /v RetinaMode /t REG_SZ /d y /f \
  >>"$LOG_DIR/prefix.log" 2>&1 || warn "Couldn't enable Retina mode"
"$WINESERVER" -w
ok "Retina mode on"
