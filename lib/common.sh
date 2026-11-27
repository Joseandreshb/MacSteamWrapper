#!/usr/bin/env bash
# Shared helpers for MacSteamWrapper. Source this file; don't run it.
# shellcheck disable=SC2034  # variables here are used by the scripts that source it

# Root of the repo (or of the installed copy in $MSW_HOME/bin).
MSW_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# ---------- output ----------

if [ -t 1 ]; then
  C_BOLD=$'\033[1m'; C_RED=$'\033[31m'; C_YEL=$'\033[33m'; C_GRN=$'\033[32m'; C_OFF=$'\033[0m'
else
  C_BOLD=""; C_RED=""; C_YEL=""; C_GRN=""; C_OFF=""
fi

step() { printf '\n%s==> %s%s\n' "$C_BOLD" "$*" "$C_OFF"; }
info() { printf '    %s\n' "$*"; }
ok()   { printf '    %s✓ %s%s\n' "$C_GRN" "$*" "$C_OFF"; }
warn() { printf '    %s! %s%s\n' "$C_YEL" "$*" "$C_OFF" >&2; }
die()  { printf '\n%sError: %s%s\n' "$C_RED" "$*" "$C_OFF" >&2; exit 1; }

# ---------- config ----------

load_config() {
  set -a
  # shellcheck source=../config/default.env
  . "$MSW_ROOT/config/default.env"
  if [ -f "$MSW_ROOT/config/local.env" ]; then
    # shellcheck disable=SC1091
    . "$MSW_ROOT/config/local.env"
  fi
  set +a

  RUNTIME_DIR="$MSW_HOME/runtime"
  PREFIX_DIR="$MSW_HOME/prefix"
  DOWNLOAD_DIR="$MSW_HOME/downloads"
  LOG_DIR="$MSW_HOME/logs"
  INSTALL_BIN="$MSW_HOME/bin"
  APP_PATH="$HOME/Applications/MacSteamWrapper.app"
  UNINSTALL_APP_PATH="$HOME/Applications/Uninstall MacSteamWrapper.app"
  XDG_DIR="$MSW_HOME/xdg"
  STEAM_EXE="$PREFIX_DIR/drive_c/Program Files (x86)/Steam/steam.exe"
}

# Create the install folders. Only scripts that install or run things call
# this, so uninstall.sh and doctor.sh never create folders.
ensure_dirs() { mkdir -p "$MSW_HOME" "$DOWNLOAD_DIR" "$LOG_DIR" "$XDG_DIR"; }

# ---------- system checks ----------

macos_major() { sw_vers -productVersion | cut -d. -f1; }

check_system() {
  [ "$(uname -s)" = "Darwin" ] || die "This only runs on macOS."
  # hw.optional.arm64 is 1 on Apple Silicon even if this shell runs under Rosetta.
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ] \
    || die "This needs an Apple Silicon Mac (M1 or newer). Intel Macs aren't supported."

  local ver major ram_gb free_gb
  ver="$(sw_vers -productVersion)"
  major="$(macos_major)"
  ram_gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
  free_gb="$(df -g "$HOME" | awk 'NR==2 {print $4}')"
  info "macOS $ver, $(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo 'Apple Silicon'), ${ram_gb} GB RAM, ${free_gb} GB free"

  if [ "$major" -lt 14 ]; then
    die "macOS 14 (Sonoma) or newer is required. This Mac has $ver."
  fi
  if [ "$major" -lt 27 ]; then
    warn "Tested target is macOS 27. macOS $ver may work but isn't the focus."
  fi
  if [ "$major" -ge 28 ] && [ "$X86_TRANSLATOR" = "rosetta" ]; then
    warn "macOS $major removes general Rosetta support. Windows games may not run until FEX support is added."
  fi
  if [ "$ram_gb" -lt 8 ] && [ "${GITHUB_ACTIONS:-}" != "true" ]; then
    die "At least 8 GB of RAM is required."
  elif [ "$ram_gb" -lt 16 ]; then
    warn "${ram_gb} GB RAM works but is tight. 16 GB is recommended."
  fi
  if [ "${free_gb:-0}" -lt 20 ]; then
    warn "Only ${free_gb} GB free. Wine, Steam and one game need about 20 GB."
  fi
}

