#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Quiet Glass Desktop — Zero-AUR Reproducible Setup Script (Arch + Hyprland)
# Usage:
#   ./setup.sh                  # Full install (packages + flatpaks + configs + Firefox + SDDM)
#   ./setup.sh --no-packages    # Skip pacman package installation
#   ./setup.sh --no-flatpak     # Skip Flathub Flatpak installation
#   ./setup.sh --no-sddm        # Skip SDDM theme installation
#   ./setup.sh --no-firefox     # Skip Firefox CSS wiring
#   ./setup.sh --no-services    # Skip enabling NetworkManager/bluetooth/sddm system services
#   ./setup.sh --copy           # Copy configs instead of symlinking
# ==============================================================================

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_PKGS=1
INSTALL_FLATPAKS=1
INSTALL_SDDM=1
INSTALL_FIREFOX=1
ENABLE_SERVICES=1
LINK_MODE="symlink"
BACKUP_DIR="$HOME/.config-backup-$(date '+%Y%m%d-%H%M%S')"
BACKED_UP=0

for arg in "$@"; do
    case "$arg" in
        --no-packages) INSTALL_PKGS=0 ;;
        --no-flatpak)  INSTALL_FLATPAKS=0 ;;
        --no-sddm)     INSTALL_SDDM=0 ;;
        --no-firefox)  INSTALL_FIREFOX=0 ;;
        --no-services) ENABLE_SERVICES=0 ;;
        --copy)        LINK_MODE="copy" ;;
        -h|--help)
            sed -n '3,14p' "$0"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

backup_if_needed() {
    local dst="$1"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
        mkdir -p "$BACKUP_DIR"
        mv "$dst" "$BACKUP_DIR/"
        BACKED_UP=1
    elif [[ -L "$dst" ]]; then
        rm -f "$dst"
    fi
}

deploy_path() {
    local src="$1"
    local dst="$2"
    mkdir -p "$(dirname "$dst")"
    backup_if_needed "$dst"
    if [[ "$LINK_MODE" == "symlink" ]]; then
        ln -s "$src" "$dst"
    else
        cp -a "$src" "$dst"
    fi
}

echo "==> [1/8] Checking official Arch packages (Zero-AUR)..."
if [[ "$INSTALL_PKGS" -eq 1 ]]; then
    mapfile -t RAW_PKGS < <(grep -vE '^\s*(#|$)' "$REPO_ROOT/packages.txt")
    HAS_MULTILIB=0
    if grep -qE '^\s*\[multilib\]' /etc/pacman.conf; then
        HAS_MULTILIB=1
    fi
    PKGS=()
    for p in "${RAW_PKGS[@]}"; do
        if [[ "$p" == "steam" && "$HAS_MULTILIB" -eq 0 ]]; then
            echo "    [warn] Skipping 'steam' because [multilib] is commented out in /etc/pacman.conf."
            continue
        fi
        PKGS+=("$p")
    done
    # Full sync + upgrade to avoid Arch partial-upgrade breakage
    sudo pacman -Syu --needed "${PKGS[@]}"
else
    echo "    Skipping pacman (--no-packages)."
fi

echo "==> [2/8] Installing Flathub Flatpak apps (user scope) & theming overrides..."
if [[ "$INSTALL_FLATPAKS" -eq 1 ]] && command -v flatpak >/dev/null 2>&1 && [[ -f "$REPO_ROOT/flatpaks.txt" ]]; then
    # Use --user scope throughout so TTY installs work without a running Polkit agent
    flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    mapfile -t FLATPAKS < <(grep -vE '^\s*(#|$)' "$REPO_ROOT/flatpaks.txt")
    if [[ "${#FLATPAKS[@]}" -gt 0 ]]; then
        flatpak install --user -y --noninteractive flathub "${FLATPAKS[@]}"
    fi
    # Allow Flatpak apps read-only access to Quiet Glass GTK themes, icons & Bibata cursor
    flatpak override --user \
        --filesystem=xdg-config/gtk-3.0:ro \
        --filesystem=xdg-config/gtk-4.0:ro \
        --filesystem="$HOME/.local/share/icons:ro" \
        --env=XCURSOR_THEME=Bibata-Modern-Classic \
        --env=XCURSOR_SIZE=24 || true
else
    echo "    Skipping Flatpak apps (--no-flatpak or flatpak not installed)."
fi

echo "==> [3/8] Deploying Quickshell, Hyprland, Kitty, Fish, Starship, Fastfetch, Qt6ct & systemd configs ($LINK_MODE)..."
deploy_path "$REPO_ROOT/config/quickshell" "$HOME/.config/quickshell"

mkdir -p "$HOME/.config/hypr"
for f in hyprland.lua layers.lua keybinds.lua hyprlock.conf hypridle.conf; do
    if [[ -f "$REPO_ROOT/config/hypr/$f" ]]; then
        deploy_path "$REPO_ROOT/config/hypr/$f" "$HOME/.config/hypr/$f"
    fi
done

