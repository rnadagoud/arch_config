function y --description "Open Yazi file manager and cd into last visited directory on exit"
    if not type -q yazi
        echo "yazi is not installed (sudo pacman -S yazi)"
        return 1
    end
    set -l tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set -l cwd (command cat -- "$tmp"); and test -n "$cwd"; and test "$cwd" != "$PWD"
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end
