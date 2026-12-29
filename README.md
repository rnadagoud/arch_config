# Quiet Glass — Zero-AUR Quickshell + Hyprland 0.57 Desktop

A frosted-minimal, 100% live-customizable, **Zero-AUR** Arch Linux + Hyprland 0.57 Lua desktop built on **Quickshell (Qt6)** with Caelestia / `end-4`-inspired expressive animations and unified **Matugen v4** dynamic theming across the entire OS.

## Highlights
- **100% Official Arch Repos (`core` / `extra`)** — zero AUR helpers, zero third-party shell scripts.
- **Built-in Live Settings App (`Super + I`)** — customize every glass opacity, corner radius, accent tint, expressive animation curve/speed, bar mode (*Islands / Floating / Docked*), overview dimensions, and typography in real time.
- **Complete Modular Desktop:**
  - Multi-monitor **Top Bar** with gliding morphing active workspace pills
  - Hover-drop **Clock Overview Hub** (Dashboard, Media Studio, Live CPU/GPU/RAM/Net Telemetry, Weather, Quick Hub + Scratchpad)
  - Right-side **Control Center** (large icon tiles, zero switches on main page, animated Wi-Fi / Bluetooth / PipeWire Output & Mic / Night Light / Capture pickers + Notifications Center)
  - Floating frosted **Notification Toasts** + **Volume/Mic OSDs**
  - `end-4`-style **App Launcher + 5×2 Live Workspace Overview** (`ScreencopyView` live previews, drag-and-drop between workspaces, live calculator, command runner)
  - **Clipboard History** (`cliphist`, `Super + V`)
  - Fullscreen blurred **Power & Session Menu** (`Ctrl + Alt + Delete`)
  - Native Quickshell **Wallpaper Engine + Wallpaper & Matugen Studio** (`Ctrl + Super + T`)
  - Matching **Hyprlock**, **Hypridle**, and **Qt6 SDDM** login theme (`themes/sddm/quiet-glass`)
- **System-Wide Dynamic Color Sync (`apply-theme.py`):** Syncs Quickshell, Hyprland 0.57 borders, Hyprlock, GTK3/4 & Nautilus (libadwaita), Qt6 (`qt6ct` + `kdeglobals`), custom dynamic SVG folder icons (`QuietGlass`), Firefox (`userChrome.css` + `userContent.css`), Kitty terminal (live `SIGUSR1` reload + cursor trail), **Fish syntax & FZF** (live `SIGUSR2` reload), **Starship prompt** (`[palettes.quiet_glass]`), **btop**, Bibata Modern Classic cursor, and SDDM (`scripts/install-sddm.sh`).
- **Modern CLI Stack:** Fish 4 + Starship + `eza` + `bat` + `fd` + `ripgrep` + `fzf` + `zoxide` + `fastfetch` + `yazi` (`y` cd-on-exit wrapper) + `git-delta` + curated Arch/Git/Quickshell abbreviations.

## Fresh Arch Install (1 Command)
```bash
git clone <your-repo-url> ~/quiet-glass-dots
cd ~/quiet-glass-dots
./setup.sh
```

### Useful Flags & Maintenance Scripts
- `./setup.sh --no-packages` — deploy configs/themes without running `pacman`
- `./setup.sh --no-flatpak` — skip installing Flathub apps from `flatpaks.txt`
- `./setup.sh --no-sddm` — skip SDDM theme installation
- `./scripts/install-sddm.sh` — install/update SDDM theme with your latest wallpaper & matugen palette
- `./scripts/setup-firefox.sh` — wire Quiet Glass CSS into any new Firefox profile
- `./scripts/sync-from-live.sh` — snapshot live config/wallpaper edits back into this repo before committing

## Key Shortcuts
| Shortcut | Action |
| :--- | :--- |
| `Super + Tab` / `Super + R` | App Launcher + Live 5×2 Workspace Overview |
| Hover / Click Clock | Multi-Tab Overview Hub |
| `Super + N` / Click Right Bar | Control Center Sidebar & Notifications |
| `Ctrl + Super + T` / `+ Alt` | Wallpaper & Matugen Studio / Random Wallpaper |
| `Super + V` | Clipboard History |
| `Ctrl + Alt + Delete` | Fullscreen Power & Session Menu |
| `Super + L` | Lock Screen (`hyprlock`) |
| `Super + I` | Live Shell Settings App |
| `Super + J` | Toggle Top Bar |
| `Ctrl + Super + R` | Restart Quickshell |
