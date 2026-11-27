#!/bin/bash
# Double-click this file in Finder to remove MacSteamWrapper.
# You can also use Applications > Uninstall MacSteamWrapper, or run:
#   bash ~/Downloads/MacSteamWrapper-main/scripts/uninstall.sh
cd "$(dirname "$0")" || exit 1
bash ./scripts/uninstall.sh
echo
read -r -p "Press Return to close this window."
