#!/usr/bin/env bash
# make-app.sh: create two double-clickable apps in ~/Applications:
#   MacSteamWrapper.app            opens Steam
#   Uninstall MacSteamWrapper.app  asks for confirmation, then removes everything
# They're built on this Mac, so Gatekeeper doesn't block them.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

launcher="$INSTALL_BIN/scripts/launch.sh"
uninstaller="$INSTALL_BIN/scripts/uninstall.sh"
[ -f "$launcher" ] && [ -f "$uninstaller" ] \
  || die "Installed scripts not found at $INSTALL_BIN. Run install.sh first."

make_app() {  # make_app <path> <applescript>
  mkdir -p "$(dirname "$1")"
  rm -rf "$1"
  osacompile -o "$1" -e "$2" || die "osacompile failed for $1"
}

step "Creating apps in ~/Applications"

make_app "$APP_PATH" "$(cat <<EOF
try
  do shell script "/bin/bash " & quoted form of "$launcher" & " --background"
on error errMsg
  display dialog "MacSteamWrapper couldn't start Steam:" & return & return & errMsg buttons {"OK"} default button 1 with icon caution
end try
EOF
)"
ok "MacSteamWrapper: opens Steam"

# "Cancel" stops the script (AppleScript error -128), so nothing is deleted.
make_app "$UNINSTALL_APP_PATH" "$(cat <<EOF
display dialog "Remove MacSteamWrapper?" & return & return & "This deletes Steam, every game installed through it, and the MacSteamWrapper folder and zip in Downloads. Games with Steam Cloud keep their saves online." buttons {"Cancel", "Remove"} default button "Cancel" cancel button "Cancel" with title "Uninstall MacSteamWrapper" with icon caution
try
  do shell script "/bin/bash " & quoted form of "$uninstaller" & " --yes"
  display dialog "MacSteamWrapper was removed." & return & return & "If you added it to the Dock, drag its icon out." buttons {"OK"} default button 1 with title "Uninstall MacSteamWrapper"
on error errMsg number errNum
  if errNum is not -128 then display dialog "Removal failed:" & return & return & errMsg buttons {"OK"} default button 1 with icon stop
end try
EOF
)"
ok "Uninstall MacSteamWrapper: removes everything"
info "Open them from Applications. You can drag MacSteamWrapper to your Dock."
