#!/usr/bin/env bash
# report.sh: save a full problem report to the Desktop and show it in Finder.
# It includes the doctor.sh output, Steam's own logs, the latest launch log
# and the running Steam/Wine processes. Send the file to whoever is helping.
#
#   report.sh            save ~/Desktop/msw-report.txt and reveal it
#   report.sh --print    print the report in Terminal instead
set -uo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

out="$HOME/Desktop/msw-report.txt"
steam_logs="$PREFIX_DIR/drive_c/Program Files (x86)/Steam/logs"

build() {
  bash "$MSW_ROOT/scripts/doctor.sh"
  for f in bootstrap_log.txt webhelper.txt transport_client.txt connection_log.txt cef_log.txt; do
    echo
    echo "--- Steam $f (last 40 lines)"
    if [ -f "$steam_logs/$f" ]; then tail -n 40 "$steam_logs/$f"; else echo "(not created yet)"; fi
  done
  echo
  echo "--- latest launch log (last 80 lines, Vulkan feature lists removed)"
  if [ -f "$LOG_DIR/latest.log" ]; then
    grep -v -E '^[[:space:]]+VK_|^\[mvk-info\]' "$LOG_DIR/latest.log" | tail -n 80
  else
    echo "(Steam hasn't been started yet)"
  fi
  echo
  echo "--- game watcher log (last 30 lines)"
  if [ -f "$LOG_DIR/game-watch.log" ]; then tail -n 30 "$LOG_DIR/game-watch.log"; else echo "(no log yet)"; fi
  echo
  echo "--- game processes right now"
  bash "$MSW_ROOT/scripts/game-watch.sh" --list 2>&1 | cut -c1-180
  echo
  echo "--- running Steam and Wine processes"
  # shellcheck disable=SC2009  # want elapsed time and full command lines
  ps -axo etime,command | grep -iE 'steam|wine' | grep -v -E 'grep|report\.sh' | cut -c1-180
}

if [ "${1:-}" = "--print" ]; then
  build
else
  build > "$out" 2>&1
  ok "Saved $out"
  open -R "$out" 2>/dev/null || true
fi