rosetta_installed() { arch -x86_64 /usr/bin/true >/dev/null 2>&1; }

check_translator() {
  case "$X86_TRANSLATOR" in
    rosetta)
      rosetta_installed || die "Rosetta 2 isn't installed. Run scripts/01-install-deps.sh first." ;;
    fex)
      die "X86_TRANSLATOR=fex isn't supported yet (planned for macOS 28)." ;;
    *)
      die "Unknown X86_TRANSLATOR '$X86_TRANSLATOR'. Use rosetta." ;;
  esac
}

# ---------- wine runtime ----------

# Path to the wine binary inside the downloaded runtime. GPTK builds have
# shipped it as bin/wine64 or bin/wine depending on version.
find_wine() {
  local w
  for name in wine64 wine; do
    w="$(find "$RUNTIME_DIR" -path "*/bin/$name" \( -type f -o -type l \) -print -quit 2>/dev/null || true)"
    if [ -n "$w" ]; then printf '%s\n' "$w"; return 0; fi
  done
  return 1
}

require_wine() {
  WINE="$(find_wine)" || die "Wine runtime not found in $RUNTIME_DIR. Run the installer first."
  WINE_BIN_DIR="$(dirname "$WINE")"
  WINESERVER="$WINE_BIN_DIR/wineserver"
  WINE_LIB_DIR="$(cd "$WINE_BIN_DIR/../lib" 2>/dev/null && pwd || true)"
}

d3dmetal_present() {
  [ -n "$(find "$RUNTIME_DIR" -maxdepth 8 -name 'D3DMetal.framework' -print -quit 2>/dev/null || true)" ]
}

check_backend() {
  case "$GRAPHICS_BACKEND" in
    d3dmetal)
      if ! d3dmetal_present; then
        warn "D3DMetal wasn't found in the Wine runtime. DirectX 11/12 games will run badly or not at all."
        warn "Download Apple's Game Porting Toolkit .dmg and run: scripts/import-gptk.sh <path-to-dmg>"
      fi ;;
    dxmt)
      die "GRAPHICS_BACKEND=dxmt isn't wired up yet. Use d3dmetal." ;;
    *)
      die "Unknown GRAPHICS_BACKEND '$GRAPHICS_BACKEND'. Use d3dmetal." ;;
  esac
}

# Export everything Wine needs for this setup.
wine_env() {
  export WINEPREFIX="$PREFIX_DIR"
  # shellcheck disable=SC2153  # WINE_DEBUG comes from config/default.env
  export WINEDEBUG="$WINE_DEBUG"
  export WINEARCH=win64
  case "$SYNC_MODE" in
    msync) export WINEMSYNC=1 WINEESYNC=1 ;;
    esync) export WINEESYNC=1; unset WINEMSYNC ;;
    none)  unset WINEMSYNC WINEESYNC ;;
  esac
  if [ "$SHOW_FPS" = "1" ]; then export MTL_HUD_ENABLED=1; else unset MTL_HUD_ENABLED; fi
  # Keep everything Wine writes inside the install folder, so uninstalling
  # leaves nothing behind. Without this, Wine adds menu entries, file
  # associations and caches under ~/.local, ~/.config and ~/.cache.
  export XDG_DATA_HOME="$XDG_DIR/data" XDG_CONFIG_HOME="$XDG_DIR/config" XDG_CACHE_HOME="$XDG_DIR/cache"
  export GST_REGISTRY="$XDG_DIR/cache/gstreamer-registry.bin"
  # No desktop shortcuts or menu entries: winemenubuilder would otherwise put
  # "Steam.desktop"-style files on the Mac desktop.
  case ";${WINEDLLOVERRIDES:-};" in
    *";winemenubuilder.exe=d;"*) ;;
    *) export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}" ;;
  esac
}

run_wine() { wine_env; "$WINE" "$@"; }

# Run a command with a time limit (macOS has no `timeout` by default).
with_timeout() {
  local secs="$1"; shift
  "$@" &
  local pid=$!
  ( sleep "$secs"; kill -TERM "$pid" 2>/dev/null ) &
  local watcher=$!
  local rc=0
  wait "$pid" || rc=$?
  kill "$watcher" 2>/dev/null || true
  wait "$watcher" 2>/dev/null || true
  return "$rc"
}

timestamp() { date +%Y%m%d-%H%M%S; }
