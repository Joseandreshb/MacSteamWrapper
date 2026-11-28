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
  ENGINE_DIR="$RUNTIME_DIR/SharedSupport/wine"   # Wine itself
  FW_DIR="$RUNTIME_DIR/Frameworks"               # support libraries + renderers
  RENDERER_DIR="$FW_DIR/renderer"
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

# Path to the wine binary inside the downloaded runtime.
find_wine() {
  local name
  for name in wine wine64; do
    if [ -x "$ENGINE_DIR/bin/$name" ]; then printf '%s\n' "$ENGINE_DIR/bin/$name"; return 0; fi
  done
  return 1
}

# The runtime is current only if it was built from the configured engine.
# Older installs used Apple's GPTK Wine 7.7 (can't run today's Steam) or
# the Sikarugir Wine 11.0 engine (can't start child processes).
runtime_current() {
  find_wine >/dev/null && [ -d "$FW_DIR" ] \
    && [ "$(head -n 1 "$RUNTIME_DIR/VERSION" 2>/dev/null)" = "$(basename "$WINE_ENGINE_URL")" ]
}

require_wine() {
  if ! WINE="$(find_wine)"; then
    [ -e "$RUNTIME_DIR" ] && die "This install uses an old Wine runtime that can't run current Steam. Run install.sh again to update it."
    die "Wine runtime not found in $RUNTIME_DIR. Run the installer first."
  fi
  runtime_current || die "This install uses an old Wine runtime that can't run current Steam. Run install.sh again to update it."
  WINE_BIN_DIR="$(dirname "$WINE")"
  WINESERVER="$WINE_BIN_DIR/wineserver"
  WINE_LIB_DIR="$ENGINE_DIR/lib"
}

d3dmetal_present() {
  [ -f "$RENDERER_DIR/d3dmetal/external/libd3dshared.dylib" ] \
    && [ -d "$RENDERER_DIR/d3dmetal/external/D3DMetal.framework" ] \
    && [ -d "$RENDERER_DIR/d3dmetal/wine/x86_64-windows" ]
}

dxmt_present() { [ -d "$RENDERER_DIR/dxmt/wine/x86_64-windows" ]; }

check_backend() {
  case "$GRAPHICS_BACKEND" in
    d3dmetal)
      d3dmetal_present || die "D3DMetal is missing from the Wine runtime. Run: scripts/01-install-deps.sh --force"
      # Only Sikarugir 11.x engines keep D3DMetal out of Steam's browser.
      case "$(head -n 1 "$RUNTIME_DIR/VERSION" 2>/dev/null)" in
        *Sikarugir11.*) ;;
        *) warn "D3DMetal also loads into Steam's own browser on this Wine engine, so Steam's window may not draw."
           warn "Use GRAPHICS_BACKEND=dxmt for DirectX 10/11 games." ;;
      esac ;;
    dxmt)
      dxmt_present || die "DXMT is missing from the Wine runtime. Run: scripts/01-install-deps.sh --force" ;;
    wined3d) ;;
    *)
      die "Unknown GRAPHICS_BACKEND '$GRAPHICS_BACKEND'. Use d3dmetal, dxmt or wined3d." ;;
  esac
}

# Export everything Wine needs for this setup.
wine_env() {
  export WINEPREFIX="$PREFIX_DIR"
  # The engine's libraries (GnuTLS, GStreamer, MoltenVK, SDL...) live in the
  # Frameworks folder; dyld finds them through the fallback path.
  # Note: macOS drops DYLD_* variables when it starts a system program such
  # as /usr/bin/nohup or /usr/bin/env, so Wine must be started directly.
  export DYLD_FALLBACK_LIBRARY_PATH="$FW_DIR:$FW_DIR/GStreamer.framework/Versions/1.0/lib:/usr/lib:/usr/libexec:/usr/lib/system"
  export GST_PLUGIN_PATH="$FW_DIR/GStreamer.framework/Versions/1.0/lib/gstreamer-1.0"
  # Lets Rosetta report AVX support, which some newer games require.
  export ROSETTA_ADVERTISE_AVX=1
  # Graphics backend: put the chosen renderer's DLLs (d3d11, dxgi, d3d12...)
  # ahead of Wine's own. Sikarugir engines read different variables:
  #   10.0 engines: WINEDLLPATH_PREPEND (applies to every program)
  #   11.0 engines: WINEDLLPATH_D3DMETAL / WINEDLLPATH_DXMT (games only;
  #                 Steam's browser helper keeps Wine's renderer)
  # Set both so either engine picks it up.
  unset WINEDLLPATH_PREPEND WINEDLLPATH_D3DMETAL WINEDLLPATH_DXMT CX_APPLEGPTK_LIBD3DSHARED_PATH
  case "$GRAPHICS_BACKEND" in
    d3dmetal)
      export WINEDLLPATH_PREPEND="$RENDERER_DIR/d3dmetal/wine"
      export WINEDLLPATH_D3DMETAL="$RENDERER_DIR/d3dmetal/wine"
      export CX_APPLEGPTK_LIBD3DSHARED_PATH="$RENDERER_DIR/d3dmetal/external/libd3dshared.dylib" ;;
    dxmt)
      export WINEDLLPATH_PREPEND="$RENDERER_DIR/dxmt/wine"
      export WINEDLLPATH_DXMT="$RENDERER_DIR/dxmt/wine" ;;
  esac
  # shellcheck disable=SC2153  # WINE_DEBUG comes from config/default.env
  export WINEDEBUG="$WINE_DEBUG"
  export WINEARCH=win64
  export WINEBOOT_HIDE_DIALOG=1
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

# Run wineserver (e.g. -w to wait, -k to stop) with Wine's environment.
# wineserver needs DYLD_FALLBACK_LIBRARY_PATH to find libinotify; without it
# it crashes ("Library not loaded: @rpath/libinotify.0.dylib").
# Usage: run_wineserver [path-to-wineserver] -k|-w
run_wineserver() {
  local bin="${WINESERVER:-}"
  if [ "${1:-}" != "${1#/}" ]; then bin="$1"; shift; fi
  [ -n "$bin" ] && [ -x "$bin" ] || return 0
  ( wine_env; "$bin" "$@" )
}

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
