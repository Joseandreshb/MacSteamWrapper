# Terminal commands

Every MacSteamWrapper command, in one place. Open **Terminal** (Applications → Utilities → Terminal), paste a command, and press Return.

All commands run on an Apple Silicon Mac. Nothing here needs `sudo` except installing Rosetta 2, which the installer asks for itself.

**Where things are:**
- The folder you downloaded is usually `~/Downloads/MacSteamWrapper-main`. If yours has another name or place, change that part of the command.
- After installing, every script is also copied to `~/Library/Application Support/MacSteamWrapper/bin/scripts/`. The commands below use that copy, so they keep working after you delete the download.

**Shortcut:** to type less, run this once per Terminal window:
```
MSW=~/Library/Application\ Support/MacSteamWrapper/bin/scripts
```
Then `bash "$MSW/launch.sh"` works in place of the full path anywhere below.

---

## Install

| What | Command |
|---|---|
| Install everything and open Steam | `bash ~/Downloads/MacSteamWrapper-main/install.sh` |
| Install without opening Steam afterwards | `bash ~/Downloads/MacSteamWrapper-main/install.sh --no-launch` |
| Update to a newer version | Download the new zip, unzip it, and run the install line again. Steam, your games and your settings are kept. |

You can also double-click `Install.command` in the downloaded folder. If macOS says it "can't be opened", use the Terminal line instead.

The install takes 10–30 minutes and is safe to run again: steps that are already done are skipped.

---

## Open Steam and games

| What | Command |
|---|---|
| Open Steam (closes when you close this Terminal window) | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Open Steam and free up Terminal | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --background` |
| Open the app from Terminal | `open ~/Applications/MacSteamWrapper.app` |
| Open Steam and start Risk of Rain 2 | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --game 632360` |
| Start any game | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --game <app ID>` |
| Show an FPS counter in games | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --fps` |
| Force-quit Steam and everything in the bottle | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop` |
| Open Wine's settings window | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --winecfg` |
| List all launch options | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --help` |

A game's app ID is the number in its Steam store address: `store.steampowered.com/app/632360/...` is Risk of Rain 2.

You can combine options, for example `--background --game 632360 --fps`.

The app in `~/Applications` lives in the Applications folder **inside your home folder**, not the main one. Run `open ~/Applications` to see it, then drag **MacSteamWrapper** to the Dock to keep it handy.

---

## When Steam gets stuck

| Problem | What to run |
|---|---|
| Stuck on "Update complete, launching Steam..." | Stop Steam, then open it again (the update is already installed):<br>`bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop`<br>`bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Steam won't quit, or settings changes have no effect | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop` |
| Anything else | Make a report (next section) and send it to whoever is helping you |

