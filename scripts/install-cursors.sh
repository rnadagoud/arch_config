#!/usr/bin/env bash
set -euo pipefail

# Zero-AUR installer for official upstream Bibata Modern Classic Xcursor theme
# Verified against pinned SHA256 checksum from ful1e5/Bibata_Cursor v2.0.7 release.

VERSION="v2.0.7"
URL="https://github.com/ful1e5/Bibata_Cursor/releases/download/${VERSION}/Bibata-Modern-Classic.tar.xz"
EXPECTED_SHA256="7d3495864e5bbef02f5e77de760b2905903b63c71495a78ef6306d19a3b556d8"
DEST="$HOME/.local/share/icons"

mkdir -p "$DEST" "$HOME/.icons/default" "$DEST/default"

if [[ ! -d "$DEST/Bibata-Modern-Classic" ]]; then
    TMP="$(mktemp /tmp/bibata-XXXXXX.tar.xz)"
    trap 'rm -f "$TMP"' EXIT
    echo "[cursor] Downloading Bibata Modern Classic ${VERSION} from GitHub Releases..."
    curl -fsSL "$URL" -o "$TMP"
    echo "${EXPECTED_SHA256}  ${TMP}" | sha256sum -c -
    tar -xf "$TMP" -C "$DEST/"
fi

cat > "$HOME/.icons/default/index.theme" <<'EOF'
[Icon Theme]
Inherits=Bibata-Modern-Classic
EOF
cp -f "$HOME/.icons/default/index.theme" "$DEST/default/index.theme"

if command -v hyprctl >/dev/null 2>&1; then
    hyprctl setcursor Bibata-Modern-Classic 24 >/dev/null 2>&1 || true
fi

echo "[cursor] Bibata Modern Classic installed and set as default cursor."
