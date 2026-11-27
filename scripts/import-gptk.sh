#!/usr/bin/env bash
# import-gptk.sh: replace the bundled D3DMetal with the one from a newer
# Apple Game Porting Toolkit .dmg (for example a GPTK 4 beta). Optional:
# the Wine runtime already includes D3DMetal 3.0.
#
# 1. Sign in at https://developer.apple.com/games/game-porting-toolkit/
#    with a free Apple ID and download "Evaluation environment for Windows games".
# 2. Run:  scripts/import-gptk.sh ~/Downloads/Evaluation_environment_for_Windows_games_*.dmg
#
# Undo with: scripts/01-install-deps.sh --force
# D3DMetal is licensed by Apple, which is why it's not shipped in this repo.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
require_wine

dmg="${1:-}"
[ -n "$dmg" ] && [ -f "$dmg" ] || die "Usage: $0 <path to Apple's Game Porting Toolkit .dmg>"
dest="$RENDERER_DIR/d3dmetal"
[ -d "$dest" ] || die "No D3DMetal folder in the Wine runtime ($dest). Run scripts/01-install-deps.sh --force"

step "Importing D3DMetal from $(basename "$dmg")"
mnt="$(mktemp -d)"
trap 'hdiutil detach "$mnt" -quiet 2>/dev/null || true; rmdir "$mnt" 2>/dev/null || true' EXIT
hdiutil attach "$dmg" -nobrowse -readonly -mountpoint "$mnt" -quiet || die "Couldn't open $dmg"

fw="$(find "$mnt" -maxdepth 6 -name 'D3DMetal.framework' -type d -print -quit)"
[ -n "$fw" ] || die "No D3DMetal.framework inside $dmg. Is this the right download?"
external="$(dirname "$fw")"                 # .../redist/lib/external
wine_dir="$(dirname "$external")/wine"     # .../redist/lib/wine

info "Copying $(find "$external" -mindepth 1 -maxdepth 1 -exec basename {} \; | tr '\n' ' ')"
rm -rf "$dest/external"
ditto "$external" "$dest/external"
for arch in x86_64-windows x86_64-unix i386-windows; do
  if [ -d "$wine_dir/$arch" ]; then
    mkdir -p "$dest/wine/$arch"
    ditto "$wine_dir/$arch" "$dest/wine/$arch"
  fi
done
xattr -dr com.apple.quarantine "$dest" 2>/dev/null || true
ok "D3DMetal from $(basename "$dmg") installed"
