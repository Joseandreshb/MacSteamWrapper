#!/usr/bin/env bash
# 02-create-prefix.sh: create the Windows "bottle" that Steam and games live in.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
ensure_dirs
# Don't load D3DMetal/DXMT while setting up the bottle, or their DLLs could
# end up copied into it; they're only used when Steam and games run.
GRAPHICS_BACKEND="wined3d"
require_wine
check_translator

if [ "${1:-}" = "--reset" ]; then
  warn "Deleting the existing bottle, including any installed games: $PREFIX_DIR"
  run_wineserver -k 2>/dev/null || true
  rm -rf "$PREFIX_DIR"
fi

step "Windows bottle"
engine_id="$(head -n 1 "$RUNTIME_DIR/VERSION")"
# A bottle from a different Wine engine with nothing installed in it (for
# example from a failed earlier install) is cheaper to rebuild than update.
if [ -f "$PREFIX_DIR/system.reg" ] \
   && [ "$(cat "$PREFIX_DIR/.msw-engine" 2>/dev/null)" != "$engine_id" ] \
   && [ ! -f "$STEAM_EXE" ]; then
  info "Rebuilding the empty bottle for the new Wine engine..."
  run_wineserver -k 2>/dev/null || true
  rm -rf "$PREFIX_DIR"
fi
if [ -f "$PREFIX_DIR/system.reg" ]; then
  ok "Already exists: $PREFIX_DIR"
  if [ "$(cat "$PREFIX_DIR/.msw-engine" 2>/dev/null)" != "$engine_id" ]; then
    info "Updating the bottle for the new Wine version (takes a minute)..."
    # Like --init, this can return early with exit code 1; wait for Wine.
    run_wine wineboot -u >>"$LOG_DIR/prefix.log" 2>&1 || true
    run_wineserver -w || true
    ok "Bottle updated"
  fi
else
  info "Creating $PREFIX_DIR (takes a minute the first time)..."
  # Don't create the folder first: Wine only sets up a new bottle in a folder
  # that doesn't exist yet.
  rmdir "$PREFIX_DIR" 2>/dev/null || true
  mkdir -p "$(dirname "$PREFIX_DIR")"
  { echo "# $(date) wineboot --init with $WINE"; (wine_env; env | grep -E '^(WINE|DYLD|GST|CX_|ROSETTA|XDG)' | sort); } >>"$LOG_DIR/prefix.log"
  # wineboot returns right away (often with exit code 1) and Wine keeps
  # building the bottle in the background, so wait for it to finish.
  rc=0
  WINE_DEBUG="${WINE_DEBUG_BOOT:-err+all,fixme-all}" run_wine wineboot --init >>"$LOG_DIR/prefix.log" 2>&1 || rc=$?
  run_wineserver -w || true
  for _ in $(seq 1 60); do
    [ -f "$PREFIX_DIR/system.reg" ] && [ -d "$PREFIX_DIR/drive_c/windows/system32" ] && break
    sleep 2
  done
  run_wineserver -w || true
  echo "# wineboot exit code: $rc" >>"$LOG_DIR/prefix.log"
  [ -f "$PREFIX_DIR/system.reg" ] || die "The bottle wasn't created (wineboot exit $rc). See $LOG_DIR/prefix.log"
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
run_wineserver -w
ok "Retina mode on"
