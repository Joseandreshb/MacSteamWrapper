#!/usr/bin/env bash
# game-watch.sh: background helper that notices when Windows games start and
# stop while Steam is running, and logs them to logs/game-watch.log.
#
# It's the shared base for per-game helpers planned on top of it (keyboard
# focus on launch, optional game volume). On its own it only detects and logs.
#
#   game-watch.sh          run the watcher (launch.sh starts it with Steam)
#   game-watch.sh --list   print the game processes running right now
#   game-watch.sh --stop   stop a running watcher
#
# Only one watcher runs at a time: a second one exits right away.
# Written for macOS's bash 3.2: no associative arrays, no ${var,,}.
set -uo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

INTERVAL="${MSW_WATCH_INTERVAL:-10}"       # seconds between checks (one ps call each)
STEAM_START_WAIT="${MSW_STEAM_START_WAIT:-180}"  # wait this long for Steam to appear
STEAM_GONE_AFTER="${MSW_STEAM_GONE_AFTER:-30}"   # Steam restarts itself during updates
GAME_GONE_AFTER="${MSW_GAME_GONE_AFTER:-25}"     # launchers often hand off to the game;
                                                  # keep this above INTERVAL
RUN_DIR="$MSW_HOME/run"
LOCK_DIR="$RUN_DIR/game-watch.lock"
WATCH_LOG="$LOG_DIR/game-watch.log"

# Programs under steamapps\common that aren't games. Matched case-insensitively
# against the whole command line. Steam runs the redistributable installers
# (Visual C++, DirectX, .NET, PhysX...) from "Steamworks Shared\_CommonRedist"
# or a game's own _CommonRedist folder the first time a game starts.
# No backslashes here: awk -v would turn "\r" and friends into control codes.
SKIP_PATTERNS="steamworks shared|_commonredist|vc_redist|vcredist|dxsetup|dxwebsetup|dotnetfx|ndp4|ndp48|windowsdesktop-runtime|physx|oalinst|ue4prereqsetup|ueprereqsetup|uninst|unins000|setup.exe|installer|unitycrashhandler|crashreportclient|crashpad_handler|crashhandler|crashreporter|steamerrorreporter|gameoverlayui|steamwebhelper|unrealcefsubprocess|cefsharp.browsersubprocess|cefsubprocess|easyanticheat|eaanticheat|beservice|battleye"

log() { printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$WATCH_LOG"; }

# One pass over the process list. Prints "STEAM" if Steam's client is running,
# then one "GAME <pid> <command>" line per game process.
scan() {
  ps -axo pid=,command= 2>/dev/null | awk -v skip="$SKIP_PATTERNS" '
    BEGIN { n = split(tolower(skip), pat, "|") }
    {
      pid = $1; cmd = $0; sub(/^[ \t]*[0-9]+[ \t]+/, "", cmd); c = tolower(cmd)
      if (c ~ /(^|[\\\/])steam\.exe( |$)/) steam = 1
      if (index(c, "\\steamapps\\common\\") == 0 || index(c, ".exe") == 0) next
      for (i = 1; i <= n; i++) if (pat[i] != "" && index(c, pat[i])) next
      print "GAME " pid " " cmd
    }
    END { if (steam) print "STEAM" }'
}

# ---------- single instance ----------

lock_pid() { cat "$LOCK_DIR/pid" 2>/dev/null; }

watcher_alive() {  # watcher_alive <pid>
  [ -n "${1:-}" ] && kill -0 "$1" 2>/dev/null \
    && ps -p "$1" -o command= 2>/dev/null | grep -q 'game-watch\.sh'
}

take_lock() {
  mkdir -p "$RUN_DIR"
  if mkdir "$LOCK_DIR" 2>/dev/null; then
    echo $$ >"$LOCK_DIR/pid"; return 0
  fi
  if watcher_alive "$(lock_pid)"; then return 1; fi
  # Left behind by a watcher that was killed or by a crash: take it over.
  rm -rf "$LOCK_DIR"
  mkdir "$LOCK_DIR" 2>/dev/null || return 1
  echo $$ >"$LOCK_DIR/pid"
}

release_lock() {
  [ "$(lock_pid)" = "$$" ] && rm -rf "$LOCK_DIR"
  return 0
}

# ---------- modes ----------

case "${1:-}" in
  --list)
    scan | awk '$1 == "GAME" { $1 = ""; sub(/^ /, ""); print }'
    exit 0 ;;
  --stop)
    pid="$(lock_pid)"
    if watcher_alive "$pid"; then
      kill -TERM "$pid" 2>/dev/null
      for _ in 1 2 3 4 5 6 7 8 9 10; do watcher_alive "$pid" || break; sleep 0.5; done
      watcher_alive "$pid" && kill -KILL "$pid" 2>/dev/null
    fi
    rm -rf "$LOCK_DIR"
    exit 0 ;;
  "") ;;
  *) die "Unknown option: $1 (use --list or --stop)" ;;
