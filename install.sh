#!/usr/bin/env bash
# MacSteamWrapper installer.
#
#   bash install.sh          full install, then open Steam
#   bash install.sh --ci     non-interactive (used by GitHub Actions); doesn't open Steam
#   bash install.sh --no-launch
#
# Safe to run again: finished steps are skipped.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$HERE/lib/common.sh"
load_config
ensure_dirs

CI_MODE=0
LAUNCH=1
for a in "$@"; do
  case "$a" in
    --ci)        CI_MODE=1; LAUNCH=0 ;;
    --no-launch) LAUNCH=0 ;;
    *)           die "Unknown option: $a" ;;
  esac
done

printf '%sMacSteamWrapper%s: Windows Steam on Apple Silicon\n' "$C_BOLD" "$C_OFF"
info "Installs into: $MSW_HOME"

bash "$HERE/scripts/01-install-deps.sh"
bash "$HERE/scripts/02-create-prefix.sh"
if [ "$CI_MODE" -eq 1 ]; then
  # GitHub's virtual Macs can't start new Wine 11 processes (the bottle is
  # created by the first process, but Steam's installer needs more), so a
  # failure here is reported but doesn't stop the rest of the test.
  bash "$HERE/scripts/03-install-steam.sh" --ci \
    || warn "Steam didn't install. Expected on GitHub's virtual Macs; test on a real Mac."
else
  bash "$HERE/scripts/03-install-steam.sh"
fi

# Copy the scripts next to the install, so the app keeps working even if
# the downloaded folder is moved or deleted.
step "Installing launcher"
saved_local=""
if [ -f "$INSTALL_BIN/config/local.env" ] && [ ! -f "$HERE/config/local.env" ]; then
  saved_local="$(mktemp)"
  cp "$INSTALL_BIN/config/local.env" "$saved_local"
fi
if [ "$HERE" != "$INSTALL_BIN" ]; then
  rm -rf "$INSTALL_BIN"
  mkdir -p "$INSTALL_BIN"
  cp -R "$HERE/lib" "$HERE/scripts" "$HERE/config" "$HERE/install.sh" "$INSTALL_BIN/"
fi
if [ -n "$saved_local" ]; then
  mv "$saved_local" "$INSTALL_BIN/config/local.env"
  info "Kept your settings in config/local.env"
fi
ok "Scripts copied to $INSTALL_BIN"

if [ "$CI_MODE" -eq 0 ]; then
  bash "$INSTALL_BIN/scripts/make-app.sh"
fi

step "Done"
info "Open Steam any time with: Applications > MacSteamWrapper"
info "Remove everything with:   Applications > Uninstall MacSteamWrapper"
info "Problems? Run:  bash \"$INSTALL_BIN/scripts/doctor.sh\"  and share the output."

if [ "$LAUNCH" -eq 1 ]; then
  bash "$INSTALL_BIN/scripts/launch.sh" --background
  info "Log in to Steam, install Risk of Rain 2, and press Play."
fi
