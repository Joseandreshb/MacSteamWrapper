# MacSteamWrapper

A free, one-command way to run the **Windows version of Steam** and **DirectX 11/12 Windows games** on Apple Silicon Macs, built by bundling existing open-source and Apple components.

The first target game is **Risk of Rain 2**, including online multiplayer with Windows players.

> **Status:** Early testing. Steam installs and opens its sign-in window on GitHub's test Mac; first real-Mac testing (M1, macOS 27) is in progress. Expect bugs, and send a report if something breaks (see [Reporting problems](#reporting-problems)).
>
> **All Terminal commands:** [docs/COMMANDS.md](docs/COMMANDS.md)

---

## Quick start (for players)

You need an Apple Silicon Mac (M2–M5), macOS 27, and about 20 GB free.

1. Download this repo as a zip (green **Code** button → **Download ZIP**) and unzip it in Downloads.
2. Open **Terminal** (Applications → Utilities → Terminal) and paste:

   ```
   bash ~/Downloads/MacSteamWrapper-main/install.sh
   ```

   You can also double-click `Install.command`. If macOS says it "can't be opened", use the Terminal line instead: it does the same thing.
3. Enter your Mac password if asked (for installing Rosetta 2). The install downloads Wine and Steam and takes 10–30 minutes.
4. Steam opens. Log in, install Risk of Rain 2, and press **Play**.

After that, open Steam any time from **MacSteamWrapper** in the Applications folder inside your home folder (run `open ~/Applications` to find it, then drag it to the Dock).

### Removing it

Open **Applications → Uninstall MacSteamWrapper** and click **Remove**. That's it.

It deletes everything MacSteamWrapper put on the Mac: Wine, the Windows bottle, Steam, every game installed through it, logs, both apps, and the MacSteamWrapper folder and zip in Downloads. Games with Steam Cloud (including Risk of Rain 2) keep their saves online. If you added the icon to the Dock, drag it out.

A downloaded folder is only deleted if its name starts with `MacSteamWrapper`, it contains MacSteamWrapper's own scripts, and it isn't a Git checkout.

Other ways to uninstall: double-click `Uninstall.command` in the downloaded folder, or run `uninstall.sh` (add `--dry-run` to see what would be deleted without deleting anything).

**What stays:** Rosetta 2, because it's part of macOS and other apps use it.

**Where everything lives:** MacSteamWrapper only writes to these places, and the uninstaller removes all of them:

| Path | What |
|---|---|
| `~/Library/Application Support/MacSteamWrapper` | Wine, the bottle, Steam, games, logs, settings |
| `~/Applications/MacSteamWrapper.app` | Launcher |
| `~/Applications/Uninstall MacSteamWrapper.app` | Uninstaller |
| `~/Downloads/MacSteamWrapper*` | The zip and folder you downloaded |

Wine normally also writes menu entries, desktop shortcuts and caches into hidden folders in your home folder. MacSteamWrapper turns that off and keeps those files inside the install folder instead. The automated Mac test installs, uninstalls, and fails if any Wine or Steam files are left anywhere in the home folder.

### Good to know

