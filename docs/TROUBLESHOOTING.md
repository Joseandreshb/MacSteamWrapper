# Troubleshooting

Fixes collected from other Wine-on-Mac projects. None are confirmed for MacSteamWrapper yet; move an item to "Confirmed" once it's worked on a real Mac.

Settings go in `config/local.env` inside `~/Library/Application Support/MacSteamWrapper/bin/` (create the file if it doesn't exist). Then run `launch.sh --stop` and open Steam again.

## Steam shows a black or blank window

- Wait a few minutes on first launch: Steam is updating.
- Quit `steamwebhelper` from the Dock (it shows as a second icon). Steam often relaunches and works.
- Try Windows 7 mode, a reported fix for a Steam/webhelper connection race:
  `WINDOWS_VERSION="win7"`, then re-run `scripts/02-create-prefix.sh`.

## "Unexpected Transport Error" (0x3008 / 0x3016), Steam window never opens

Reported on the macOS 27.3 beta: macOS changed how local network ports are reported, and Steam can't connect to its own web helper. No workaround is known. Stay on a non-beta macOS until Wine or macOS fixes it.

## Game launches but has missing textures or a black screen

- Run `doctor.sh` and check `D3DMetal: yes`. If it says NO, see the next section.
- In the game's Steam **Properties → Launch Options**, try forcing DX11: `-force-d3d11` (Unity games such as Risk of Rain 2).

## D3DMetal: NO

The Wine runtime came without Apple's D3DMetal.

1. Sign in at https://developer.apple.com/games/game-porting-toolkit/ with a free Apple ID.
2. Download "Evaluation environment for Windows games" (.dmg).
3. Run `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/import-gptk.sh ~/Downloads/<the .dmg>`

## Install.command "can't be opened"

macOS blocks double-clicking downloaded scripts. Use the Terminal line instead:
`bash ~/Downloads/MacSteamWrapper-main/install.sh`

## Start over

`bash scripts/02-create-prefix.sh --reset` deletes the bottle (and installed games) and makes a new one. Then run `scripts/03-install-steam.sh`.

## Confirmed fixes

_None yet._
