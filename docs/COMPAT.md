# Compatibility

Games tested with MacSteamWrapper on real Macs. Results only hold for the Mac, macOS version and MacSteamWrapper version they came from, so please include those.

**Ratings**
- **Works:** plays start to finish with no workarounds.
- **Works with fix:** plays well after a workaround listed in Notes.
- **Runs:** starts and is playable, with problems.
- **Broken:** doesn't start or isn't playable.
- **Untested:** waiting for a report.

## Games

| Game | DirectX | Rating | Backend | Mac | macOS | Multiplayer | Notes |
|---|---|---|---|---|---|---|---|
| Gamble With Your Friends | 11 | Works with fix | | M1, 8 GB | 27.0.1 | Not tested | Keyboard doesn't respond at first; Cmd+Tab away and back fixes it. |
| Risk of Rain 2 | 11 | Untested | dxmt | | | | Before the DXMT fix it failed with "Failed to initialize player ... InitializeEngineGraphics failed" (no DirectX translator loaded). Needs a retest on the current version. |

## Steam client

| Mac | macOS | Wine engine | Result |
|---|---|---|---|
| M1 MacBook Air, 8 GB | 27.0.1 | Sikarugir 10.0_6 | Installs, updates, signs in, runs games. The first update hung on "launching Steam" before `04-first-run.sh` was added. |
| GitHub Actions M2 Pro (virtual), 14 GB | 26.7.2 | Sikarugir 10.0_6 | Installs, updates and opens the sign-in window (automated test). |

## Adding a result

Copy a row into the Games table and fill it in. Find your MacSteamWrapper settings with:

```
bash ~/Library/Application\ Support/MacSteamWrapper/bin/scripts/doctor.sh
```

The `Settings:` line shows the backend; `macOS:` and `Chip:` show the rest. If a game is broken, attach the file from `report.sh` (see [COMMANDS.md](COMMANDS.md#problem-reports)).
