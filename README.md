# MacSteamWrapper

A free, one-command way to run the **Windows version of Steam** and **DirectX 11/12 Windows games** on Apple Silicon Macs, built by bundling existing open-source and Apple components.

The first target game is **Risk of Rain 2**, including online multiplayer with Windows players.

> **Status:** Phase 1 scripts written, **not yet tested on a real Mac**. Expect bugs. If you try it, run `doctor.sh` and send the output (see [Reporting problems](#reporting-problems)).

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

After that, open Steam any time from **Applications → MacSteamWrapper**.

### Removing it

Open **Applications → Uninstall MacSteamWrapper** and click **Remove**. That's it.

It deletes everything MacSteamWrapper put on the Mac: Wine, the Windows bottle, Steam, every game installed through it, logs, and both apps. Games with Steam Cloud (including Risk of Rain 2) keep their saves online. Afterwards, delete the folder you downloaded, and drag the icon out of the Dock if you added it.

Other ways to uninstall: double-click `Uninstall.command` in the downloaded folder, or run `uninstall.sh` (add `--dry-run` to see what would be deleted without deleting anything).

**What stays:** Rosetta 2, because it's part of macOS and other apps use it.

**Where everything lives:** MacSteamWrapper only writes to these places, and the uninstaller removes all of them:

| Path | What |
|---|---|
| `~/Library/Application Support/MacSteamWrapper` | Wine, the bottle, Steam, games, logs, settings |
| `~/Applications/MacSteamWrapper.app` | Launcher |
| `~/Applications/Uninstall MacSteamWrapper.app` | Uninstaller |

Wine normally also writes menu entries, desktop shortcuts and caches into hidden folders in your home folder. MacSteamWrapper turns that off and keeps those files inside the install folder instead. The automated Mac test installs, uninstalls, and fails if any Wine or Steam files are left anywhere in the home folder.

### Good to know

- **Games live inside the install folder** (`~/Library/Application Support/MacSteamWrapper`). Uninstalling deletes them.
- **The first Steam launch updates itself** and can sit on a blank window for a few minutes.
- **Invite friends through the Steam friends list.** The in-game Steam overlay often doesn't work.
- **Games with kernel anti-cheat won't run** (many competitive shooters). Risk of Rain 2 doesn't use it.

### Commands

| What | Command |
|---|---|
| Open Steam | open the **MacSteamWrapper** app, or `bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/launch.sh` |
| Start Risk of Rain 2 directly | `launch.sh --game 632360` |
| Show FPS overlay | `launch.sh --fps` |
| Force-quit Steam | `launch.sh --stop` |
| Diagnostics report | `doctor.sh` |
| Add D3DMetal from Apple's download | `import-gptk.sh <path to .dmg>` |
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
| GitHub Actions `macos-latest` | M2 Pro (virtual) | 14 GB | 26.7.2 | CI: install passes (2026-11-27), no GPU so no gameplay |

---

## How it works

```
Windows game (x86_64, DirectX 11/12)
        │
        ▼
Windows Steam client (x86_64), downloaded from Valve
        │
        ▼
Wine (Gcenx's prebuilt Game Porting Toolkit build)
        │
        ├── Graphics: D3DMetal (Apple)  → Metal
        │
        └── CPU: Rosetta 2 (macOS 27)   or  FEX (macOS 28+, planned)
        │
        ▼
macOS on Apple Silicon
```

The installer:

1. **`01-install-deps.sh`** installs Rosetta 2 and downloads the newest Wine runtime release straight from GitHub. No Homebrew needed (Homebrew disabled its Wine casks in September 2026).
2. **`02-create-prefix.sh`** creates the Windows "bottle", sets the Windows version and turns on Retina mode.
3. **`03-install-steam.sh`** downloads `SteamSetup.exe` from Valve and installs it silently, falling back to the normal installer window.
4. Copies the scripts into the install folder and builds **MacSteamWrapper.app** and **Uninstall MacSteamWrapper.app** locally with `osacompile`, so Gatekeeper doesn't block them.

### Settings

Defaults are in `config/default.env`. To change them, create `config/local.env` with only the lines you want to override, for example:

```
WINDOWS_VERSION="win7"
SHOW_FPS="1"
```

| Setting | Default | Notes |
|---|---|---|
| `GRAPHICS_BACKEND` | `d3dmetal` | `dxmt` planned |
| `X86_TRANSLATOR` | `rosetta` | `fex` planned for macOS 28 |
| `WINDOWS_VERSION` | `win10` | `win7` is a known fix for some Steam window problems |
| `STEAM_ARGS` | `-cef-disable-gpu -cef-disable-gpu-compositing` | Avoids Steam's black-window bug |
| `SYNC_MODE` | `msync` | `esync` or `none` |
| `WINE_RUNTIME_URL` | newest Gcenx GPTK release | Pin an exact build |
| `WINE_RUNTIME_SHA256` | empty | Verify the pinned build |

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
│   ├── launch.sh              # Start Steam or a game
│   ├── make-app.sh            # Build the launcher and uninstaller apps
│   ├── import-gptk.sh         # Add D3DMetal from Apple's GPTK .dmg
│   ├── doctor.sh              # Diagnostics report
│   └── uninstall.sh           # Remove everything (--dry-run to preview)
├── config/default.env         # Default settings (override in local.env)
├── docs/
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
- [ ] First real-Mac test: Steam logs in
- [ ] Risk of Rain 2 solo run to stage 3+
- [ ] Join and host a multiplayer lobby

### Phase 2: Hardening
- [ ] Fix whatever the first real-Mac tests find
- [ ] Pin a known-good Wine runtime with a checksum
- [ ] DXMT as a second graphics backend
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
| Runtime lacks D3DMetal | DX11/12 games fail | `import-gptk.sh` with Apple's .dmg |
| Gcenx changes release format | Download step fails | Pin `WINE_RUNTIME_URL` |
| 8 GB Macs run out of memory | Stutter in late-game | Documented minimum, 16 GB recommended |

---

## Reporting problems

Run this and paste the whole output into an issue or `docs/LOG.md`:

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/doctor.sh
```

If install failed before that folder existed, run `bash ~/Downloads/MacSteamWrapper-main/scripts/doctor.sh` instead.

---

## Credits

This project downloads and configures other people's work:

- [Wine](https://www.winehq.org/)
- [Gcenx's Game Porting Toolkit builds](https://github.com/Gcenx/game-porting-toolkit)
- [Apple Game Porting Toolkit / D3DMetal](https://developer.apple.com/games/game-porting-toolkit/)
- [DXMT](https://github.com/3Shain/dxmt)
- [FEX](https://github.com/FEX-Emu/FEX)
- Prior work by CrossOver (CodeWeavers), Whisky, Sikarugir, and Heroic

## License

TBD. D3DMetal is licensed by Apple and is never included in this repo.
