# Mac Steam Wrapper (working title)

A free, scriptable way to run the **Windows version of Steam** and **DirectX 11 Windows games** on Apple Silicon Macs, built by bundling existing open-source and Apple components.

The first target game is **Risk of Rain 2**, including online multiplayer with Windows players.

> **Status:** Planning. Nothing has been tested yet.

---

## Goals

1. Install and launch Windows Steam on macOS with a few scripts.
2. Run Risk of Rain 2 (DirectX 11) at playable frame rates.
3. Join and host online multiplayer lobbies with Windows players.
4. Switch between graphics backends (D3DMetal / DXVK) without reinstalling.
5. Keep running after macOS 28 removes general Rosetta support.
6. Later, wrap the scripts in a simple SwiftUI launcher app.

## Non-goals

- Writing our own Wine, DirectX translator, or x86 emulator.
- Games that use kernel-level anti-cheat (these won't run under Wine).
- Intel Macs.
- Redistributing Apple's D3DMetal (users download it under Apple's license).

---

## Supported hardware and software

| Item | Requirement |
|---|---|
| Chip | Apple Silicon M2, M3, M4, or M5 (any tier) |
| RAM | 16 GB recommended, 8 GB minimum |
| macOS | macOS 27 (Golden Gate) |
| Disk | ~20 GB free (Wine, Steam, Risk of Rain 2) |
| Future | macOS 28+ support planned via FEX in place of Rosetta 2 |

### Test machine

Fill this in. Compatibility results are only valid for the machine they came from.

| Field | Value |
|---|---|
| Model | _e.g. MacBook Air 13" 2023_ |
| Chip | _e.g. M2_ |
| RAM | _e.g. 16 GB_ |
| macOS version | _e.g. 27.1_ |

---

## How it works

```
Windows game (x86_64, DirectX 11)
        │
        ▼
Windows Steam client (x86_64)
        │
        ▼
Wine  ── translates Windows API calls to macOS
        │
        ├── Graphics: D3DMetal (Apple GPTK)  or  DXVK → MoltenVK → Metal
        │
        └── CPU: Rosetta 2 (macOS 27)  or  FEX (macOS 28+)
        │
        ▼
macOS on Apple Silicon
```

### Swappable layers

The scripts treat two layers as settings, not hard-coded choices:

- **Graphics backend:** `d3dmetal` (default) or `dxvk`. Some games render correctly on one and not the other.
- **x86 translator:** `rosetta` (default on macOS 27) or `fex` (needed on macOS 28+).

Both are set in `config/`, so changing them doesn't need a reinstall.

---

## Repo layout

```
.
├── README.md
├── scripts/
│   ├── 01-install-deps.sh     # Rosetta 2, Homebrew, Wine, graphics backend
│   ├── 02-create-prefix.sh    # Create a clean Wine prefix ("bottle")
│   ├── 03-install-steam.sh    # Download and run SteamSetup.exe in the prefix
│   └── launch.sh              # Launch Steam or a game with the right env vars
├── config/
│   ├── default.env            # Paths, prefix location, chosen backends
│   ├── d3dmetal.env           # Env vars for the D3DMetal backend
│   ├── dxvk.env               # Env vars for the DXVK backend
│   ├── rosetta.env            # Env vars for Rosetta 2 (macOS 27)
│   └── fex.env                # Env vars for FEX (macOS 28+), planned
├── docs/
│   ├── LOG.md                 # Raw output and errors from each attempt
│   ├── COMPAT.md              # Games tested, settings, results
│   └── TROUBLESHOOTING.md     # Known problems and fixes
└── app/                       # SwiftUI launcher (later)
```

Wine prefixes, installers, game files, and logs are excluded by `.gitignore` and must never be committed.

---

## Roadmap

### Phase 0: Manual proof of concept
- [ ] Install Rosetta 2 and Homebrew
- [ ] Install Wine and the Game Porting Toolkit (D3DMetal)
- [ ] Create a Wine prefix by hand
- [ ] Install and log in to Windows Steam
- [ ] Install and launch Risk of Rain 2
- [ ] Play a solo run to stage 3+
- [ ] Join a friend's multiplayer lobby
- [ ] Host a multiplayer lobby
- [ ] Record every command and error in `docs/LOG.md`

### Phase 1: Scripts
- [ ] Turn the working manual steps into `scripts/01`–`03`
- [ ] Write `launch.sh` with backend selection from `config/`
- [ ] Run the scripts on a clean prefix and confirm they reproduce Phase 0
- [ ] Add DXVK as a second graphics backend

### Phase 2: Hardening
- [ ] Fix Steam's built-in browser and login issues (CEF flags)
- [ ] Enable E-Sync / M-Sync and measure the difference
- [ ] Write `TROUBLESHOOTING.md` from issues found so far
- [ ] Test on a second Mac model if possible
- [ ] Test 3–5 other DX11 games and record them in `COMPAT.md`

### Phase 3: macOS 28 readiness
- [ ] Research ARM64 Wine + FEX builds
- [ ] Add `fex.env` and a translator switch to the scripts
- [ ] Test on the macOS 28 beta when available

### Phase 4: Launcher app
- [ ] SwiftUI app that runs the scripts with progress output
- [ ] Game list, per-game backend settings, log viewer
- [ ] Optional: code signing and notarization ($99/year Apple Developer account)

---

## Multiplayer notes

- Mac players appear as Windows players to Steam, so lobbies and invites with Windows friends should work without any special cross-play support.
- Risk of Rain 2 is not known to use anti-cheat. This still needs to be confirmed in Phase 0.
- The Steam overlay is often unreliable under Wine. Invite friends through the Steam friends list instead.
- Hosting is heavier than joining. In late-game runs, having a Windows PC friend host may be smoother.

---

## Known risks

| Risk | Impact | Plan |
|---|---|---|
| Rosetta 2 removed in macOS 28 (2027) | Wine x86 games stop running | Swappable translator, FEX path in Phase 3 |
| macOS updates break the setup | Scripts stop working | Re-test after each update, log in `LOG.md` |
| Steam's browser crashes under Wine | Store or login fails | CEF launch flags, documented in troubleshooting |
| A game renders incorrectly | Missing textures, crashes | Switch between D3DMetal and DXVK |
| 8 GB Macs run out of memory | Stutter in late-game | Document as minimum, recommend 16 GB |

---

## Logging results

After each attempt, add an entry to `docs/LOG.md`:

```
## YYYY-MM-DD: short description
Mac: M2 / 16 GB / macOS 27.x
Backend: d3dmetal | dxvk    Translator: rosetta | fex
Command run:
<paste>
Output / error:
<paste>
Result: worked | failed | partial
```

Add finished game results to `docs/COMPAT.md`:

| Game | DX | Backend | Mac | macOS | Solo | Multiplayer | Notes |
|---|---|---|---|---|---|---|---|
| Risk of Rain 2 | 11 | | | | | | |

---

## Credits

This project bundles and configures other people's work:

- [Wine](https://www.winehq.org/)
- [Apple Game Porting Toolkit / D3DMetal](https://developer.apple.com/games/game-porting-toolkit/)
- [DXVK](https://github.com/doitsujin/dxvk) and [MoltenVK](https://github.com/KhronosGroup/MoltenVK)
- [FEX](https://github.com/FEX-Emu/FEX)
- Prior work by CrossOver (CodeWeavers), Whisky, and Gcenx's Wine builds

## License

TBD. Note that D3DMetal is licensed by Apple and cannot be redistributed in this repo.