More fixes: [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

---

## Problem reports

| What | Command |
|---|---|
| Save a full report to the Desktop and show it in Finder | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh` |
| Print the report in Terminal instead | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh --print` |
| Short status check only (what's installed, settings, recent errors) | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/doctor.sh` |
| List the games MacSteamWrapper sees running right now | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/game-watch.sh --list` |
| Show when games started and quit | `tail -n 30 ~/Library/Application\ Support/MacSteamWrapper/logs/game-watch.log` |

The report file is `msw-report.txt` on the Desktop. If the install failed before finishing, those paths don't exist yet; use the copy in the download instead:
```
bash ~/Downloads/MacSteamWrapper-main/scripts/report.sh
```

---

## Settings

Settings live in a file called `local.env`. Each line sets one option, and anything you don't set uses the default. The full list of options is in the [README's Settings section](../README.md#settings).

| What | Command |
|---|---|
| Open the settings file in a text editor | `touch ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env && open -e ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env` |
| Show your current settings | `cat ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env` |
| Use Apple's D3DMetal instead of DXMT (for DirectX 12 games; **Steam's own window stops drawing while it's on**) | `echo 'GRAPHICS_BACKEND="d3dmetal"' >> ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env` |
| Always show the FPS counter | `echo 'SHOW_FPS="1"' >> ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env` |
| Make Steam report Windows 7 (a fix for some Steam window problems) | `echo 'WINDOWS_VERSION="win7"' >> ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env`<br>then `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/02-create-prefix.sh` |
| Go back to all default settings | `rm ~/Library/Application\ Support/MacSteamWrapper/bin/config/local.env` |

After changing a setting, stop Steam (`launch.sh --stop`) and open it again. Your settings are kept when you update MacSteamWrapper.

---

## Repair

These fix a broken install without starting over. Run them in order only as far as you need.

| What | Command |
|---|---|
| Download the Wine runtime again | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/01-install-deps.sh --force` |
| Reinstall Steam if `steam.exe` is missing | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/03-install-steam.sh` |
| Let Steam finish its first update again, then stop it | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/04-first-run.sh --force` |
| Rebuild the Windows bottle from scratch (**deletes Steam and all games in it**) | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/02-create-prefix.sh --reset`<br>then `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/03-install-steam.sh` |
| Rebuild the two apps in `~/Applications` | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/make-app.sh` |

### Use a newer D3DMetal (optional)

The install already includes Apple's D3DMetal 3.0 (used only when `GRAPHICS_BACKEND="d3dmetal"`). To try a newer one, sign in at [Apple's Game Porting Toolkit page](https://developer.apple.com/games/game-porting-toolkit/) with a free Apple ID, download "Evaluation environment for Windows games", then run:
```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/import-gptk.sh ~/Downloads/<the .dmg file>
```
To undo it, download the runtime again with `01-install-deps.sh --force`.

---

## Uninstall

| What | Command |
|---|---|
| See what would be deleted, without deleting anything | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/uninstall.sh --dry-run` |
| Uninstall (asks you to type `delete` to confirm) | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/uninstall.sh` |
| Uninstall without asking | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/uninstall.sh --yes` |
| Uninstall when the install never finished | `bash ~/Downloads/MacSteamWrapper-main/scripts/uninstall.sh` |

Without Terminal: open **Applications → Uninstall MacSteamWrapper** (run `open ~/Applications` to find it) and click **Remove**, or double-click `Uninstall.command` in the downloaded folder.

Uninstalling deletes Wine, the bottle, Steam, **every game installed through it**, the logs, both apps, and the MacSteamWrapper folder and zip in Downloads. Games with Steam Cloud, including Risk of Rain 2, keep their saves online. Rosetta 2 stays, because it's part of macOS.

### Remove everything by hand

If the uninstaller itself won't run, these commands do the same thing. Run the first one only if Steam might still be open.
```
WS="$(find ~/Library/Application\ Support/MacSteamWrapper/runtime -name wineserver -type f -print -quit 2>/dev/null)"; [ -n "$WS" ] && DYLD_FALLBACK_LIBRARY_PATH="$HOME/Library/Application Support/MacSteamWrapper/runtime/Frameworks" WINEPREFIX="$HOME/Library/Application Support/MacSteamWrapper/prefix" "$WS" -k
rm -rf ~/Library/Application\ Support/MacSteamWrapper ~/Applications/MacSteamWrapper.app ~/Applications/Uninstall\ MacSteamWrapper.app
rm -rf ~/Downloads/MacSteamWrapper-main ~/Downloads/MacSteamWrapper-main.zip
```

---

## For developers

| What | Command |
|---|---|
| Check every script for mistakes | `shellcheck -x install.sh Install.command Uninstall.command lib/*.sh scripts/*.sh` |
| Install into a test folder instead of the real one | `echo 'MSW_HOME="$HOME/msw-test/MacSteamWrapper"' > config/local.env` then `bash install.sh` |
| Install without opening Steam or building apps (what CI runs) | `bash install.sh --ci` |
| Run only one install step | `bash scripts/01-install-deps.sh`, `bash scripts/02-create-prefix.sh`, `bash scripts/03-install-steam.sh`, `bash scripts/04-first-run.sh` |

The test folder's name must contain `MacSteamWrapper`, otherwise the uninstaller refuses to delete it. Remove `config/local.env` when you're done testing.
