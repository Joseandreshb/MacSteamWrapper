#!/bin/bash
# Double-click this file in Finder to install MacSteamWrapper.
# If macOS blocks it, open Terminal and run instead:
#   bash ~/Downloads/MacSteamWrapper-main/install.sh
cd "$(dirname "$0")" || exit 1
bash ./install.sh
echo
read -r -p "Press Return to close this window."
