#!/usr/bin/env bash
set -euo pipefail

# Installs Quiet Glass Firefox userChrome.css / userContent.css / user.js
# into all detected Firefox profiles (supports both XDG ~/.config/mozilla/firefox and legacy ~/.mozilla/firefox).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FF_SRC="$SCRIPT_DIR/../themes/firefox"
PALETTE_CSS="$HOME/.cache/shell/firefox-colors.css"

installed=0

for base in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
    [[ -d "$base" ]] || continue
    for prof in "$base"/*.default*; do
        [[ -d "$prof" ]] || continue
        mkdir -p "$prof/chrome"
        cp -f "$FF_SRC/userChrome.css" "$prof/chrome/userChrome.css"
        cp -f "$FF_SRC/userContent.css" "$prof/chrome/userContent.css"
        if [[ -f "$PALETTE_CSS" ]]; then
            cp -f "$PALETTE_CSS" "$prof/chrome/quiet-glass-colors.css"
        elif [[ ! -f "$prof/chrome/quiet-glass-colors.css" ]]; then
            cat > "$prof/chrome/quiet-glass-colors.css" <<'EOF'
:root {
    --qg-bg: #12151e;
    --qg-bg-dim: #0c0f15;
    --qg-surface: #181c26;
    --qg-elevated: #202634;
    --qg-hover: #283042;
    --qg-border: #30394d;
    --qg-accent: #7ab8ff;
    --qg-on-accent: #0b0d13;
    --qg-tertiary: #c6a0f6;
    --qg-text: #e8eef7;
    --qg-text-muted: #a4b0c4;
    --qg-scheme: dark;
}
EOF
        fi

        # Append prefs to user.js idempotently without clobbering existing user.js rules
        touch "$prof/user.js"
        while IFS= read -r line; do
            [[ -z "$line" || "$line" == //* ]] && continue
            if ! grep -Fq "$line" "$prof/user.js"; then
                printf '%s\n' "$line" >> "$prof/user.js"
            fi
        done < "$FF_SRC/user.js"

        echo "[firefox] Wired Quiet Glass theme into: $prof"
        installed=$((installed + 1))
    done
done

if [[ "$installed" -eq 0 ]]; then
    echo "[firefox] No Firefox profile found yet. Launch Firefox once and re-run ./scripts/setup-firefox.sh"
else
    echo "[firefox] Done ($installed profile(s)). Restart Firefox to apply CSS."
fi
