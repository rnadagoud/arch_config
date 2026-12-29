#!/usr/bin/env bash
set -euo pipefail

# Snapshots your live ~/.config/{quickshell,hypr,kitty,fish,starship.toml,fastfetch,systemd}
# and ~/Pictures/Wallpapers back into this git repository with portable sanitization
# so everything stays 100% reproducible.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[sync] Syncing live configs into $REPO_ROOT ..."
mkdir -p "$REPO_ROOT/config/quickshell" \
         "$REPO_ROOT/config/hypr" \
         "$REPO_ROOT/config/kitty" \
         "$REPO_ROOT/config/systemd/user" \
         "$REPO_ROOT/assets/wallpapers"

# Copy quickshell only when live directory exists and is not already symlinked to repo
if [[ -d "$HOME/.config/quickshell" && ! -L "$HOME/.config/quickshell" ]]; then
    rm -rf "$REPO_ROOT/config/quickshell"
    cp -a "$HOME/.config/quickshell" "$REPO_ROOT/config/quickshell"
fi

# Sanitize tracked config.json: remove user-specific home paths & personal weather city
REPO_QS_CFG="$REPO_ROOT/config/quickshell/config.json"
if [[ -f "$REPO_QS_CFG" ]]; then
    python3 - "$REPO_QS_CFG" "$HOME" <<'PY'
import json, sys
cfg_path, home = sys.argv[1], sys.argv[2].rstrip("/")
with open(cfg_path, "r", encoding="utf-8") as f:
    data = json.load(f)

wp = data.get("wallpaper")
if isinstance(wp, dict):
    cur = wp.get("currentPath", "")
    if isinstance(cur, str) and cur.startswith(home + "/"):
        wp["currentPath"] = "~" + cur[len(home):]
    elif isinstance(cur, str) and cur.startswith("/home/"):
        wp["currentPath"] = "~/Pictures/Wallpapers/COSMIC-Pattern-Dark.png"

dash = data.get("dashboard")
if isinstance(dash, dict):
    dash["weatherLocation"] = ""

with open(cfg_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=4, sort_keys=True)
    f.write("\n")
PY
fi

# Copy Hyprland static configs (exclude auto-generated colors.lua / hyprlock-colors.conf)
for f in hyprland.lua layers.lua keybinds.lua hyprlock.conf hypridle.conf; do
    if [[ -f "$HOME/.config/hypr/$f" && ! -L "$HOME/.config/hypr/$f" ]]; then
        cp -f "$HOME/.config/hypr/$f" "$REPO_ROOT/config/hypr/$f"
    fi
done

if [[ -f "$HOME/.config/kitty/kitty.conf" && ! -L "$HOME/.config/kitty/kitty.conf" ]]; then
    cp -f "$HOME/.config/kitty/kitty.conf" "$REPO_ROOT/config/kitty/kitty.conf"
fi

# Copy Fish configs while excluding transient fish_variables state
if [[ -d "$HOME/.config/fish" && ! -L "$HOME/.config/fish" ]]; then
    rm -rf "$REPO_ROOT/config/fish"
    cp -a "$HOME/.config/fish" "$REPO_ROOT/config/fish"
    rm -f "$REPO_ROOT/config/fish/fish_variables"
fi

if [[ -f "$HOME/.config/starship.toml" && ! -L "$HOME/.config/starship.toml" ]]; then
    cp -f "$HOME/.config/starship.toml" "$REPO_ROOT/config/starship.toml"
fi

if [[ -d "$HOME/.config/fastfetch" && ! -L "$HOME/.config/fastfetch" ]]; then
    rm -rf "$REPO_ROOT/config/fastfetch"
    cp -a "$HOME/.config/fastfetch" "$REPO_ROOT/config/fastfetch"
fi

if [[ -f "$HOME/.config/systemd/user/quickshell.service" && ! -L "$HOME/.config/systemd/user/quickshell.service" ]]; then
    cp -f "$HOME/.config/systemd/user/quickshell.service" "$REPO_ROOT/config/systemd/user/quickshell.service"
fi

# Copy starter wallpapers
if [[ -d "$HOME/Pictures/Wallpapers" ]]; then
    cp -u "$HOME/Pictures/Wallpapers/"* "$REPO_ROOT/assets/wallpapers/" 2>/dev/null || true
fi

echo "[sync] Done! Run 'git status' inside $REPO_ROOT to review changes."
