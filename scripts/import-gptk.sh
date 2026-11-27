#!/usr/bin/env bash
# import-gptk.sh: add Apple's D3DMetal to the Wine runtime from the official
# Game Porting Toolkit .dmg. Only needed if the runtime came without it.
#
# 1. Sign in at https://developer.apple.com/games/game-porting-toolkit/
#    with a free Apple ID and download "Evaluation environment for Windows games".
# 2. Run:  scripts/import-gptk.sh ~/Downloads/Evaluation_environment_for_Windows_games_*.dmg
#
# D3DMetal is licensed by Apple, which is why it's not shipped in this repo.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
require_wine

dmg="${1:-}"
[ -n "$dmg" ] && [ -f "$dmg" ] || die "Usage: $0 <path to Apple's Game Porting Toolkit .dmg>"
[ -n "$WINE_LIB_DIR" ] || die "Couldn't find the Wine runtime's lib folder."

step "Importing D3DMetal from $(basename "$dmg")"
mnt="$(mktemp -d)"
trap 'hdiutil detach "$mnt" -quiet 2>/dev/null || true; rmdir "$mnt" 2>/dev/null || true' EXIT
hdiutil attach "$dmg" -nobrowse -readonly -mountpoint "$mnt" -quiet || die "Couldn't open $dmg"

fw="$(find "$mnt" -maxdepth 6 -name 'D3DMetal.framework' -type d -print -quit)"
[ -n "$fw" ] || die "No D3DMetal.framework inside $dmg. Is this the right download?"
src="$(dirname "$fw")"   # .../redist/lib/external

mkdir -p "$WINE_LIB_DIR/external"
info "Copying $(find "$src" -mindepth 1 -maxdepth 1 -exec basename {} \; | tr '\n' ' ')"
ditto "$src" "$WINE_LIB_DIR/external"
xattr -dr com.apple.quarantine "$WINE_LIB_DIR/external" 2>/dev/null || true
ok "D3DMetal installed into $WINE_LIB_DIR/external"
