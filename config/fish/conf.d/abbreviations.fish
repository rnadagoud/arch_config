# Quiet Glass — Curated Fish Abbreviations (Zero-AUR Arch + Hyprland + Quickshell)

if status is-interactive
    # Navigation & Basics
    abbr -a ..   "cd .."
    abbr -a ...  "cd ../.."
    abbr -a .... "cd ../../.."
    abbr -a c    "clear"
    abbr -a ff   "fastfetch"
    abbr -a v    "$EDITOR"

    # Git Workflow
    abbr -a g    "git"
    abbr -a gs   "git status -sb"
    abbr -a ga   "git add"
    abbr -a gaa  "git add -A"
    abbr -a gc   "git commit"
    abbr -a gcm  "git commit -m"
    abbr -a gp   "git push"
    abbr -a gpl  "git pull --rebase"
    abbr -a gd   "git diff"
    abbr -a gds  "git diff --staged"
    abbr -a gco  "git checkout"
    abbr -a gsw  "git switch"
    abbr -a gb   "git branch -vv"
    abbr -a glog "git log --oneline --graph --decorate -n 20"

    # Arch Pacman (Zero-AUR Official Repos)
    abbr -a pacup    "sudo pacman -Syu"
    abbr -a paci     "sudo pacman -S --needed"
    abbr -a pacr     "sudo pacman -Rns"
    abbr -a pacs     "pacman -Ss"
    abbr -a pacq     "pacman -Qs"
    abbr -a pacclean "sudo pacman -Rns (pacman -Qtdq)"

    # Quiet Glass Desktop & Quickshell Controls
    abbr -a qs-restart  "systemctl --user restart quickshell.service"
    abbr -a qs-logs     "journalctl --user -fu quickshell.service"
    abbr -a qs-settings "qs ipc call shell toggleSettings"
    abbr -a qs-wall     "qs ipc call shell toggleWallpaperPicker"
    abbr -a qs-random   "qs ipc call shell randomWallpaper"
    abbr -a qs-dark     "qs ipc call shell toggleDarkMode"
    abbr -a hypr-reload "hyprctl reload && hyprctl configerrors"

    # Dotfiles Repo Shortcuts
    abbr -a dots      "cd ~/quiet-glass-dots"
    abbr -a sddm-sync "~/quiet-glass-dots/scripts/install-sddm.sh"
end
