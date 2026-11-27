#!/usr/bin/env bash
# make-app.sh: create ~/Applications/MacSteamWrapper.app, a double-clickable
# launcher for Steam. It's built on this Mac, so Gatekeeper doesn't block it.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

launcher="$INSTALL_BIN/scripts/launch.sh"
[ -f "$launcher" ] || die "Installed scripts not found at $INSTALL_BIN. Run install.sh first."

step "Creating $APP_PATH"
mkdir -p "$(dirname "$APP_PATH")"
rm -rf "$APP_PATH"

# AppleScript app: runs launch.sh in the background and shows a notice on error.
script=$(cat <<EOF
try
  do shell script "/bin/bash " & quoted form of "$launcher" & " --background"
on error errMsg
  display dialog "MacSteamWrapper couldn't start Steam:" & return & return & errMsg buttons {"OK"} default button 1 with icon caution
end try
EOF
)
osacompile -o "$APP_PATH" -e "$script" || die "osacompile failed"
ok "Created. Open it from Applications > MacSteamWrapper, or drag it to your Dock."