esac

ensure_dirs
if ! take_lock; then
  exit 0   # another watcher is already running
fi
# Keep the log small: start over when it passes 1 MB.
if [ -f "$WATCH_LOG" ] && [ "$(wc -c <"$WATCH_LOG")" -gt 1048576 ]; then : >"$WATCH_LOG"; fi

stopping=0
sleep_pid=""
on_exit() {
  [ -n "$sleep_pid" ] && kill "$sleep_pid" 2>/dev/null
  release_lock; [ "$stopping" -eq 1 ] || log "watcher stopped"
}
trap on_exit EXIT
trap 'log "watcher stopped (asked to stop)"; stopping=1; exit 0' TERM INT HUP

log "watcher started (pid $$)"

started="$(date +%s)"
steam_seen=0
steam_last=0
known=" "        # " pid pid " of games currently running
last_seen=""     # "pid:epoch pid:epoch" last time each known game was seen

while :; do
  now="$(date +%s)"
  out="$(scan)"

  # Steam: wait for it to start, then exit once it has been gone for a while.
  if printf '%s\n' "$out" | grep -qx 'STEAM'; then
    steam_seen=1; steam_last="$now"
  elif [ "$steam_seen" -eq 0 ]; then
    if [ $((now - started)) -ge "$STEAM_START_WAIT" ]; then
      log "Steam never started; exiting"; exit 0
    fi
  elif [ $((now - steam_last)) -ge "$STEAM_GONE_AFTER" ]; then
    log "Steam quit; exiting"; exit 0
  fi

  # Games that started.
  current=" "
  while read -r tag pid cmd; do
    [ "$tag" = "GAME" ] || continue
    current="$current$pid "
    case "$known" in
      *" $pid "*) ;;
      *) known="$known$pid "; log "game started: pid $pid: $cmd" ;;
    esac
    last_seen="$(printf '%s' "$last_seen" | tr ' ' '\n'  | grep -v "^$pid:" | tr '\n' ' ')$pid:$now"
  done <<EOF
$out
EOF

  # Games that quit (gone for GAME_GONE_AFTER seconds, so a launcher handing
  # off to the real game isn't logged as the game quitting).
  for pid in $known; do
    case "$current" in *" $pid "*) continue ;; esac
    seen="$(printf '%s' "$last_seen" | tr ' ' '\n'  | grep "^$pid:" | cut -d: -f2)"
    if [ -z "$seen" ] || [ $((now - seen)) -ge "$GAME_GONE_AFTER" ]; then
      known="$(printf '%s' "$known" | sed "s/ $pid / /")"
      last_seen="$(printf '%s' "$last_seen" | tr ' ' '\n'  | grep -v "^$pid:" | tr '\n' ' ')"
      log "game quit: pid $pid"
    fi
  done

  # Sleep in the background and wait for it, so --stop is handled right away
  # instead of after the whole interval.
  sleep "$INTERVAL" & sleep_pid=$!
  wait "$sleep_pid"; sleep_pid=""
done
