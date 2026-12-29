function qs-theme --description "Apply a wallpaper and sync Matugen Quiet Glass colors everywhere"
    if test (count $argv) -lt 1
        echo "Usage: qs-theme <path-to-wallpaper>"
        return 1
    end
    set -l full (realpath "$argv[1]" 2>/dev/null; or echo "$argv[1]")
    if type -q qs
        qs ipc call shell setWallpaper "$full"
    else
        python3 "$HOME/.config/quickshell/scripts/apply-theme.py" "$full"
    end
end