- **Games live inside the install folder** (`~/Library/Application Support/MacSteamWrapper`). Uninstalling deletes them.
- **The first Steam launch updates itself** and can sit on a blank window for a few minutes. If it stays on "Update complete, launching Steam..." for more than 5 minutes, stop Steam and open it again (see [When Steam gets stuck](docs/COMMANDS.md#when-steam-gets-stuck)).
- **Invite friends through the Steam friends list.** The in-game Steam overlay often doesn't work.
- **Games with kernel anti-cheat won't run** (many competitive shooters). Risk of Rain 2 doesn't use it.

### Commands

The most common ones are below. **Every command, with explanations, is in [docs/COMMANDS.md](docs/COMMANDS.md).**

| What | Command |
|---|---|
| Install or update | `bash ~/Downloads/MacSteamWrapper-main/install.sh` |
| Open Steam | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Open Steam and start Risk of Rain 2 | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --game 632360` |
| Force-quit Steam | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh --stop` |
| Save a problem report to the Desktop | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh` |
| Uninstall everything | `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/uninstall.sh` |

---|---|
| Open Steam | open the **MacSteamWrapper** app, or `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Start Risk of Rain 2 directly | `launch.sh --game 632360` |
| Show FPS overlay | `launch.sh --fps` |
| Force-quit Steam | `launch.sh --stop` |
| Diagnostics report | `doctor.sh` |
| Use a newer D3DMetal from Apple's download | `import-gptk.sh <path to .dmg>` |
| Uninstall everything | **Uninstall MacSteamWrapper** app, or `uninstall.sh` |
| See what uninstall would delete | `uninstall.sh --dry-run` |

All commands live in `~/Library/Application Support/MacSteamWrapper/bin/scripts/`.

---

## Goals

1. Install and launch Windows Steam on macOS with one command.
2. Run Risk of Rain 2 (DirectX 11) at playable frame rates.
3. Join and host online multiplayer lobbies with Windows players.
4. Run other DX11/DX12 games where the translation layers allow.
5. Keep running after macOS 28 removes general Rosetta support.
6. Later, replace the AppleScript launcher with a SwiftUI app.

## Non-goals

- Writing our own Wine, DirectX translator, or x86 emulator.
- Games that use kernel-level anti-cheat.
- Intel Macs.
- Redistributing Apple's D3DMetal (it's downloaded on the player's Mac under Apple's license).

---

## Supported hardware and software

| Item | Requirement |
|---|---|
| Chip | Apple Silicon M2, M3, M4, or M5 (any tier) |
| RAM | 16 GB recommended, 8 GB minimum |
| macOS | macOS 27 (Golden Gate). 14–26 may work but aren't the focus. |
| Disk | ~20 GB free (Wine, Steam, Risk of Rain 2) |
| Future | macOS 28+ support planned via FEX in place of Rosetta 2 |

### Test machines

Compatibility results are only valid for the machine they came from.

| Model | Chip | RAM | macOS | Tester |
|---|---|---|---|---|
| GitHub Actions `macos-latest` | M2 Pro (virtual) | 14 GB | 26.7.2 | CI: runtime, bottle, Steam install and a 4-minute Steam start-up |
| MacBook Air | M1 | 8 GB | 27.0.1 | Friend's Mac: Steam crashed on GPTK Wine 7.7; Steam installer couldn't start on the Wine 11.0 engine (2026-11-27); Wine 10.0 engine not tested yet |

---

## How it works

```
Windows game (x86_64, DirectX 11/12)
        │
        ▼
Windows Steam client (x86_64), downloaded from Valve
        │
        ▼
Wine 10 (Sikarugir engine)
        │
        ├── Graphics: DXMT (DX10/11, default) or D3DMetal 3.0 (Apple, DX11/12) → Metal
        │
        └── CPU: Rosetta 2 (macOS 27)   or  FEX (macOS 28+, planned)
        │
        ▼
macOS on Apple Silicon
```

The installer:

1. **`01-install-deps.sh`** installs Rosetta 2 and downloads the Wine runtime straight from the Sikarugir project's GitHub releases: a Wine 10 engine plus the wrapper's support libraries (D3DMetal, DXMT, MoltenVK, GStreamer). No Homebrew needed (Homebrew disabled its Wine casks in September 2026). An older install is updated in place; Steam and games stay.

   Why not Apple's GPTK Wine? It's Wine 7.7, and the 2026 64-bit Steam client crashes on it at startup (page fault at `0x81` inside Wine's `bcrypt.dll`). Whisky has the same limit.
2. **`02-create-prefix.sh`** creates the Windows "bottle", sets the Windows version and turns on Retina mode.
3. **`03-install-steam.sh`** downloads `SteamSetup.exe` from Valve and installs it silently, falling back to the normal installer window.
4. **`04-first-run.sh`** starts Steam once so it can download and install its ~240 MB first update, then stops it. Under Wine the updater can hang on "Update complete, launching Steam...", so doing this during install means the first real launch goes straight to the sign-in window.
5. Copies the scripts into the install folder and builds **MacSteamWrapper.app** and **Uninstall MacSteamWrapper.app** locally with `osacompile`, so Gatekeeper doesn't block them.

### Settings

Defaults are in `config/default.env`. To change them, create `config/local.env` with only the lines you want to override, for example:

```
WINDOWS_VERSION="win7"
SHOW_FPS="1"
```

| Setting | Default | Notes |
|---|---|---|
| `GRAPHICS_BACKEND` | `dxmt` | DXMT handles DirectX 10/11. `d3dmetal` adds DirectX 12 but currently breaks Steam's own window. `wined3d` is for troubleshooting |
| `X86_TRANSLATOR` | `rosetta` | `fex` planned for macOS 28 |
| `WINDOWS_VERSION` | `win10` | `win7` is a known fix for some Steam window problems |
| `STEAM_ARGS` | `-cef-disable-gpu -cef-disable-gpu-compositing` | Avoids Steam's black-window bug |
| `SYNC_MODE` | `msync` | `esync` or `none` |
| `WINE_ENGINE_URL` | Sikarugir `WS12WineSikarugir10.0_6` | Wine engine to download (11.0_1 can't start child processes) |
| `WINE_TEMPLATE_URL` | Sikarugir `Template-1.0.11` | Support libraries and renderers |
| `WINE_ENGINE_SHA256`, `WINE_TEMPLATE_SHA256` | empty | Set to refuse files that don't match |

---

## Repo layout

```
.
├── install.sh                 # Entry point: runs everything below
├── Install.command            # Double-click version of install.sh
├── Uninstall.command          # Double-click uninstaller
├── lib/common.sh              # Shared helpers: config, checks, Wine env
├── scripts/
│   ├── 01-install-deps.sh     # Rosetta 2 + Wine runtime download
│   ├── 02-create-prefix.sh    # Create the Windows bottle
│   ├── 03-install-steam.sh    # Download and install Windows Steam
│   ├── 04-first-run.sh        # Let Steam finish its first update, then stop it
│   ├── launch.sh              # Start Steam or a game
│   ├── make-app.sh            # Build the launcher and uninstaller apps
│   ├── import-gptk.sh         # Optional: newer D3DMetal from Apple's .dmg
│   ├── doctor.sh              # Short status check
│   ├── report.sh              # Full problem report to the Desktop
│   └── uninstall.sh           # Remove everything (--dry-run to preview)
├── config/default.env         # Default settings (override in local.env)
├── docs/
│   ├── COMMANDS.md            # Every Terminal command, explained
│   ├── LOG.md                 # Raw output and errors from each attempt
│   ├── COMPAT.md              # Games tested, settings, results
│   └── TROUBLESHOOTING.md     # Known problems and fixes
├── .github/workflows/         # macOS install test on GitHub Actions
└── app/                       # SwiftUI launcher (later)
```

---

## Roadmap

### Phase 0: Manual proof of concept
Skipped for now: no test Mac available. Phase 1 scripts are being tested through CI and friends' Macs instead.

### Phase 1: Scripts
- [x] One-command installer (`install.sh`) and double-click `Install.command`
- [x] Rosetta 2 + Wine runtime download without Homebrew
- [x] Bottle creation and Steam silent install
- [x] `launch.sh` with game launch, FPS overlay, stop
- [x] Locally built launcher app
- [x] `doctor.sh` diagnostics for bug reports
- [x] GitHub Actions install test on Apple Silicon
- [x] CI run passes end to end (Rosetta, GPTK 3.0-3 with D3DMetal, bottle, Steam installed)
- [x] First real-Mac test (M1, 8 GB, macOS 27.0.1): Steam crashed at startup on GPTK Wine 7.7
- [x] Switch to a Sikarugir Wine engine that runs current Steam (11.0_1 failed: child processes exit with code 1; 10.0_6 works)
- [x] CI: Steam installs, updates itself and opens its "Sign in to Steam" window on the Wine 10.0 engine (2026-11-27)
- [ ] Real-Mac test: Steam logs in
- [ ] Risk of Rain 2 solo run to stage 3+
- [ ] Join and host a multiplayer lobby

### Phase 2: Hardening
- [ ] Fix whatever the first real-Mac tests find
- [ ] Pin a known-good Wine runtime with a checksum
- [x] DXMT as a graphics backend, now the default: D3DMetal on the Wine 10.0 engine breaks Steam's own browser window
- [ ] D3DMetal for DirectX 12 games without breaking Steam's window (needs per-program DLL selection)
- [ ] Test on two or more Mac models
- [ ] Test 3–5 other DX11/DX12 games in `COMPAT.md`

### Phase 3: macOS 28 readiness
- [ ] ARM64 Wine + FEX builds
- [ ] Wire up `X86_TRANSLATOR=fex`
- [ ] Test on the macOS 28 beta

### Phase 4: Launcher app
- [ ] SwiftUI app with install progress, game list, per-game settings, log viewer
- [ ] Code signing and notarization ($99/year Apple Developer account)

---

## Known risks

| Risk | Impact | Plan |
|---|---|---|
| Steam updates break Steam under Wine | Black window or no login | `STEAM_ARGS`, `WINDOWS_VERSION=win7`, newer Wine runtime |
| macOS 27.3 beta changes local networking | Steam window never opens ("Unexpected Transport Error") | Reported by CrossOver users; wait for Wine/macOS fix |
| Rosetta 2 removed in macOS 28 (2027) | Wine x86 games stop running | FEX path in Phase 3 |
| A game breaks on DXMT | Crash or missing textures | Report it; `GRAPHICS_BACKEND=d3dmetal` works for games but breaks Steam's window |
| DirectX 12 games | Only D3DMetal supports them, and it breaks Steam's window | Per-program DLL selection (planned) |
| Sikarugir moves or removes its release files | Download step fails | Point `WINE_ENGINE_URL` / `WINE_TEMPLATE_URL` at the new files |
| 8 GB Macs run out of memory | Stutter in late-game | Documented minimum, 16 GB recommended |

---

## Reporting problems

Run this, then send the file `msw-report.txt` from your Desktop (it opens in Finder) as an issue, or paste it into `docs/LOG.md`:

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/report.sh
```

If the install failed before that folder existed, run `bash ~/Downloads/MacSteamWrapper-main/scripts/report.sh` instead.

---

## Credits

This project downloads and configures other people's work:

- [Wine](https://www.winehq.org/)
- [Sikarugir](https://github.com/Sikarugir-App) Wine engines and wrapper libraries
- [Apple Game Porting Toolkit / D3DMetal](https://developer.apple.com/games/game-porting-toolkit/)
- [DXMT](https://github.com/3Shain/dxmt)
- [FEX](https://github.com/FEX-Emu/FEX)
- Prior work by CrossOver (CodeWeavers), Whisky, Sikarugir, and Heroic

## License

TBD. D3DMetal is licensed by Apple and is never included in this repo; the installer downloads it with the Sikarugir support files.
