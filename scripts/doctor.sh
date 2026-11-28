#!/usr/bin/env bash
# doctor.sh: print a diagnostics report. Paste the output into docs/LOG.md
# or send it to whoever is helping you.
set -uo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config

yn() { if "$@" >/dev/null 2>&1; then echo yes; else echo NO; fi; }

echo '```'
echo "MacSteamWrapper doctor  $(date)"
echo "macOS:       $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
echo "Chip:        $(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
echo "RAM:         $(( $(sysctl -n hw.memsize) / 1073741824 )) GB"
echo "Free disk:   $(df -g "$HOME" | awk 'NR==2 {print $4}') GB"
echo "Rosetta 2:   $(yn rosetta_installed)"
echo "Install dir: $MSW_HOME"
echo "Runtime:     $(head -n 2 "$RUNTIME_DIR/VERSION" 2>/dev/null | tr '\n' ' ' || echo 'not installed')"
echo "Up to date:  $(yn runtime_current)"
if w="$(find_wine)"; then
  echo "Wine:        $w"
  echo "Wine ver:    $(cat "$ENGINE_DIR/version" 2>/dev/null | head -n 1)"
else
  w="$(find "$RUNTIME_DIR" -path '*/bin/wine64' -type f -print -quit 2>/dev/null)"
  echo "Wine:        ${w:-NOT FOUND} (old layout)"
fi
echo "D3DMetal:    $(yn d3dmetal_present)"
echo "DXMT:        $(yn dxmt_present)"
echo "Bottle Wine: $(cat "$PREFIX_DIR/.msw-engine" 2>/dev/null || echo '?')"
echo "Bottle:      $(yn test -f "$PREFIX_DIR/system.reg")"
echo "Steam:       $(yn test -f "$STEAM_EXE")"
echo "App:         $(yn test -d "$APP_PATH")"
echo "Settings:    backend=$GRAPHICS_BACKEND translator=$X86_TRANSLATOR sync=$SYNC_MODE winver=$WINDOWS_VERSION"
echo "Steam args:  $STEAM_ARGS"
if [ -f "$LOG_DIR/latest.log" ]; then
  echo
  echo "--- last 40 lines of $(readlink "$LOG_DIR/latest.log" 2>/dev/null || echo latest.log) ---"
  grep -v -E '^[[:space:]]+VK_|^\[mvk-info\]' "$LOG_DIR/latest.log" | tail -n 40
fi
for f in "$LOG_DIR/prefix.log" "$(find "$LOG_DIR" -name 'steam-install-*.log' 2>/dev/null | sort | tail -n 1)"; do
  if [ -n "$f" ] && [ -s "$f" ]; then
    echo
    echo "--- last 60 lines of $(basename "$f") (Vulkan feature lists removed) ---"
    grep -v -E '^[[:space:]]+VK_|^\[mvk-info\]|^[[:space:]]+(model|type|vendorID|deviceID|pipelineCacheUUID|GPU memory|Metal Shading|supports the|GPU Family|Read-Write)' "$f" | tail -n 60
  fi
done
# shellcheck disable=SC2012  # ls -t sorts by time; names are Wine process names
crash="$(ls -t "$HOME/Library/Logs/DiagnosticReports/"wine*.ips "$HOME/Library/Logs/DiagnosticReports/"wine*.crash 2>/dev/null | head -n 1)"
if [ -n "$crash" ]; then
  echo
  echo "--- newest Wine crash report: $(basename "$crash") ---"
  # .ips files are one JSON header line plus a JSON body; show the key fields.
  grep -oE '"(procName|procPath|exception|type|signal|codes|subtype|termination|indicator|namespace|reasons|crashed)"[^,}]{0,160}' "$crash" | head -n 25
  grep -m 12 -oE '"symbol":"[^"]{1,80}"|"imageOffset":[0-9]+' "$crash" | head -n 12
fi
steam_log="$PREFIX_DIR/drive_c/Program Files (x86)/Steam/logs/transport_client.txt"
if [ -f "$steam_log" ]; then
  echo
  echo "--- last 15 lines of Steam transport_client.txt ---"
  tail -n 15 "$steam_log"
fi
echo '```'
