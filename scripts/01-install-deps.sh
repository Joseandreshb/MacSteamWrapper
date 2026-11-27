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
step "Wine runtime (Game Porting Toolkit build)"

if [ "$FORCE" -eq 0 ] && find_wine >/dev/null; then
  ok "Already installed: $(cat "$RUNTIME_DIR/VERSION" 2>/dev/null || echo unknown version)"
  info "Use --force to download it again."
  exit 0
fi

url="$WINE_RUNTIME_URL"
if [ -z "$url" ]; then
  info "Looking up the newest release of $WINE_RUNTIME_REPO..."
  api="https://api.github.com/repos/$WINE_RUNTIME_REPO/releases/latest"
  json="$(curl -fsSL -H 'Accept: application/vnd.github+json' "$api")" \
    || die "Couldn't reach GitHub ($api). Check your internet connection."
  url="$(printf '%s\n' "$json" \
    | grep -o '"browser_download_url": *"[^"]*"' \
    | sed 's/.*"\(https[^"]*\)"/\1/' \
    | grep -E '\.tar\.(xz|gz)$' | head -n 1 || true)"
  [ -n "$url" ] || die "No .tar.xz download found in the latest $WINE_RUNTIME_REPO release. Set WINE_RUNTIME_URL in config/local.env."
fi

file="$DOWNLOAD_DIR/$(basename "$url")"
info "Downloading $(basename "$url") (several hundred MB)..."
curl -fL --retry 3 --progress-bar -o "$file.part" "$url" || die "Download failed: $url"
mv "$file.part" "$file"

if [ -n "$WINE_RUNTIME_SHA256" ]; then
  actual="$(shasum -a 256 "$file" | awk '{print $1}')"
  [ "$actual" = "$WINE_RUNTIME_SHA256" ] || die "Checksum mismatch for $file (got $actual)."
  ok "Checksum verified"
else
  info "SHA-256: $(shasum -a 256 "$file" | awk '{print $1}') (pin it with WINE_RUNTIME_SHA256)"
fi

info "Unpacking..."
rm -rf "$RUNTIME_DIR.new"
mkdir -p "$RUNTIME_DIR.new"
tar -xf "$file" -C "$RUNTIME_DIR.new" || die "Couldn't unpack $file."
# Downloads made with curl aren't quarantined, but clear the flag in case.
xattr -dr com.apple.quarantine "$RUNTIME_DIR.new" 2>/dev/null || true
rm -rf "$RUNTIME_DIR"
mv "$RUNTIME_DIR.new" "$RUNTIME_DIR"
basename "$url" > "$RUNTIME_DIR/VERSION"

wine="$(find_wine)" || die "Unpacked the runtime, but no wine binary was found inside it."
ok "Wine: $wine"
"$wine" --version 2>/dev/null || true

if d3dmetal_present; then
  ok "D3DMetal found"
else
  warn "This runtime doesn't include D3DMetal. After install, add it with scripts/import-gptk.sh (see README)."
fi

rm -f "$file"
ok "Wine runtime ready"
