# Quiet Glass — Comprehensive Fish 4.x Configuration

# Disable default greeting for instant <15ms shell startup
set -g fish_greeting ""

# User local binaries on PATH
fish_add_path -g "$HOME/.local/bin" "$HOME/.cargo/bin"

# Core environment
set -gx EDITOR (type -q nvim && echo nvim || echo vim)
set -gx VISUAL "$EDITOR"
set -gx QT_QPA_PLATFORMTHEME qt6ct
set -gx XCURSOR_THEME Bibata-Modern-Classic
set -gx XCURSOR_SIZE 24

# Colored man pages & default pager via bat (when installed)
if type -q bat
    set -gx PAGER "bat --paging=always --style=plain"
    set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
    set -gx MANROFFOPT "-c"
end

# FZF defaults using fd for blazing-fast file/dir search
if type -q fd
    set -gx FZF_DEFAULT_COMMAND "fd --type f --strip-cwd-prefix --hidden --follow --exclude .git"
    set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
    set -gx FZF_ALT_C_COMMAND "fd --type d --strip-cwd-prefix --hidden --follow --exclude .git"
end

# Only run interactive integrations in interactive sessions
if status is-interactive
    # Load dynamic Quiet Glass colors + FZF palette (synced by apply-theme.py)
    if test -f "$HOME/.cache/shell/fish-colors.fish"
        source "$HOME/.cache/shell/fish-colors.fish"
    end

    # Live hot-reload Fish syntax & FZF colors when wallpaper/theme changes (SIGUSR2)
    function _qg_reload_colors --on-signal USR2
        if test -f "$HOME/.cache/shell/fish-colors.fish"
            source "$HOME/.cache/shell/fish-colors.fish"
        end
    end

    # Starship prompt
    if type -q starship
        starship init fish | source
    end

    # Zoxide smart directory jumping (`cd` + `z` + `zi`)
    if type -q zoxide
        zoxide init fish --cmd cd | source
    end

    # FZF keybindings (Ctrl+R history, Ctrl+T files, Alt+C directories)
    if type -q fzf
        fzf --fish | source
    end

    # Modern ls / cat replacements (safe fallbacks if uninstalled)
    if type -q eza
        alias ls "eza --icons=auto --group-directories-first"
        alias ll "eza -lh --icons=auto --group-directories-first --git"
        alias la "eza -lha --icons=auto --group-directories-first --git"
        alias lt "eza --tree --level=2 --icons=auto --group-directories-first"
        alias lta "eza --tree --level=3 -a --icons=auto --group-directories-first"
    else
        alias ll "ls -lh --color=auto"
        alias la "ls -lha --color=auto"
    end

    if type -q bat
        alias cat "bat --paging=never --style=plain"
        alias catn "bat --paging=never"
    end

    if type -q rg
        alias grep "rg"
    end
end
