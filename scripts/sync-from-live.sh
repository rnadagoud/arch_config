#!/usr/bin/env bash
set -euo pipefail

# Snapshots your live ~/.config/quickshell, ~/.config/hypr, ~/.config/kitty,
# ~/.config/systemd/user/quickshell.service, and ~/Pictures/Wallpapers back into
# this git repository so everything stays 100% reproducible.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[sync] Syncing live configs into $REPO_ROOT ..."
mkdir -p "$REPO_ROOT/config/quickshell" \
         "$REPO_ROOT/config/hypr" \
         "$REPO_ROOT/config/kitty" \
         "$REPO_ROOT/config/systemd/user" \
         "$REPO_ROOT/assets/wallpapers"

# Copy quickshell (skip if already symlinked to repo)
if [[ ! -L "$HOME/.config/quickshell" ]]; then
    rm -rf "$REPO_ROOT/config/quickshell"
    cp -a "$HOME/.config/quickshell" "$REPO_ROOT/config/quickshell"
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

if [[ -d "$HOME/.config/fish" && ! -L "$HOME/.config/fish" ]]; then
    rm -rf "$REPO_ROOT/config/fish"
    cp -a "$HOME/.config/fish" "$REPO_ROOT/config/fish"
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
