#!/usr/bin/env bash
# uninstall.sh: remove MacSteamWrapper completely.
#
#   uninstall.sh            show what will be removed, then ask
#   uninstall.sh --yes      remove without asking (used by the Uninstall app)
#   uninstall.sh --dry-run  only show what would be removed
#
# Removes the install folder (Wine, the Windows bottle, Steam, every game
# installed through it, logs), both apps in ~/Applications, and any Wine
# shortcuts that point at this install. Rosetta 2 is part of macOS and is
# left alone.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

MODE="ask"
case "${1:-}" in
  --yes)     MODE="yes" ;;
  --dry-run) MODE="dry" ;;
  "")        ;;
  *)         die "Unknown option: $1" ;;
esac

case "$MSW_HOME" in
  *MacSteamWrapper*) ;;
  *) die "MSW_HOME ($MSW_HOME) doesn't look like a MacSteamWrapper folder. Not deleting it." ;;
esac

# ---------- what's there ----------

targets=()
[ -e "$MSW_HOME" ]           && targets+=( "$MSW_HOME" )
[ -e "$APP_PATH" ]           && targets+=( "$APP_PATH" )
[ -e "$UNINSTALL_APP_PATH" ] && targets+=( "$UNINSTALL_APP_PATH" )

# Wine shortcuts made by older versions of this project (before Wine was
# kept inside the install folder). Only files that point at this install
# are matched, so other Wine tools (CrossOver, Whisky...) aren't touched.
while IFS= read -r f; do
  [ -n "$f" ] && targets+=( "$f" )
done < <(
  for d in "$HOME/Desktop" "$HOME/.local/share/applications/wine"; do
    [ -d "$d" ] && grep -rl --include='*.desktop' -F "$MSW_HOME" "$d" 2>/dev/null
  done | sort -u
)

if [ ${#targets[@]} -eq 0 ]; then
  ok "MacSteamWrapper isn't installed. Nothing to remove."
  exit 0
fi

step "This will permanently delete:"
for t in "${targets[@]}"; do
  size="$(du -sh "$t" 2>/dev/null | awk '{print $1}')"
  info "${size:-?}	$t"
done
warn "That includes Steam and EVERY game installed through MacSteamWrapper."
info "Games with Steam Cloud (like Risk of Rain 2) keep their saves online."

if [ "$MODE" = "dry" ]; then
  info "Dry run: nothing was deleted."
  exit 0
fi
if [ "$MODE" = "ask" ]; then
  printf '\nType "delete" to continue: '
  read -r answer
  [ "$answer" = "delete" ] || { info "Cancelled. Nothing was deleted."; exit 0; }
fi

# ---------- remove ----------

step "Removing"
# Any wineserver in the runtime (current or older layouts).
ws="$(find "$RUNTIME_DIR" -name wineserver -type f -perm -u+x -print -quit 2>/dev/null || true)"
if [ -n "$ws" ]; then
  info "Stopping Steam and Wine..."
  WINEPREFIX="$PREFIX_DIR" "$ws" -k 2>/dev/null || true
  sleep 1
fi

# Wine's temporary server folder for this bottle: /tmp/.wine-<uid>/server-<dev>-<inode>
if [ -d "$PREFIX_DIR" ]; then
  srv="/tmp/.wine-$(id -u)/server-$(printf '%x' "$(stat -f %d "$PREFIX_DIR")")-$(printf '%x' "$(stat -f %i "$PREFIX_DIR")")"
  [ -d "$srv" ] && rm -rf "$srv"
fi

for t in "${targets[@]}"; do
  rm -rf "$t" && ok "Deleted $t"
done

step "Done. MacSteamWrapper is removed."
info "Also worth doing yourself:"
info "- Delete the folder you downloaded (e.g. ~/Downloads/MacSteamWrapper-main)."
info "- If you put MacSteamWrapper in your Dock, drag its icon out."
info "Rosetta 2 stays: it's part of macOS and other apps may use it."
