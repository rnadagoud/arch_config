#!/usr/bin/env bash
set -euo pipefail

# Installs and activates the Quiet Glass Qt6 SDDM theme AND syncs it with your
# active wallpaper and matugen palette (~/.cache/shell/palette.json).
# Re-run anytime after changing wallpaper to update SDDM to match!

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
THEME_SRC="$REPO_ROOT/themes/sddm/quiet-glass"
THEME_DST="/usr/share/sddm/themes/quiet-glass"
PALETTE_JSON="$HOME/.cache/shell/palette.json"
QS_CONFIG="$HOME/.config/quickshell/config.json"

TMP_CONF=""
cleanup() {
    if [[ -n "$TMP_CONF" && -f "$TMP_CONF" ]]; then
        rm -f "$TMP_CONF"
    fi
}
trap cleanup EXIT

echo "[sddm] Installing Quiet Glass Qt6 SDDM theme to $THEME_DST (requires sudo)..."
sudo mkdir -p "$THEME_DST" /etc/sddm.conf.d
sudo cp -f "$THEME_SRC/Main.qml" "$THEME_DST/Main.qml"
sudo cp -f "$THEME_SRC/metadata.desktop" "$THEME_DST/metadata.desktop"
sudo cp -f "$THEME_SRC/theme.conf" "$THEME_DST/theme.conf"

# Resolve wallpaper (current Quickshell wallpaper -> first starter wallpaper)
WALLPAPER=""
if [[ -f "$QS_CONFIG" ]]; then
    WALLPAPER="$(python3 -c 'import json,os,sys; d=json.load(open(sys.argv[1])); p=d.get("wallpaper",{}).get("currentPath",""); print(os.path.expanduser(p))' "$QS_CONFIG" 2>/dev/null || true)"
fi
if [[ -z "$WALLPAPER" || ! -f "$WALLPAPER" ]]; then
    WALLPAPER="$(find "$HOME/Pictures/Wallpapers" "$REPO_ROOT/assets/wallpapers" -maxdepth 2 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) 2>/dev/null | head -n 1 || true)"
fi

BG_NAME="background.jpg"
if [[ -n "$WALLPAPER" && -f "$WALLPAPER" ]]; then
    base_name="$(basename "$WALLPAPER")"
    if [[ "$base_name" == *.* ]]; then
        ext="${base_name##*.}"
        ext="${ext,,}"
        if [[ ! "$ext" =~ ^[a-z0-9]{1,8}$ ]]; then
            ext="img"
        fi
    else
        ext="img"
    fi
    BG_NAME="background.${ext}"
    sudo rm -f "$THEME_DST"/background.*
    sudo cp -f "$WALLPAPER" "$THEME_DST/$BG_NAME"
    echo "[sddm] Synced wallpaper: $base_name"
fi

# Sync live palette colors into SDDM theme.conf if palette.json exists
TMP_CONF="$(mktemp)"
python3 - "$PALETTE_JSON" "$BG_NAME" "$TMP_CONF" <<'PY'
import json, sys
pal_path, bg_name, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
mode = "dark"
accent = "#7ab8ff"
surface = "#d0141821"
text_p = "#f3f6fc"
text_s = "#b8c2d4"
text_m = "#7c879c"
danger = "#f87171"

try:
    with open(pal_path) as f:
        data = json.load(f)
    mode = data.get("mode", "dark")
    pal = data.get(mode) or data
    accent = pal.get("primary", accent)
    surf_hex = pal.get("surface", "#141821" if mode == "dark" else "#f6f8fc").lstrip("#")
    alpha = "d4" if mode == "dark" else "e0"
    surface = f"#{alpha}{surf_hex}" if len(surf_hex) == 6 else surface
    text_p = pal.get("on_surface", text_p)
    text_s = pal.get("on_surface_variant", text_s)
    text_m = pal.get("outline", text_m)
    danger = pal.get("error", danger)
except Exception:
    pass

is_light = (mode == "light")
surf_elev = "#140b0d13" if is_light else "#18ffffff"
surf_border = "#280b0d13" if is_light else "#26ffffff"
vignette = "#eef2fa" if is_light else "#080a12"
dim_opacity = "0.45" if is_light else "0.38"

conf = f"""[General]
Background={bg_name}
AccentColor={accent}
SurfaceColor={surface}
SurfaceElevated={surf_elev}
SurfaceBorder={surf_border}
VignetteColor={vignette}
TextPrimary={text_p}
TextSecondary={text_s}
TextMuted={text_m}
DangerColor={danger}
FontSans=Inter
FontMono=JetBrainsMono Nerd Font
FontIcon=JetBrainsMono Nerd Font Propo
DimOpacity={dim_opacity}
BlurStrength=0.72
"""
with open(out_path, "w") as f:
    f.write(conf)
PY

sudo cp -f "$TMP_CONF" "$THEME_DST/theme.conf"
sudo chown -R root:root "$THEME_DST"
sudo chmod -R a+rX "$THEME_DST"

# Copy Bibata Modern Classic cursor system-wide with root ownership (never user-owned in /usr/share)
if [[ -d "$HOME/.local/share/icons/Bibata-Modern-Classic" ]]; then
    sudo mkdir -p /usr/share/icons
    sudo rm -rf /usr/share/icons/Bibata-Modern-Classic
    sudo cp -r "$HOME/.local/share/icons/Bibata-Modern-Classic" /usr/share/icons/Bibata-Modern-Classic
    sudo chown -R root:root /usr/share/icons/Bibata-Modern-Classic
    sudo chmod -R a+rX /usr/share/icons/Bibata-Modern-Classic
fi

# Activate Quiet Glass theme in /etc/sddm.conf.d/quiet-glass.conf
sudo tee /etc/sddm.conf.d/quiet-glass.conf >/dev/null <<'EOF'
[Theme]
Current=quiet-glass
CursorTheme=Bibata-Modern-Classic
CursorSize=24
EOF

echo "[sddm] Activated Quiet Glass theme in /etc/sddm.conf.d/quiet-glass.conf"
echo "[sddm] Preview anytime with: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/quiet-glass"