deploy_path "$REPO_ROOT/config/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
deploy_path "$REPO_ROOT/config/fish" "$HOME/.config/fish"
deploy_path "$REPO_ROOT/config/starship.toml" "$HOME/.config/starship.toml"
deploy_path "$REPO_ROOT/config/fastfetch" "$HOME/.config/fastfetch"
deploy_path "$REPO_ROOT/config/systemd/user/quickshell.service" "$HOME/.config/systemd/user/quickshell.service"

# Back up any existing qt6ct.conf before rendering portable template with current user's $HOME
mkdir -p "$HOME/.config/qt6ct/colors"
backup_if_needed "$HOME/.config/qt6ct/qt6ct.conf"
sed "s|@HOME@|$HOME|g" "$REPO_ROOT/config/qt6ct/qt6ct.conf.template" > "$HOME/.config/qt6ct/qt6ct.conf"

chmod +x "$HOME/.config/quickshell/scripts/apply-theme.py" \
         "$REPO_ROOT/scripts/setup-firefox.sh" \
         "$REPO_ROOT/scripts/install-cursors.sh" \
         "$REPO_ROOT/scripts/install-sddm.sh" \
         "$REPO_ROOT/scripts/sync-from-live.sh"

echo "==> [4/8] Installing Bibata Modern Classic cursor & starter wallpapers..."
"$REPO_ROOT/scripts/install-cursors.sh"
mkdir -p "$HOME/Pictures/Wallpapers"
if [[ -d "$REPO_ROOT/assets/wallpapers" ]]; then
    cp -n "$REPO_ROOT/assets/wallpapers/"* "$HOME/Pictures/Wallpapers/" 2>/dev/null || true
fi

echo "==> [5/8] Configuring user & system services..."
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user stop dunst.service 2>/dev/null || true
systemctl --user mask dunst.service 2>/dev/null || true
systemctl --user enable hyprpolkitagent.service 2>/dev/null || true
systemctl --user enable quickshell.service 2>/dev/null || true

if [[ "$ENABLE_SERVICES" -eq 1 ]]; then
    SYS_UNITS=()
    for unit in NetworkManager.service bluetooth.service; do
        if systemctl list-unit-files "$unit" >/dev/null 2>&1; then
            SYS_UNITS+=("$unit")
        fi
    done
    if [[ "$INSTALL_SDDM" -eq 1 ]] && systemctl list-unit-files sddm.service >/dev/null 2>&1; then
        SYS_UNITS+=("sddm.service")
    fi
    if [[ "${#SYS_UNITS[@]}" -gt 0 ]]; then
        echo "    Enabling system services: ${SYS_UNITS[*]}"
        sudo systemctl enable "${SYS_UNITS[@]}" || true
    fi
else
    echo "    Skipping system service enablement (--no-services)."
    echo "    Enable manually if needed: sudo systemctl enable NetworkManager.service bluetooth.service sddm.service"
fi

echo "==> [6/8] Wiring Firefox Quiet Glass CSS, default file manager (Nautilus) & Fish shell..."
if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default org.gnome.Nautilus.desktop inode/directory 2>/dev/null || true
fi
if command -v fish >/dev/null 2>&1 && [[ "${SHELL:-}" != "$(command -v fish)" ]]; then
    echo "    Tip: set Fish as your login shell with: chsh -s $(command -v fish)"
fi
if [[ "$INSTALL_FIREFOX" -eq 1 ]]; then
    "$REPO_ROOT/scripts/setup-firefox.sh"
fi

echo "==> [7/8] Generating initial matugen palette across Shell, Hyprland, Hyprlock, GTK, Qt, Firefox, Kitty, Fish & Starship..."
FIRST_WP="$(find "$HOME/Pictures/Wallpapers" -maxdepth 2 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) 2>/dev/null | sort | head -n 1 || true)"
if [[ -n "$FIRST_WP" ]] && command -v matugen >/dev/null 2>&1; then
    python3 "$HOME/.config/quickshell/scripts/apply-theme.py" "$FIRST_WP" --mode dark --scheme scheme-tonal-spot --source-index 0 --tint 0.08 || true
else
    echo "    Skipped initial matugen sync (no wallpaper or matugen missing)."
fi

echo "==> [8/8] SDDM Quiet Glass Qt6 Theme..."
if [[ "$INSTALL_SDDM" -eq 1 ]]; then
    "$REPO_ROOT/scripts/install-sddm.sh"
else
    echo "    Skipping SDDM (--no-sddm). Run ./scripts/install-sddm.sh anytime later."
fi

echo ""
echo "======================================================================"
echo "  Quiet Glass Desktop setup complete!"
if [[ "$BACKED_UP" -eq 1 ]]; then
    echo "  Previous configs backed up to: $BACKUP_DIR"
fi
echo "  Optional system services (if using Docker / KVM / Tailscale):"
echo "        sudo systemctl enable --now docker libvirtd tailscaled"
echo "        sudo usermod -aG docker,libvirt \"\$USER\""
echo "  Next: log out & select Hyprland in SDDM, or run:"
echo "        systemctl --user restart quickshell.service && hyprctl reload"
echo "======================================================================"
