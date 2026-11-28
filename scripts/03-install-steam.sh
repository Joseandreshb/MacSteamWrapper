#!/usr/bin/env bash
# 03-install-steam.sh: download Valve's SteamSetup.exe and install it in the bottle.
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

CI_MODE=0
[ "${1:-}" = "--ci" ] && CI_MODE=1

[ -f "$PREFIX_DIR/system.reg" ] || die "No bottle yet. Run scripts/02-create-prefix.sh first."

step "Steam for Windows"
if [ -f "$STEAM_EXE" ]; then
  ok "Already installed"
  exit 0
fi

setup="$DOWNLOAD_DIR/SteamSetup.exe"
info "Downloading SteamSetup.exe from Valve..."
curl -fL --retry 3 --progress-bar -o "$setup" "$STEAM_SETUP_URL" \
  || die "Couldn't download $STEAM_SETUP_URL"

log="$LOG_DIR/steam-install-$(timestamp).log"
info "Installing silently (log: $log)..."
# SteamSetup.exe is an NSIS installer; /S runs it without the wizard.
with_timeout 600 run_wine "$setup" /S >>"$log" 2>&1 || true
run_wineserver -w || true

if [ ! -f "$STEAM_EXE" ] && [ "$CI_MODE" -eq 0 ]; then
  warn "Silent install didn't work. Opening the normal installer: click through it,"
  warn "and UNTICK 'Run Steam' on the last page."
  run_wine "$setup" >>"$log" 2>&1 || true
  run_wineserver -w || true
fi

[ -f "$STEAM_EXE" ] || die "Steam didn't install. See $log"
rm -f "$setup"
ok "Installed: $STEAM_EXE"
