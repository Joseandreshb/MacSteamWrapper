#!/bin/bash
# Double-click this file in Finder to remove MacSteamWrapper.
# You can also use Applications > Uninstall MacSteamWrapper, or run:
#   bash ~/Downloads/MacSteamWrapper-main/scripts/uninstall.sh
here="$(cd "$(dirname "$0")" && pwd)" || exit 1
cd "$HOME" || exit 1
bash "$here/scripts/uninstall.sh"
echo
read -r -p "Press Return to close this window."
