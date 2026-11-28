# MacSteamWrapper

Play Windows-only Steam games on an Apple Silicon Mac, for free.

MacSteamWrapper installs the **Windows version of Steam** inside Wine with one Terminal command, translates DirectX graphics to Apple's Metal, and gives you a normal Mac app to open it. Sign in, install your games, and press **Play** like you would on a PC. Online multiplayer with Windows friends works the same way it does on Windows, through your Steam friends list.

> **Status: early testing.** Steam installs, signs in and runs games on an M1 MacBook Air with macOS 27. Expect rough edges, and [send a report](#troubleshooting-and-reports) when something breaks.
>
> **All Terminal commands:** [docs/COMMANDS.md](docs/COMMANDS.md) · **Tested games:** [docs/COMPAT.md](docs/COMPAT.md) · **Fixes:** [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

---

## Contents

- [What you need](#what-you-need)
- [Install](#install)
- [Play](#play)
- [Which games work](#which-games-work)
- [Getting good frame rates](#getting-good-frame-rates)
- [Commands](#commands)
- [Settings](#settings)
- [Uninstall](#uninstall)
- [How it works](#how-it-works)
- [Troubleshooting and reports](#troubleshooting-and-reports)
- [Project layout](#project-layout)
- [Roadmap](#roadmap)
- [Credits and license](#credits-and-license)

---

## What you need

| | |
|---|---|
| **Mac** | Apple Silicon: M1, M2, M3, M4 or M5. Intel Macs aren't supported. |
| **macOS** | macOS 27. Versions 14–26 may work but aren't tested. See [macOS 28](#macos-28) below. |
| **Memory** | 16 GB recommended. 8 GB works for lighter games if you close other apps. |
| **Disk** | About 5 GB for Wine and Steam, plus your games. |
| **Steam account** | You play games you own; nothing here buys, unlocks or bypasses anything. |

---

## Install

1. Download this repo as a zip: green **Code** button → **Download ZIP**. Unzip it in your Downloads folder.
2. Open **Terminal** (Applications → Utilities → Terminal), paste this line and press Return:

   ```
   bash ~/Downloads/MacSteamWrapper-main/install.sh
   ```

3. Enter your Mac password if asked. It's only used to install Rosetta 2, Apple's tool for running Intel code.
4. Wait 10–30 minutes. The installer downloads Wine and Steam, sets everything up, lets Steam finish its first update, then opens Steam.

You can also double-click `Install.command` in the downloaded folder. If macOS says it "can't be opened", use the Terminal line; it does the same thing.

Running the install line again is safe. It skips finished steps, and it's also how you **update**: download the new zip and run it, and Steam, your games and your settings are kept.

---

## Play

1. Open **MacSteamWrapper**. It's in the Applications folder inside your home folder; run `open ~/Applications` to find it, and drag it to the Dock.
2. Sign in to Steam, install a game, and press **Play**.
3. **If the game ignores your keyboard or mouse,** press Cmd+Tab to switch to another app, then Cmd+Tab back. Many games, especially ones made in Unity, don't get keyboard focus on launch under Wine; switching away and back fixes it.

Good to know:
- **Invite friends through the Steam friends list.** The in-game Steam overlay is unreliable under Wine; turning it off per game (Properties → General → *Enable the Steam Overlay while in-game*) avoids crashes and input problems.
- **The first launch of a game is usually slower** while its graphics shaders are translated and cached; later launches are faster.
- **Games live inside the install folder** (`~/Library/Application Support/MacSteamWrapper`). Uninstalling deletes them; games with Steam Cloud keep their saves online.

---

## Which games work

| Game uses | Works? |
|---|---|
| **DirectX 10 or 11** | **Yes, the main target.** Translated to Metal by DXMT. This covers many indie games and older big releases. |
| DirectX 9 | Not tested yet. Wine's own renderer handles it; expect lighter games to do better than heavy ones. |
| DirectX 12 | Limited. Only Apple's D3DMetal handles it, and turning it on currently breaks Steam's own window ([details](#graphics-dxmt-and-d3dmetal)). |
| Vulkan or OpenGL | Not tested yet. Wine supports both, Vulkan through the bundled MoltenVK. |
| **Kernel-level anti-cheat** | **No.** Many competitive shooters (Valorant, Fortnite, Call of Duty) won't run under any Wine-based tool. |

A game's store page lists its DirectX version under *System Requirements*. Results from real Macs are collected in [docs/COMPAT.md](docs/COMPAT.md); please add yours.

---

## Getting good frame rates

Performance depends mostly on your Mac's GPU and the game. These help the most:

- **Lower the game's resolution or render scale.** The bottle runs in Retina mode, so games can default to your display's full resolution, which is expensive. Dropping to 1080p or lowering the render scale is usually the biggest single gain, especially on base M1/M2 chips.
- **Watch the FPS counter** while you tune settings: start Steam with `launch.sh --fps`, or add `SHOW_FPS="1"` to your [settings](#settings).
- **Stay on DXMT** (the default) for DirectX 10/11 games.
- **Close other apps**, especially browsers. On 8 GB Macs, memory runs out before the GPU does.
- **Plug in, and turn off Low Power Mode** (System Settings → Battery) on laptops.
- **Give it a minute.** The first few minutes of a new game can stutter while shaders compile; it smooths out, and it's faster next time.
- **Turn off the Steam overlay** for the game (see [Play](#play)).

---

## Commands

The most common ones; **every command, with explanations, is in [docs/COMMANDS.md](docs/COMMANDS.md).**

| What | Command |
|---|---|
| Install or update | `bash ~/Downloads/MacSteamWrapper-main/install.sh` |
| Open Steam | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Open Steam and start a game | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --game <app ID>` |
| Show the FPS counter | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --fps` |
| Force-quit Steam | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop` |
| Save a problem report to the Desktop | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh` |
| Uninstall everything | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/uninstall.sh` |

A game's app ID is the number in its store address: `store.steampowered.com/app/632360/...` is 632360.

---

## Settings

Settings go in `~/Library/Application Support/MacSteamWrapper/bin/config/local.env`, one per line; anything you leave out uses the default from `config/default.env`. After a change, force-quit Steam and open it again. [docs/COMMANDS.md](docs/COMMANDS.md#settings) has ready-made commands for the common changes.

| Setting | Default | What it does |
|---|---|---|
| `GRAPHICS_BACKEND` | `dxmt` | DirectX translator. `dxmt` for DirectX 10/11. `d3dmetal` adds DirectX 12 but breaks Steam's own window. `wined3d` is Wine's slow built-in one, for troubleshooting. |
| `SHOW_FPS` | `0` | `1` shows Apple's Metal performance overlay in games. |
| `WINDOWS_VERSION` | `win10` | The Windows version programs see. `win7` fixes some Steam window problems. |
| `STEAM_ARGS` | `-cef-disable-gpu -cef-disable-gpu-compositing` | Extra flags for Steam. The defaults turn off GPU drawing in Steam's own window, which is unreliable under Wine. Games aren't affected. |
| `SYNC_MODE` | `msync` | How Wine synchronizes threads. `msync` is fastest on macOS; `esync` or `none` if a game hangs. |
| `X86_TRANSLATOR` | `rosetta` | How Intel code runs. `fex` is planned for macOS 28. |
| `WINE_ENGINE_URL` | Sikarugir `WS12WineSikarugir10.0_6` | Wine build to download. |
| `WINE_TEMPLATE_URL` | Sikarugir `Template-1.0.11` | Support libraries and graphics translators. |
| `WINE_ENGINE_SHA256`, `WINE_TEMPLATE_SHA256` | empty | Set to refuse downloads that don't match. |

---

## Uninstall

Open **Uninstall MacSteamWrapper** (in `~/Applications`) and click **Remove**, or double-click `Uninstall.command` in the downloaded folder, or run `uninstall.sh` (add `--dry-run` to preview).

It removes everything MacSteamWrapper put on the Mac:

| Path | What |
|---|---|
| `~/Library/Application Support/MacSteamWrapper` | Wine, the Windows bottle, Steam, your games, logs, settings |
| `~/Applications/MacSteamWrapper.app` and `Uninstall MacSteamWrapper.app` | The two apps |
| `~/Downloads/MacSteamWrapper*` | The downloaded zip and folder (never a Git checkout) |

Wine normally scatters menu entries, desktop shortcuts and caches across hidden folders in your home folder. MacSteamWrapper keeps all of that inside its install folder, so nothing is left behind. **What stays:** Rosetta 2, which is part of macOS, and a Dock icon if you added one.

---

## How it works

```
Windows game (x86-64, DirectX)
        │
Windows Steam client, downloaded from Valve
        │
Wine 10 (Sikarugir engine) ── runs Windows programs on macOS
        ├── Graphics: DXMT (DirectX 10/11) → Metal
        │             or D3DMetal (DirectX 11/12) → Metal
        └── CPU: Rosetta 2 translates x86-64 code to Apple Silicon
        │
macOS on Apple Silicon
```

### What the installer does

| Step | Script | What happens |
|---|---|---|
| 1 | `01-install-deps.sh` | Installs Rosetta 2. Downloads the Wine engine and its support libraries (DXMT, D3DMetal, MoltenVK, GStreamer) straight from the Sikarugir project's GitHub releases. No Homebrew needed. |
| 2 | `02-create-prefix.sh` | Creates the Windows "bottle", a private C: drive that Steam and your games live in. Sets the Windows version and Retina mode. |
| 3 | `03-install-steam.sh` | Downloads `SteamSetup.exe` from Valve and installs it silently. |
| 4 | `04-first-run.sh` | Starts Steam once so it downloads its ~240 MB update, then stops it. Under Wine the updater can hang when handing off to the new client, so doing it here makes your first real launch go straight to sign-in. |
| 5 | `install.sh` | Copies the scripts into the install folder and builds the two apps on your Mac, so Gatekeeper doesn't block them. |

Every Wine program runs with its menu entries, caches and shortcuts redirected into the install folder, which is what makes uninstalling clean.

### Why these pieces

**Wine engine: Sikarugir Wine 10.0.** Tested side by side on a Mac:
- **Apple's Game Porting Toolkit Wine (7.7):** the 2026 Steam client crashes at startup (a page fault at address `0x81` in `bcrypt.dll`). Whisky has the same limit.
- **Sikarugir Wine 11.0:** can't start a second program, so the Steam installer never runs.
- **Sikarugir Wine 10.0:** installs and runs Steam.

<a id="graphics-dxmt-and-d3dmetal"></a>**Graphics: DXMT by default.** On this Wine engine, the chosen translator loads into *every* program, including Steam's built-in browser that draws its window. Steam's browser works with DXMT and with Wine's own renderer, but not with D3DMetal; with D3DMetal its sign-in and library windows never appear. DXMT covers DirectX 10 and 11, which is most games. D3DMetal stays available for DirectX 12 games; the plan is to load it only for games once Wine allows choosing per program.

<a id="macos-28"></a>**macOS 28.** macOS 27 is the last version with Rosetta 2 for general use; from macOS 28 (expected autumn 2027) Apple keeps it only for a limited set of older games. Wine needs Rosetta to run Windows code today, so MacSteamWrapper will need an alternative such as the FEX emulator. The `X86_TRANSLATOR` setting is the switch for that.

### Safety of the downloads

| Download | From | Checked |
|---|---|---|
| Wine engine and support libraries | Sikarugir project, GitHub releases | Apple's D3DMetal inside has a valid, unmodified Apple signature. Wine itself is built by the project and unsigned, as is normal for Wine on macOS. |
| `SteamSetup.exe` | Valve's CDN | Signed by Valve Corp., unmodified. |
| Steam client updates | Valve | Downloaded by Steam itself. |

Set `WINE_ENGINE_SHA256` and `WINE_TEMPLATE_SHA256` to make the installer refuse any file that doesn't match a known-good version.

---

## Troubleshooting and reports

The fixes people hit most:

| Problem | Fix |
|---|---|
| Game ignores keyboard or mouse | Cmd+Tab away and back |
| Steam stuck on "Update complete, launching Steam..." | `launch.sh --stop`, then open Steam again |
| Game says it can't initialize DirectX / graphics | Update MacSteamWrapper (download the new zip and run the install line) |
| Steam won't quit or settings don't apply | `launch.sh --stop` |

More in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

**To report a problem,** run this; it saves `msw-report.txt` to your Desktop and shows it in Finder. Attach it to a GitHub issue or send it to whoever is helping you.

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh
```

If the install never finished, run `bash ~/Downloads/MacSteamWrapper-main/scripts/report.sh` instead.

---

## Project layout

```
.
├── install.sh                 # Entry point: runs the steps below
├── Install.command            # Double-click installer
├── Uninstall.command          # Double-click uninstaller
├── config/default.env         # Default settings (override in local.env)
├── lib/common.sh              # Shared helpers: settings, checks, Wine environment
├── scripts/
│   ├── 01-install-deps.sh     # Rosetta 2 + Wine engine download
│   ├── 02-create-prefix.sh    # Create the Windows bottle
│   ├── 03-install-steam.sh    # Download and install Windows Steam
│   ├── 04-first-run.sh        # Let Steam finish its first update
│   ├── launch.sh              # Open Steam or a game
│   ├── game-watch.sh          # Notices games starting and stopping (base for per-game fixes)
│   ├── make-app.sh            # Build the launcher and uninstaller apps
│   ├── report.sh              # Full problem report to the Desktop
│   ├── doctor.sh              # Short status check
│   ├── import-gptk.sh         # Optional: newer D3DMetal from Apple's download
│   └── uninstall.sh           # Remove everything (--dry-run to preview)
├── docs/
│   ├── COMMANDS.md            # Every Terminal command
│   ├── COMPAT.md              # Tested games and Macs
│   ├── TROUBLESHOOTING.md     # Known problems and fixes
│   └── LOG.md                 # Raw notes from test runs
├── .github/workflows/         # Automated install test on a Mac
└── app/                       # Future SwiftUI launcher
```

---

## Roadmap

**Done**
- One-command install, launcher and uninstaller apps, clean uninstall
- Wine engine that runs the 2026 Steam client; DXMT for DirectX 10/11
- Steam's first update handled during install
- Problem reports and a full command reference
- Automated install test on GitHub's Macs (needs a public repo or paid Actions minutes for Mac runners)

**Next**
- Test more games on more Macs, and multiplayer with Windows friends
- Fix keyboard focus on game launch automatically, instead of Cmd+Tab (game detection is in place: `game-watch.sh`)
- Let D3DMetal load only for games, enabling DirectX 12 without breaking Steam's window
- A SwiftUI app with install progress, a game list and per-game settings
- macOS 28 support without Rosetta 2 (FEX)
- Code signing and notarization ($99/year Apple Developer account)

---

## Credits and license

MacSteamWrapper only downloads and configures other people's work:

- [Wine](https://www.winehq.org/)
- [Sikarugir](https://github.com/Sikarugir-App) Wine engines and wrapper libraries
- [DXMT](https://github.com/3Shain/dxmt)
- [Apple Game Porting Toolkit / D3DMetal](https://developer.apple.com/games/game-porting-toolkit/)
- [MoltenVK](https://github.com/KhronosGroup/MoltenVK)
- Earlier work by CodeWeavers (CrossOver), Whisky, Gcenx and Heroic

License: TBD. D3DMetal is licensed by Apple and is never included in this repo; the installer downloads it with the Sikarugir support files. Not affiliated with Valve, Apple or any game developer.
