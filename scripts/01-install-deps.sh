#!/usr/bin/env bash
# 01-install-deps.sh: install Rosetta 2 and download the Wine runtime.
# No Homebrew needed: the runtime is downloaded straight from GitHub releases.
set -euo pipefail
# shellcheck source=../lib/common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"
load_config
ensure_dirs

FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

step "Checking this Mac"
check_system

# ---------- Rosetta 2 ----------
step "Rosetta 2"
if rosetta_installed; then
  ok "Already installed"
else
  info "Installing Rosetta 2 (you may be asked for your Mac password)..."
  if [ "$(id -u)" -eq 0 ]; then
    /usr/sbin/softwareupdate --install-rosetta --agree-to-license
  else
    sudo /usr/sbin/softwareupdate --install-rosetta --agree-to-license
  fi
  rosetta_installed || die "Rosetta 2 installation failed."
  ok "Installed"
fi

# ---------- Wine runtime ----------
step "Wine runtime (Sikarugir Wine 11 engine)"

if [ "$FORCE" -eq 0 ] && runtime_current; then
  ok "Already installed: $(head -n 1 "$RUNTIME_DIR/VERSION")"
  info "Use --force to download it again."
  exit 0
fi
if [ -e "$RUNTIME_DIR" ] && ! runtime_current; then
  info "Replacing the old Wine runtime ($(head -n 1 "$RUNTIME_DIR/VERSION" 2>/dev/null || echo unknown))."
  info "Your Steam login and games stay; Wine updates the bottle on its next start."
fi

# fetch <url> <sha256 or empty> -> prints the downloaded file path
fetch() {
  local url="$1" want="$2" file
  file="$DOWNLOAD_DIR/$(basename "$url")"
  if [ -f "$file" ] && [ -n "$want" ] && [ "$(shasum -a 256 "$file" | awk '{print $1}')" = "$want" ]; then
    info "Using already-downloaded $(basename "$url")" >&2
  else
    info "Downloading $(basename "$url")..." >&2
    curl -fL --retry 3 --progress-bar -o "$file.part" "$url" || die "Download failed: $url"
    mv "$file.part" "$file"
  fi
  local actual
  actual="$(shasum -a 256 "$file" | awk '{print $1}')"
  if [ -n "$want" ]; then
    [ "$actual" = "$want" ] || { rm -f "$file"; die "Checksum mismatch for $(basename "$url") (got $actual). Not installing it."; }
    ok "Checksum verified: $(basename "$url")" >&2
  else
    info "SHA-256 $(basename "$url"): $actual" >&2
  fi
  printf '%s\n' "$file"
}

engine_tar="$(fetch "$WINE_ENGINE_URL" "$WINE_ENGINE_SHA256")"
template_tar="$(fetch "$WINE_TEMPLATE_URL" "$WINE_TEMPLATE_SHA256")"

info "Unpacking (about 1 GB)..."
work="$MSW_HOME/runtime.new"
rm -rf "$work" "$MSW_HOME/unpack"
mkdir -p "$work/SharedSupport" "$MSW_HOME/unpack/engine" "$MSW_HOME/unpack/template"
tar -xf "$engine_tar" -C "$MSW_HOME/unpack/engine" 2>/dev/null || die "Couldn't unpack $(basename "$engine_tar")."
tar -xf "$template_tar" -C "$MSW_HOME/unpack/template" 2>/dev/null || die "Couldn't unpack $(basename "$template_tar")."

engine_root="$(find "$MSW_HOME/unpack/engine" -maxdepth 3 -type f -path '*/bin/wineserver' -print -quit)"
[ -n "$engine_root" ] || die "No Wine found inside $(basename "$engine_tar")."
engine_root="$(dirname "$(dirname "$engine_root")")"
fw="$(find "$MSW_HOME/unpack/template" -maxdepth 4 -type d -path '*/Contents/Frameworks' -print -quit)"
[ -n "$fw" ] || die "No Frameworks folder inside $(basename "$template_tar")."

mv "$engine_root" "$work/SharedSupport/wine"
mv "$fw" "$work/Frameworks"
rm -rf "$MSW_HOME/unpack"
# Downloads made with curl aren't quarantined, but clear the flag in case.
xattr -dr com.apple.quarantine "$work" 2>/dev/null || true
{
  basename "$WINE_ENGINE_URL"
  basename "$WINE_TEMPLATE_URL"
  cat "$work/SharedSupport/wine/version" 2>/dev/null
} > "$work/VERSION"

# Stop anything still running from the old runtime before swapping it out.
if [ -x "$RUNTIME_DIR/SharedSupport/wine/bin/wineserver" ]; then
  WINEPREFIX="$PREFIX_DIR" "$RUNTIME_DIR/SharedSupport/wine/bin/wineserver" -k 2>/dev/null || true
elif old_ws="$(find "$RUNTIME_DIR" -name wineserver -type f -print -quit 2>/dev/null)" && [ -n "$old_ws" ]; then
  WINEPREFIX="$PREFIX_DIR" "$old_ws" -k 2>/dev/null || true
fi
rm -rf "$RUNTIME_DIR"
mv "$work" "$RUNTIME_DIR"

runtime_current || die "The new Wine runtime didn't install correctly."
ok "Wine: $(sed -n 3p "$RUNTIME_DIR/VERSION")"
d3dmetal_present && ok "D3DMetal (DirectX 11/12) included"
dxmt_present && ok "DXMT (DirectX 10/11) included"

rm -f "$engine_tar" "$template_tar"
ok "Wine runtime ready"
