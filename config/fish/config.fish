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

# Colored man pages & default pager via bat (only enable paging when less is installed)
if type -q bat
    if type -q less
        set -gx PAGER "bat --paging=always --style=plain"
    end
    if type -q man
        set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
        set -gx MANROFFOPT "-c"
    end
end

# FZF defaults using fd for blazing-fast file/dir search
if type -q fd
    set -gx FZF_DEFAULT_COMMAND "fd --type f --strip-cwd-prefix --hidden --follow --exclude .git"
    set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
    set -gx FZF_ALT_C_COMMAND "fd --type d --strip-cwd-prefix --hidden --follow --exclude .git"
end

# Only run interactive integrations in interactive sessions
if status is-interactive
    # Editor abbreviation registered after EDITOR is guaranteed set
    abbr -a v "$EDITOR"

    # Load dynamic Quiet Glass colors + FZF palette (synced by apply-theme.py)
    set -g _qg_colors_stamp ""
    function _qg_sync_colors_if_changed --on-event fish_prompt
        set -l stamp_file "$HOME/.cache/shell/fish-colors.stamp"
        set -l colors_file "$HOME/.cache/shell/fish-colors.fish"
        if test -f "$stamp_file" -a -f "$colors_file"
            read -l cur_stamp < "$stamp_file"
            if test "$cur_stamp" != "$_qg_colors_stamp"
                set -g _qg_colors_stamp "$cur_stamp"
                source "$colors_file"
            end
        else if test -z "$_qg_colors_stamp" -a -f "$colors_file"
            set -g _qg_colors_stamp "loaded"
            source "$colors_file"
        end
    end
    _qg_sync_colors_if_changed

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

    # Modern ls replacements (safe fallbacks if uninstalled)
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

    # Keep standard `cat` and `grep` unaliased so scripts & standard flags never break
    if type -q bat
        alias catp "bat --paging=never --style=plain"
        alias catn "bat --paging=never"
    end
end
