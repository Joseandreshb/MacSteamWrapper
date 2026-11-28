# Troubleshooting

All commands are also listed in [COMMANDS.md](COMMANDS.md). To send a problem report, run `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh` and share `msw-report.txt` from the Desktop.

## A game ignores the keyboard or mouse

Press Cmd+Tab to switch to another app, then Cmd+Tab back to the game. Clicking inside the game window first can help.

Many games, especially Unity ones, show their window without asking for focus and then expect Windows to hand them the keyboard anyway. Wine's Mac driver doesn't, so the game never gets key presses until you switch away and back. Confirmed with Gamble With Your Friends on an M1.

If that doesn't help:
- Turn off the Steam overlay for the game: right-click it in Steam → Properties → General → untick *Enable the Steam Overlay while in-game*.
- Use a plain keyboard layout such as "U.S." in System Settings → Keyboard → Input Sources, and quit key-remapping apps such as Karabiner.
- If the mouse doesn't work at all in a recent Unity game, the game may use a Windows feature (`EnableMouseInPointer`) that Wine doesn't support yet. That needs a Wine fix; please report the game.

## Checking whether a game was detected

While Steam runs, a small background helper (`game-watch.sh`) notes every game that starts and quits in `logs/game-watch.log`. It skips Steam's own installers (Visual C++, DirectX, .NET and other redistributables in `_CommonRedist`), crash reporters, anti-cheat setup and Steam's helpers, and only one copy ever runs. To see what it sees right now:

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/game-watch.sh --list
```

If a game is missing from the list or a helper shows up as a game, send a report (`report.sh`); its game-watch section shows both.

## Stuck on "Update complete, launching Steam..."

Seen on an M1 on the first launch: Steam downloads and installs its 240 MB update, then the updater never hands off to the new client. The installer now does this first update itself (`04-first-run.sh`), so it should only happen on older installs or after a big Steam update. The update is already installed, so stop Steam and open it again:

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh
```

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

- Run `doctor.sh` and check `DXMT: yes` (or `D3DMetal: yes` if you switched to it). If it says NO, see the next section.
- If the game offers DirectX 12, force DirectX 11 in its Steam **Properties → Launch Options**: `-force-d3d11` for Unity games, `-dx11` for Unreal Engine games.

## DXMT: NO or D3DMetal: NO

The Wine runtime is incomplete. Run `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/01-install-deps.sh --force` to download it again.

## "Failed to initialize player ... InitializeEngineGraphics failed"

A Unity game (Risk of Rain 2 is one) couldn't create DirectX 11 graphics, because no DirectX translator was loaded. Installs from November 27, 2026 had this bug. Download the latest zip and run the install line again: it only updates the scripts, takes about a minute, and keeps Steam and your games. Games now use DXMT by default.

## A game crashes or looks wrong with DXMT

You can try Apple's D3DMetal: add `GRAPHICS_BACKEND="d3dmetal"` to `config/local.env`, then `launch.sh --stop` and start the game with `launch.sh --game <app ID>`. While D3DMetal is on, Steam's own window can't draw (its browser doesn't work with D3DMetal on the Wine 10.0 engine), so sign in and install the game first, and switch back afterwards.

## "old Wine runtime that can't run current Steam"

Installs from before November 27, 2026 used Apple's GPTK Wine 7.7, which crashes on the current Steam client ("Unhandled page fault on read access to 0000000000000081"). Download the latest zip and run the install line again: it swaps in the new Wine and keeps Steam and your games.

The same applies to installs from the afternoon of November 27, 2026, which used a Wine 11.0 engine that couldn't start the Steam installer.

## Install.command "can't be opened"

macOS blocks double-clicking downloaded scripts. Use the Terminal line instead:
`bash ~/Downloads/MacSteamWrapper-main/install.sh`

## Start over

`bash scripts/02-create-prefix.sh --reset` deletes the bottle (and installed games) and makes a new one. Then run `scripts/03-install-steam.sh`.

## Confirmed fixes

| Problem | Fix | Confirmed on |
|---|---|---|
| Game ignores the keyboard after launch | Cmd+Tab away and back | Gamble With Your Friends, M1, macOS 27.0.1 |
| Steam stuck on "Update complete, launching Steam..." | `launch.sh --stop`, then open Steam again; now done by the installer | M1, macOS 27.0.1 |
