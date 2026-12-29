#!/usr/bin/env python3
"""
Zero-AUR Matugen 4.x System-Wide Theme Sync for Quiet Glass Quickshell
Generates & applies harmonized colors across:
  1. Quickshell (~/.cache/shell/palette.json)
  2. Hyprland 0.57 Lua (~/.config/hypr/colors.lua + live hyprctl eval)
  3. GTK 4 / libadwaita & GTK 3 (~/.config/gtk-{3,4}.0/gtk.css + gsettings)
  4. Qt6 / KDE / Dolphin (~/.config/qt6ct/colors/matugen.conf + QuietGlass.colors)
  5. Kitty Terminal (~/.config/kitty/colors.conf + live SIGUSR1 reload)
  6. Generic CSS/shell exports (~/.cache/shell/colors.css & colors.sh)
"""

import argparse
import colorsys
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path.home()
CACHE_DIR = HOME / ".cache" / "shell"
CONFIG_DIR = HOME / ".config"


def hex_no_hash(c: str) -> str:
    return c.lstrip("#").lower()


def hex_to_rgb(c: str) -> tuple[float, float, float]:
    h = hex_no_hash(c)
    if len(h) != 6:
        return (0.48, 0.72, 1.0)
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def rgb_to_hex(r: float, g: float, b: float) -> str:
    ri = max(0, min(255, round(r * 255)))
    gi = max(0, min(255, round(g * 255)))
    bi = max(0, min(255, round(b * 255)))
    return f"#{ri:02x}{gi:02x}{bi:02x}"


def mix_hex(c1: str, c2: str, weight: float) -> str:
    w = max(0.0, min(1.0, weight))
    r1, g1, b1 = hex_to_rgb(c1)
    r2, g2, b2 = hex_to_rgb(c2)
    return rgb_to_hex(
        r1 * (1.0 - w) + r2 * w,
        g1 * (1.0 - w) + g2 * w,
        b1 * (1.0 - w) + b2 * w,
    )


def relative_luminance(c: str) -> float:
    r, g, b = hex_to_rgb(c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast_text(bg: str) -> str:
    return "#0d1017" if relative_luminance(bg) > 0.50 else "#f3f6fc"


def harmonize_ansi(base_hex: str, accent_hex: str, blend: float, dark: bool) -> str:
    """Subtly harmonize a semantic ANSI color toward the wallpaper accent while
    preserving hue identity and readable luminance."""
    mixed = mix_hex(base_hex, accent_hex, blend)
    r, g, b = hex_to_rgb(mixed)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    if dark:
        l = max(0.62, min(0.78, l))
        s = max(0.48, min(0.85, s))
    else:
        l = max(0.32, min(0.46, l))
        s = max(0.50, min(0.85, s))
    nr, ng, nb = colorsys.hls_to_rgb(h, l, s)
    return rgb_to_hex(nr, ng, nb)


def hex_to_rgba_hypr(c: str, alpha_hex: str = "ee") -> str:
    h = hex_no_hash(c)
    if len(h) != 6:
        return f"rgba(7ab8ff{alpha_hex})"
    return f"rgba({h}{alpha_hex})"


def extract_color(entry, mode: str, fallback: str = "#7ab8ff") -> str:
    if isinstance(entry, str):
        return entry
    if isinstance(entry, dict):
        sub = entry.get(mode) or entry.get("default")
        if isinstance(sub, dict) and "color" in sub:
            return sub["color"]
        if isinstance(sub, str):
            return sub
        if "color" in entry:
            return entry["color"]
    return fallback


def list_source_colors(image: str) -> list[str]:
    res = subprocess.run(
        ["matugen", "image", image, "--show-source-colors"],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        return []
    return re.findall(r"#[0-9a-fA-F]{6}", res.stdout)


def run_matugen(image: str, mode: str, scheme: str, source_index: int) -> tuple[dict, int, list[str]]:
    sources = list_source_colors(image)
    if sources:
        effective_idx = source_index % len(sources)
    else:
        effective_idx = 0

    def invoke(idx: int) -> subprocess.CompletedProcess:
        return subprocess.run(
            [
                "matugen",
                "image",
                image,
                "-j", "hex",
                "-m", mode,
                "-t", scheme,
                "--source-color-index", str(idx),
                "--dry-run",
            ],
            capture_output=True,
            text=True,
        )

    res = invoke(effective_idx)
    # Fallback cleanly to index 0 if requested index is ever rejected by matugen
    if res.returncode != 0 and effective_idx != 0:
        effective_idx = 0
        res = invoke(0)

    if res.returncode != 0:
        # Extract concise error line (never dump Rust backtrace hints into the UI)
        raw_err = (res.stderr or res.stdout or "matugen failed").strip()
        clean = next(
            (ln.strip() for ln in raw_err.splitlines() if ln.strip() and "Backtrace" not in ln and "RUST_BACKTRACE" not in ln and ln.strip() != "Error:"),
            "Matugen could not extract colors from this image",
        )
        raise RuntimeError(clean)

    return json.loads(res.stdout), effective_idx, sources


def build_flat_palette(raw: dict, mode: str, tint_strength: float) -> dict:
    colors = raw.get("colors", {})
    is_dark = (mode == "dark")

    def c(key: str, fb: str) -> str:
        return extract_color(colors.get(key), mode, fb)

    primary = c("primary", "#7ab8ff" if is_dark else "#2563eb")
    secondary = c("secondary", "#b4c8e8" if is_dark else "#475569")
    tertiary = c("tertiary", "#c6a0f6" if is_dark else "#7c3aed")
    error = c("error", "#f87171" if is_dark else "#dc2626")

    # Quiet Glass clean neutral surfaces tinted by user's Config.appearance.tintStrength
    neutral_bg = "#0e1117" if is_dark else "#f6f8fc"
    neutral_dim = "#090c11" if is_dark else "#ebeef5"
    neutral_card = "#151923" if is_dark else "#eef2f8"
    neutral_high = "#1c2230" if is_dark else "#e3e8f2"
    neutral_highest = "#242b3c" if is_dark else "#d6ddeb"
    tint = max(0.0, min(0.35, tint_strength)) if is_dark else max(0.0, min(0.20, tint_strength * 0.6))

    surface = mix_hex(neutral_bg, primary, tint)
    surface_dim = mix_hex(neutral_dim, primary, tint * 0.8)
    surface_container = mix_hex(neutral_card, primary, tint * 1.1)
    surface_container_high = mix_hex(neutral_high, primary, tint * 1.2)
    surface_container_highest = mix_hex(neutral_highest, primary, tint * 1.3)

    on_surface = "#e8eef7" if is_dark else "#131722"
    on_surface_variant = "#a4b0c4" if is_dark else "#4b5568"
    outline = "#5e6a80" if is_dark else "#8793a8"
    outline_variant = mix_hex("#2a3142" if is_dark else "#cbd3e2", primary, 0.12)

    return {
        "primary": primary,
        "on_primary": contrast_text(primary),
        "primary_container": c("primary_container", mix_hex(surface_container_high, primary, 0.28)),
        "on_primary_container": c("on_primary_container", on_surface),
        "secondary": secondary,
        "on_secondary": contrast_text(secondary),
        "secondary_container": c("secondary_container", surface_container_high),
        "tertiary": tertiary,
        "on_tertiary": contrast_text(tertiary),
        "background": surface,
        "surface": surface,
        "surface_dim": surface_dim,
        "surface_container": surface_container,
        "surface_container_high": surface_container_high,
        "surface_container_highest": surface_container_highest,
        "on_surface": on_surface,
        "on_surface_variant": on_surface_variant,
        "outline": outline,
        "outline_variant": outline_variant,
        "error": error,
        "on_error": contrast_text(error),
    }


def write_atomic(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(content, encoding="utf-8")
    tmp.replace(path)


def sync_quickshell_palette(
    image: str,
    mode: str,
    scheme: str,
    source_index: int,
    sources: list[str],
    dark: dict,
    light: dict,
) -> None:
    active = dark if mode == "dark" else light
    payload = {
        "image": image,
        "mode": mode,
        "scheme": scheme,
        "sourceIndex": source_index,
        "sourceColors": sources,
        "accent": active["primary"],
        "secondary": active["secondary"],
        "tertiary": active["tertiary"],
        "surface": active["surface"],
        "error": active["error"],
        "dark": dark,
        "light": light,
    }
    write_atomic(CACHE_DIR / "palette.json", json.dumps(payload, indent=2) + "\n")

    css_lines = [f"@define-color {k} {v};" for k, v in active.items() if isinstance(v, str)]
    write_atomic(CACHE_DIR / "colors.css", "\n".join(css_lines) + "\n")

    sh_lines = [f'export SHELL_{k.upper()}="{v}"' for k, v in active.items() if isinstance(v, str)]
    write_atomic(CACHE_DIR / "colors.sh", "\n".join(sh_lines) + "\n")


def sync_hyprland(pal: dict) -> None:
    c1 = hex_to_rgba_hypr(pal["primary"], "ee")
    c2 = hex_to_rgba_hypr(pal["tertiary"], "ee")
    inact = hex_to_rgba_hypr(pal["outline_variant"], "88")
    shadow = "0xaa" + hex_no_hash(pal["surface_dim"])

    lua = f"""-- Auto-generated by Quiet Glass matugen theme sync
hl.config({{
    general = {{
        col = {{
            active_border   = {{ colors = {{ "{c1}", "{c2}" }}, angle = 45 }},
            inactive_border = "{inact}",
        }},
    }},
    decoration = {{
        shadow = {{
            color = {shadow},
        }},
    }},
}})
"""
    write_atomic(CONFIG_DIR / "hypr" / "colors.lua", lua)

    if shutil.which("hyprctl"):
        eval_snippet = (
            f'hl.config({{ general = {{ col = {{ '
            f'active_border = {{ colors = {{ "{c1}", "{c2}" }}, angle = 45 }}, '
            f'inactive_border = "{inact}" }} }}, '
            f'decoration = {{ shadow = {{ color = {shadow} }} }} }})'
        )
        subprocess.run(["hyprctl", "eval", eval_snippet], capture_output=True)


def sync_gtk(pal: dict, mode: str) -> None:
    gtk_css = f"""/* Auto-generated by Quiet Glass matugen theme sync */
@define-color accent_color {pal['primary']};
@define-color accent_bg_color {pal['primary']};
@define-color accent_fg_color {pal['on_primary']};

@define-color destructive_color {pal['error']};
@define-color destructive_bg_color {pal['error']};
@define-color destructive_fg_color {pal['on_error']};

@define-color window_bg_color {pal['surface']};
@define-color window_fg_color {pal['on_surface']};

@define-color view_bg_color {pal['surface_dim']};
@define-color view_fg_color {pal['on_surface']};

@define-color headerbar_bg_color {pal['surface_container']};
@define-color headerbar_fg_color {pal['on_surface']};
@define-color headerbar_backdrop_color {pal['surface']};

@define-color card_bg_color {pal['surface_container']};
@define-color card_fg_color {pal['on_surface']};

@define-color popover_bg_color {pal['surface_container_high']};
@define-color popover_fg_color {pal['on_surface']};

@define-color sidebar_bg_color {pal['surface_container']};
@define-color sidebar_fg_color {pal['on_surface']};
@define-color sidebar_backdrop_color {pal['surface']};
@define-color sidebar_border_color {pal['outline_variant']};

/* Subtle Quiet Glass polish for GTK4 / libadwaita apps (Nautilus, etc.) */
window.background {{
    background-color: @window_bg_color;
    color: @window_fg_color;
}}

.navigation-sidebar row:selected {{
    background-color: alpha(@accent_bg_color, 0.22);
    color: @accent_color;
    border-radius: 10px;
}}
"""
    for ver in ("gtk-3.0", "gtk-4.0"):
        write_atomic(CONFIG_DIR / ver / "gtk.css", gtk_css)

    prefer_dark = "1" if mode == "dark" else "0"
    gtk_theme = "adw-gtk3-dark" if mode == "dark" else "adw-gtk3"
    settings_ini = f"""[Settings]
gtk-theme-name={gtk_theme}
gtk-icon-theme-name=QuietGlass
gtk-cursor-theme-name=Bibata-Modern-Classic
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme={prefer_dark}
gtk-font-name=Inter 10
"""
    for ver in ("gtk-3.0", "gtk-4.0"):
        ini_path = CONFIG_DIR / ver / "settings.ini"
        if not ini_path.exists():
            write_atomic(ini_path, settings_ini)
        else:
            lines = ini_path.read_text(encoding="utf-8").splitlines()
            updates = {
                "gtk-application-prefer-dark-theme": prefer_dark,
                "gtk-theme-name": gtk_theme,
                "gtk-icon-theme-name": "QuietGlass",
                "gtk-cursor-theme-name": "Bibata-Modern-Classic",
                "gtk-cursor-theme-size": "24",
            }
            seen = set()
            for idx, ln in enumerate(lines):
                stripped = ln.strip()
                for key, val in updates.items():
                    if stripped.startswith(key + "="):
                        lines[idx] = f"{key}={val}"
                        seen.add(key)
                        break
            for key, val in updates.items():
                if key not in seen:
                    lines.append(f"{key}={val}")
            write_atomic(ini_path, "\n".join(lines) + "\n")

    if shutil.which("gsettings"):
        scheme_val = "prefer-dark" if mode == "dark" else "prefer-light"
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", scheme_val], capture_output=True)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", gtk_theme], capture_output=True)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", "QuietGlass"], capture_output=True)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "cursor-theme", "Bibata-Modern-Classic"], capture_output=True)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "cursor-size", "24"], capture_output=True)


def sync_qt_kde(pal: dict) -> None:
    def rgb_tuple(hex_c: str) -> str:
        h = hex_no_hash(hex_c)
        return f"{int(h[0:2], 16)},{int(h[2:4], 16)},{int(h[4:6], 16)}"

    def argb(hex_c: str, alpha: str = "ff") -> str:
        return f"#{alpha}{hex_no_hash(hex_c)}"

    # qt6ct strictly expects 8-digit #AARRGGBB entries (21 QPalette::ColorRole slots)
    qt6ct_scheme = f"""[ColorScheme]
active_colors={argb(pal['on_surface'])}, {argb(pal['surface_container'])}, {argb(pal['surface_container_highest'])}, {argb(pal['surface_container_high'])}, {argb(pal['surface_dim'])}, {argb(pal['outline_variant'])}, {argb(pal['on_surface'])}, {argb(pal['on_primary'])}, {argb(pal['on_surface'])}, {argb(pal['surface_dim'])}, {argb(pal['surface'])}, {argb(pal['surface_dim'])}, {argb(pal['primary'])}, {argb(pal['on_primary'])}, {argb(pal['primary'])}, {argb(pal['tertiary'])}, {argb(pal['surface_container'])}, {argb(pal['surface'])}, {argb(pal['surface_container_high'])}, {argb(pal['on_surface'])}, {argb(pal['on_surface_variant'], '99')}
disabled_colors={argb(pal['outline'])}, {argb(pal['surface_container'])}, {argb(pal['surface_container_highest'])}, {argb(pal['surface_container_high'])}, {argb(pal['surface_dim'])}, {argb(pal['outline_variant'])}, {argb(pal['outline'])}, {argb(pal['on_primary'])}, {argb(pal['outline'])}, {argb(pal['surface_dim'])}, {argb(pal['surface'])}, {argb(pal['surface_dim'])}, {argb(pal['outline_variant'])}, {argb(pal['outline'])}, {argb(pal['primary'])}, {argb(pal['tertiary'])}, {argb(pal['surface_container'])}, {argb(pal['surface'])}, {argb(pal['surface_container_high'])}, {argb(pal['on_surface'])}, {argb(pal['outline'], '80')}
inactive_colors={argb(pal['on_surface'])}, {argb(pal['surface_container'])}, {argb(pal['surface_container_highest'])}, {argb(pal['surface_container_high'])}, {argb(pal['surface_dim'])}, {argb(pal['outline_variant'])}, {argb(pal['on_surface'])}, {argb(pal['on_primary'])}, {argb(pal['on_surface'])}, {argb(pal['surface_dim'])}, {argb(pal['surface'])}, {argb(pal['surface_dim'])}, {argb(pal['primary_container'])}, {argb(pal['on_primary_container'])}, {argb(pal['primary'])}, {argb(pal['tertiary'])}, {argb(pal['surface_container'])}, {argb(pal['surface'])}, {argb(pal['surface_container_high'])}, {argb(pal['on_surface'])}, {argb(pal['on_surface_variant'], '99')}
"""
    write_atomic(CONFIG_DIR / "qt6ct" / "colors" / "matugen.conf", qt6ct_scheme)

    # Dynamic Quiet Glass Qt6 stylesheet for Dolphin & Qt6 apps
    qss = f"""/* Auto-generated by Quiet Glass matugen theme sync */
QWidget {{
    background-color: {pal['surface']};
    color: {pal['on_surface']};
    font-family: "Inter";
    font-size: 10pt;
    font-weight: 400;
    selection-background-color: {pal['primary']};
    selection-color: {pal['on_primary']};
}}

QMainWindow, QDialog {{
    background-color: {pal['surface']};
}}

QToolBar {{
    background-color: {pal['surface_container']};
    border: none;
    border-bottom: 1px solid {pal['outline_variant']};
    spacing: 4px;
    padding: 4px 6px;
}}

QToolButton {{
    background-color: transparent;
    color: {pal['on_surface']};
    border: 1px solid transparent;
    border-radius: 8px;
    padding: 5px 8px;
}}

QToolButton:hover {{
    background-color: {pal['surface_container_high']};
    border-color: {pal['outline_variant']};
}}

QToolButton:pressed, QToolButton:checked {{
    background-color: {pal['primary_container']};
    color: {pal['on_primary_container']};
    border-color: {pal['primary']};
}}

QPushButton {{
    background-color: {pal['surface_container_high']};
    color: {pal['on_surface']};
    border: 1px solid {pal['outline_variant']};
    border-radius: 8px;
    padding: 6px 12px;
}}

QPushButton:hover {{
    background-color: {pal['surface_container_highest']};
    border-color: {pal['primary']};
}}

QLineEdit, QComboBox, QSpinBox {{
    background-color: {pal['surface_container_high']};
    color: {pal['on_surface']};
    border: 1px solid {pal['outline_variant']};
    border-radius: 8px;
    padding: 5px 10px;
}}

QLineEdit:focus, QComboBox:focus {{
    border: 1px solid {pal['primary']};
    background-color: {pal['surface_dim']};
}}

QAbstractItemView, QTreeView, QListView, QTableView,
QGraphicsView, QScrollArea, KItemListContainer, DolphinViewContainer, DolphinView {{
    background-color: {pal['surface_dim']};
    alternate-background-color: {pal['surface']};
    color: {pal['on_surface']};
    border: none;
    outline: none;
}}

QGraphicsView::viewport, QAbstractScrollArea::viewport {{
    background-color: {pal['surface_dim']};
    color: {pal['on_surface']};
}}

QWidget#dolphinViewContainer, QWidget#viewContainer {{
    background-color: {pal['surface_dim']};
}}

QTabWidget::pane {{
    background-color: {pal['surface_dim']};
    border: none;
}}

QTabBar::tab {{
    background-color: {pal['surface_container']};
    color: {pal['on_surface_variant']};
    border: 1px solid {pal['outline_variant']};
    border-radius: 8px;
    padding: 5px 12px;
    margin: 2px;
}}

QTabBar::tab:selected {{
    background-color: {pal['surface_container_high']};
    color: {pal['on_surface']};
    border-color: {pal['primary']};
}}

QDockWidget {{
    background-color: {pal['surface_container']};
    color: {pal['on_surface_variant']};
    titlebar-close-icon: none;
}}

QDockWidget::title {{
    background-color: {pal['surface_container']};
    padding: 6px 10px;
    font-weight: 500;
}}

QSplitter::handle {{
    background-color: {pal['outline_variant']};
    width: 1px;
    height: 1px;
}}

QMenu {{
    background-color: {pal['surface_container']};
    color: {pal['on_surface']};
    border: 1px solid {pal['outline_variant']};
    border-radius: 10px;
    padding: 6px;
}}

QMenu::item {{
    padding: 6px 14px;
    border-radius: 6px;
}}

QMenu::item:selected {{
    background-color: {pal['primary']};
    color: {pal['on_primary']};
}}

QStatusBar {{
    background-color: {pal['surface_container']};
    color: {pal['on_surface_variant']};
    border-top: 1px solid {pal['outline_variant']};
}}

QScrollBar:vertical {{
    background: transparent;
    width: 8px;
    margin: 2px;
}}

QScrollBar::handle:vertical {{
    background: {pal['outline_variant']};
    border-radius: 4px;
    min-height: 28px;
}}

QScrollBar::handle:vertical:hover {{
    background: {pal['primary']};
}}

QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical,
QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical {{
    background: none;
    height: 0px;
}}

QScrollBar:horizontal {{
    background: transparent;
    height: 8px;
    margin: 2px;
}}

QScrollBar::handle:horizontal {{
    background: {pal['outline_variant']};
    border-radius: 4px;
    min-width: 28px;
}}

QScrollBar::handle:horizontal:hover {{
    background: {pal['primary']};
}}

QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal,
QScrollBar::add-page:horizontal, QScrollBar::sub-page:horizontal {{
    background: none;
    width: 0px;
}}

QToolTip {{
    background-color: {pal['surface_container_highest']};
    color: {pal['on_surface']};
    border: 1px solid {pal['outline_variant']};
    border-radius: 6px;
    padding: 4px 8px;
}}
"""
    write_atomic(CONFIG_DIR / "qt6ct" / "qss" / "quiet-glass.qss", qss)

    kde_colors = f"""[General]
ColorScheme=QuietGlass
Name=Quiet Glass Dynamic
font=Inter,10,-1,5,50,0,0,0,0,0
fixed=JetBrainsMono Nerd Font,10,-1,5,50,0,0,0,0,0
menuFont=Inter,10,-1,5,50,0,0,0,0,0
smallestReadableFont=Inter,8,-1,5,50,0,0,0,0,0
toolBarFont=Inter,10,-1,5,50,0,0,0,0,0

[Icons]
Theme=QuietGlass

[Colors:Window]
BackgroundNormal={rgb_tuple(pal['surface'])}
BackgroundAlternate={rgb_tuple(pal['surface_container'])}
ForegroundNormal={rgb_tuple(pal['on_surface'])}
ForegroundInactive={rgb_tuple(pal['on_surface_variant'])}
ForegroundActive={rgb_tuple(pal['primary'])}
ForegroundLink={rgb_tuple(pal['primary'])}
DecorationFocus={rgb_tuple(pal['primary'])}
DecorationHover={rgb_tuple(pal['primary'])}

[Colors:View]
BackgroundNormal={rgb_tuple(pal['surface_dim'])}
BackgroundAlternate={rgb_tuple(pal['surface_container'])}
ForegroundNormal={rgb_tuple(pal['on_surface'])}
ForegroundInactive={rgb_tuple(pal['on_surface_variant'])}
ForegroundActive={rgb_tuple(pal['primary'])}
ForegroundLink={rgb_tuple(pal['primary'])}
DecorationFocus={rgb_tuple(pal['primary'])}
DecorationHover={rgb_tuple(pal['primary'])}

[Colors:Button]
BackgroundNormal={rgb_tuple(pal['surface_container_high'])}
BackgroundAlternate={rgb_tuple(pal['surface_container'])}
ForegroundNormal={rgb_tuple(pal['on_surface'])}
ForegroundInactive={rgb_tuple(pal['on_surface_variant'])}
DecorationFocus={rgb_tuple(pal['primary'])}
DecorationHover={rgb_tuple(pal['primary'])}

[Colors:Selection]
BackgroundNormal={rgb_tuple(pal['primary'])}
BackgroundAlternate={rgb_tuple(pal['primary_container'])}
ForegroundNormal={rgb_tuple(pal['on_primary'])}
ForegroundInactive={rgb_tuple(pal['on_primary_container'])}
DecorationFocus={rgb_tuple(pal['primary'])}
DecorationHover={rgb_tuple(pal['primary'])}

[Colors:Tooltip]
BackgroundNormal={rgb_tuple(pal['surface_container_highest'])}
ForegroundNormal={rgb_tuple(pal['on_surface'])}

[Colors:Header]
BackgroundNormal={rgb_tuple(pal['surface_container'])}
BackgroundAlternate={rgb_tuple(pal['surface'])}
ForegroundNormal={rgb_tuple(pal['on_surface'])}
ForegroundInactive={rgb_tuple(pal['on_surface_variant'])}

[Colors:Header][Inactive]
BackgroundNormal={rgb_tuple(pal['surface'])}
ForegroundNormal={rgb_tuple(pal['on_surface_variant'])}

[WM]
activeBackground={rgb_tuple(pal['surface_container'])}
activeForeground={rgb_tuple(pal['on_surface'])}
inactiveBackground={rgb_tuple(pal['surface'])}
inactiveForeground={rgb_tuple(pal['on_surface_variant'])}
"""
    write_atomic(HOME / ".local" / "share" / "color-schemes" / "QuietGlass.colors", kde_colors)
    write_atomic(CONFIG_DIR / "kdeglobals", kde_colors)


def sync_folder_icons(pal: dict, mode: str) -> None:
    """Generates a sleek, macOS/COSMIC-inspired rounded Quiet Glass SVG folder
    icon theme dynamically tinted by the active wallpaper palette, inheriting
    breeze-dark/breeze for all toolbar and app icons."""
    is_dark = (mode == "dark")
    accent = pal["primary"]
    back_fill = mix_hex(accent, "#0b0d13" if is_dark else "#1e293b", 0.36 if is_dark else 0.25)
    front_top = mix_hex(accent, "#ffffff" if is_dark else "#ffffff", 0.10 if is_dark else 0.04)
    front_bot = mix_hex(accent, "#0b0d13", 0.16 if is_dark else 0.12)
    glyph_col = mix_hex(pal["on_primary"], accent, 0.22)
    highlight = "rgba(255,255,255,0.28)"

    def make_folder_svg(glyph_path: str = "") -> str:
        glyph_block = f'<g fill="none" stroke="{glyph_col}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" opacity="0.82">{glyph_path}</g>' if glyph_path else ""
        return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">
  <defs>
    <linearGradient id="fg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{front_top}"/>
      <stop offset="100%" stop-color="{front_bot}"/>
    </linearGradient>
  </defs>
  <!-- Back tab -->
  <path d="M8 14C8 10.686 10.686 8 14 8H24.6C26.4 8 28.1 8.8 29.2 10.2L32.4 14H50C53.314 14 56 16.686 56 20V48C56 51.314 53.314 54 50 54H14C10.686 54 8 51.314 8 48V14Z" fill="{back_fill}"/>
  <!-- Front frosted plate -->
  <rect x="6" y="19" width="52" height="36" rx="7" fill="url(#fg)"/>
  <!-- Subtle top hairline specular edge -->
  <path d="M13 20H51" stroke="{highlight}" stroke-width="1.2" stroke-linecap="round"/>
  {glyph_block}
</svg>
"""

    glyphs = {
        "folder": "",
        "inode-directory": "",
        "folder-open": "",
        "folder-home": '<path d="M24 38L32 31L40 38"/><path d="M26 36.5V44H38V36.5"/>',
        "user-home": '<path d="M24 38L32 31L40 38"/><path d="M26 36.5V44H38V36.5"/>',
        "folder-download": '<path d="M32 30V42"/><path d="M26.5 37L32 42.5L37.5 37"/><path d="M25 45H39"/>',
        "folder-downloads": '<path d="M32 30V42"/><path d="M26.5 37L32 42.5L37.5 37"/><path d="M25 45H39"/>',
        "folder-pictures": '<rect x="23" y="31" width="18" height="13" rx="2"/><circle cx="28" cy="35.5" r="1.4"/><path d="M24.5 43L30 37.5L34 41L36.5 38.5L40 43"/>',
        "folder-images": '<rect x="23" y="31" width="18" height="13" rx="2"/><circle cx="28" cy="35.5" r="1.4"/><path d="M24.5 43L30 37.5L34 41L36.5 38.5L40 43"/>',
        "folder-documents": '<path d="M26 30H35L39 34V45H26Z"/><path d="M29 37H36"/><path d="M29 41H34"/>',
        "folder-music": '<path d="M29 42V32L39 30V40"/><circle cx="26.5" cy="42.5" r="2.2"/><circle cx="36.5" cy="40.5" r="2.2"/>',
        "folder-videos": '<rect x="23" y="31" width="18" height="13" rx="2"/><path d="M30 35L35.5 37.5L30 40Z"/>',
        "folder-desktop": '<rect x="23" y="31" width="18" height="11" rx="1.8"/><path d="M28 45H36"/><path d="M32 42V45"/>',
        "folder-development": '<path d="M28 34L24 37.5L28 41"/><path d="M36 34L40 37.5L36 41"/><path d="M33.5 32.5L30.5 42.5"/>',
        "folder-templates": '<rect x="25" y="31" width="14" height="14" rx="2"/><path d="M28 35H36"/><path d="M28 39H36"/>',
        "folder-publicshare": '<circle cx="32" cy="34.5" r="2.6"/><path d="M26 44C26 40.8 28.7 39 32 39C35.3 39 38 40.8 38 44"/>',
    }

    theme_root = HOME / ".local" / "share" / "icons" / "QuietGlass"
    inherits = "breeze-dark,Adwaita,hicolor" if is_dark else "breeze,Adwaita,hicolor"
    index_ini = f"""[Icon Theme]
Name=QuietGlass
Comment=Dynamic Quiet Glass folder icons inheriting {inherits}
Inherits={inherits}
Directories=places/scalable,places/64,places/48,places/32

[places/scalable]
Size=64
MinSize=16
MaxSize=256
Context=Places
Type=Scalable

[places/64]
Size=64
Context=Places
Type=Scalable

[places/48]
Size=48
Context=Places
Type=Scalable

[places/32]
Size=32
Context=Places
Type=Scalable
"""
    write_atomic(theme_root / "index.theme", index_ini)

    for sub in ("places/scalable", "places/64", "places/48", "places/32"):
        d = theme_root / sub
        d.mkdir(parents=True, exist_ok=True)
        for name, glyph in glyphs.items():
            write_atomic(d / f"{name}.svg", make_folder_svg(glyph))

    # Clear KDE icon cache so Dolphin picks up fresh dynamic folder colors on reopen
    for cache_file in (HOME / ".cache").glob("icon-cache.kcache*"):
        try:
            cache_file.unlink()
        except OSError:
            pass
    if shutil.which("gtk-update-icon-cache"):
        subprocess.run(["gtk-update-icon-cache", "-f", "-t", str(theme_root)], capture_output=True)


def sync_firefox(pal: dict, mode: str) -> None:
    is_dark = (mode == "dark")
    ff_css = f"""/* Auto-generated by Quiet Glass matugen theme sync */
:root {{
    --qg-bg: {pal['surface']};
    --qg-bg-dim: {pal['surface_dim']};
    --qg-surface: {pal['surface_container']};
    --qg-elevated: {pal['surface_container_high']};
    --qg-hover: {pal['surface_container_highest']};
    --qg-border: {pal['outline_variant']};
    --qg-accent: {pal['primary']};
    --qg-on-accent: {pal['on_primary']};
    --qg-tertiary: {pal['tertiary']};
    --qg-text: {pal['on_surface']};
    --qg-text-muted: {pal['on_surface_variant']};
    --qg-scheme: {'dark' if is_dark else 'light'};
}}
"""
    write_atomic(CACHE_DIR / "firefox-colors.css", ff_css)

    # Sync directly into every Firefox profile chrome/ directory (avoids Firefox file:// @import restrictions)
    for base in (CONFIG_DIR / "mozilla" / "firefox", HOME / ".mozilla" / "firefox"):
        if not base.is_dir():
            continue
        for prof in base.iterdir():
            if prof.is_dir() and (prof / "chrome").is_dir():
                write_atomic(prof / "chrome" / "quiet-glass-colors.css", ff_css)


def sync_kitty(pal: dict, mode: str, tint_strength: float) -> None:
    is_dark = (mode == "dark")
    accent = pal["primary"]

    # Clean Quiet Glass terminal canvas driven by Config.appearance.tintStrength
    bg_tint = max(0.0, min(0.35, tint_strength)) if is_dark else max(0.0, min(0.18, tint_strength * 0.5))
    bg = mix_hex("#0d1017" if is_dark else "#f7f9fc", accent, bg_tint)
    fg = "#e6edf3" if is_dark else "#151923"
    opacity = "0.90" if is_dark else "0.94"

    # Perceptually balanced semantic ANSI colors gently harmonized with wallpaper accent
    if is_dark:
        c0 = mix_hex("#1c212b", accent, 0.08)
        c8 = mix_hex("#636e82", accent, 0.10)
        c7 = "#cdd6e4"
        c15 = "#f3f6fc"
        red = harmonize_ansi("#f7768e", accent, 0.10, True)
        green = harmonize_ansi("#73daca", accent, 0.10, True)
        yellow = harmonize_ansi("#e0af68", accent, 0.10, True)
        blue = harmonize_ansi("#7aa2f7", accent, 0.22, True)
        magenta = harmonize_ansi("#bb9af7", accent, 0.18, True)
        cyan = harmonize_ansi("#7dcfff", accent, 0.16, True)
        bright_red = mix_hex(red, "#ffffff", 0.14)
        bright_green = mix_hex(green, "#ffffff", 0.14)
        bright_yellow = mix_hex(yellow, "#ffffff", 0.14)
        bright_blue = mix_hex(blue, "#ffffff", 0.14)
        bright_magenta = mix_hex(magenta, "#ffffff", 0.14)
        bright_cyan = mix_hex(cyan, "#ffffff", 0.14)
    else:
        c0 = "#242936"
        c8 = "#687387"
        c7 = "#d4dce8"
        c15 = "#ffffff"
        red = harmonize_ansi("#d13b56", accent, 0.08, False)
        green = harmonize_ansi("#1f8a5b", accent, 0.08, False)
        yellow = harmonize_ansi("#b37412", accent, 0.08, False)
        blue = harmonize_ansi("#2b6cb0", accent, 0.22, False)
        magenta = harmonize_ansi("#7e4fd4", accent, 0.16, False)
        cyan = harmonize_ansi("#0f859c", accent, 0.14, False)
        bright_red = mix_hex(red, "#000000", 0.12)
        bright_green = mix_hex(green, "#000000", 0.12)
        bright_yellow = mix_hex(yellow, "#000000", 0.12)
        bright_blue = mix_hex(blue, "#000000", 0.12)
        bright_magenta = mix_hex(magenta, "#000000", 0.12)
        bright_cyan = mix_hex(cyan, "#000000", 0.12)

    sel_fg = contrast_text(accent)
    kitty_colors = f"""# Auto-generated by Quiet Glass matugen theme sync
foreground              {fg}
background              {bg}
background_opacity      {opacity}
selection_foreground    {sel_fg}
selection_background    {accent}

cursor                  {accent}
cursor_text_color       {sel_fg}

url_color               {cyan}

active_border_color     {accent}
inactive_border_color   {pal['outline_variant']}

active_tab_foreground   {sel_fg}
active_tab_background   {accent}
inactive_tab_foreground {pal['on_surface_variant']}
inactive_tab_background {pal['surface_container']}

# Black / Bright Black
color0  {c0}
color8  {c8}

# Red / Bright Red
color1  {red}
color9  {bright_red}

# Green / Bright Green
color2  {green}
color10 {bright_green}

# Yellow / Bright Yellow
color3  {yellow}
color11 {bright_yellow}

# Blue / Bright Blue
color4  {blue}
color12 {bright_blue}

# Magenta / Bright Magenta
color5  {magenta}
color13 {bright_magenta}

# Cyan / Bright Cyan
color6  {cyan}
color14 {bright_cyan}

# White / Bright White
color7  {c7}
color15 {c15}
"""
    kitty_dir = CONFIG_DIR / "kitty"
    write_atomic(kitty_dir / "colors.conf", kitty_colors)

    kitty_conf = kitty_dir / "kitty.conf"
    if not kitty_conf.exists():
        write_atomic(
            kitty_conf,
            "# Quiet Glass Kitty config\nfont_family JetBrainsMono Nerd Font\nfont_size 11.0\nwindow_padding_width 10\ninclude colors.conf\n",
        )
    else:
        existing = kitty_conf.read_text(encoding="utf-8")
        if "colors.conf" not in existing:
            write_atomic(kitty_conf, existing.rstrip() + "\ninclude colors.conf\n")

    subprocess.run(["pkill", "-USR1", "-x", "kitty"], capture_output=True)


def sync_shell_cli(pal: dict, mode: str) -> None:
    """Syncs Fish syntax + FZF palette, Starship [palettes.quiet_glass], and btop theme."""
    is_dark = (mode == "dark")
    primary = hex_no_hash(pal["primary"])
    secondary = hex_no_hash(pal["secondary"])
    tertiary = hex_no_hash(pal["tertiary"])
    text = hex_no_hash(pal["on_surface"])
    muted = hex_no_hash(pal["outline"])
    error = hex_no_hash(pal["error"])
    bg = hex_no_hash(pal["surface"])
    elev = hex_no_hash(pal["surface_container_high"])
    border = hex_no_hash(pal["outline_variant"])
    on_pri = hex_no_hash(pal["on_primary"])

    # 1. Fish syntax colors + FZF palette (live-reloaded via SIGUSR2)
    fish_colors = f"""# Auto-generated by Quiet Glass matugen theme sync
set -g fish_color_normal {text}
set -g fish_color_command {primary} --bold
set -g fish_color_keyword {tertiary}
set -g fish_color_quote {secondary}
set -g fish_color_redirection {tertiary}
set -g fish_color_end {muted}
set -g fish_color_error {error}
set -g fish_color_param {text}
set -g fish_color_option {secondary}
set -g fish_color_comment {muted} --italics
set -g fish_color_selection --background={elev}
set -g fish_color_search_match --background={elev}
set -g fish_color_operator {primary}
set -g fish_color_escape {tertiary}
set -g fish_color_autosuggestion {muted}
set -g fish_color_valid_path --underline
set -g fish_pager_color_progress {muted}
set -g fish_pager_color_prefix {primary} --bold
set -g fish_pager_color_completion {text}
set -g fish_pager_color_description {muted}
set -g fish_pager_color_selected_background --background={elev}

set -gx FZF_DEFAULT_OPTS "\\
  --height=55% --layout=reverse --border=rounded --margin=1 --padding=1 \\
  --prompt='󰍉 ' --pointer='❯' --marker='✓' \\
  --color=fg:#{text},bg:-1,hl:#{primary} \\
  --color=fg+:#{text},bg+:#{elev},hl+:#{primary} \\
  --color=info:#{tertiary},prompt:#{primary},pointer:#{primary} \\
  --color=marker:#{secondary},spinner:#{primary},header:#{muted},border:#{border}"
"""
    write_atomic(CACHE_DIR / "fish-colors.fish", fish_colors)
    subprocess.run(["pkill", "-USR2", "-x", "fish"], capture_output=True)

    # 2. Starship dynamic [palettes.quiet_glass] block
    starship_path = CONFIG_DIR / "starship.toml"
    marker = "# --- QUIET GLASS DYNAMIC PALETTE (AUTO-UPDATED BY apply-theme.py) ---"
    palette_block = f"""{marker}
[palettes.quiet_glass]
primary = "{pal['primary']}"
secondary = "{pal['secondary']}"
tertiary = "{pal['tertiary']}"
text = "{pal['on_surface']}"
muted = "{pal['outline']}"
error = "{pal['error']}"
success = "{'#4ade80' if is_dark else '#16a34a'}"
warning = "{'#fbbf24' if is_dark else '#d97706'}"
"""
    if starship_path.exists():
        existing = starship_path.read_text(encoding="utf-8")
        if marker in existing:
            prefix = existing.split(marker)[0].rstrip() + "\n\n"
            write_atomic(starship_path, prefix + palette_block)
        else:
            write_atomic(starship_path, existing.rstrip() + "\n\n" + palette_block)

    # 3. Matching btop Quiet Glass theme
    btop_theme = f"""# Auto-generated by Quiet Glass matugen theme sync
theme[main_bg]="{pal['surface']}"
theme[main_fg]="{pal['on_surface']}"
theme[title]="{pal['on_surface']}"
theme[hi_fg]="{pal['primary']}"
theme[selected_bg]="{pal['surface_container_high']}"
theme[selected_fg]="{pal['primary']}"
theme[inactive_fg]="{pal['outline']}"
theme[graph_text]="{pal['on_surface_variant']}"
theme[meter_bg]="{pal['surface_container_high']}"
theme[proc_misc]="{pal['tertiary']}"
theme[cpu_box]="{pal['outline_variant']}"
theme[mem_box]="{pal['outline_variant']}"
theme[net_box]="{pal['outline_variant']}"
theme[proc_box]="{pal['outline_variant']}"
theme[div_line]="{pal['outline_variant']}"
theme[temp_start]="{pal['secondary']}"
theme[temp_mid]="{pal['primary']}"
theme[temp_end]="{pal['error']}"
theme[cpu_start]="{pal['secondary']}"
theme[cpu_mid]="{pal['primary']}"
theme[cpu_end]="{pal['tertiary']}"
theme[free_start]="{pal['secondary']}"
theme[free_mid]="{pal['primary']}"
theme[free_end]="{pal['tertiary']}"
theme[cached_start]="{pal['secondary']}"
theme[cached_mid]="{pal['primary']}"
theme[cached_end]="{pal['tertiary']}"
theme[available_start]="{pal['secondary']}"
theme[available_mid]="{pal['primary']}"
theme[available_end]="{pal['tertiary']}"
theme[used_start]="{pal['primary']}"
theme[used_mid]="{pal['tertiary']}"
theme[used_end]="{pal['error']}"
theme[download_start]="{pal['secondary']}"
theme[download_mid]="{pal['primary']}"
theme[download_end]="{pal['tertiary']}"
theme[upload_start]="{pal['tertiary']}"
theme[upload_mid]="{pal['primary']}"
theme[upload_end]="{pal['error']}"
"""
    write_atomic(CONFIG_DIR / "btop" / "themes" / "quiet-glass.theme", btop_theme)
    btop_conf = CONFIG_DIR / "btop" / "btop.conf"
    if not btop_conf.exists():
        write_atomic(btop_conf, 'color_theme = "quiet-glass"\ntheme_background = False\nrounded_corners = True\n')


def sync_hyprlock(image: str, pal: dict, mode: str) -> None:
    is_dark = (mode == "dark")
    surface_alpha = "bf" if is_dark else "cc"
    hyprlock_colors = f"""# Auto-generated by Quiet Glass matugen theme sync
$wallpaper = {image}
$bg_solid = {hex_to_rgba_hypr(pal['surface_dim'], 'ff')}
$surface_glass = {hex_to_rgba_hypr(pal['surface_container'], surface_alpha)}
$accent = {hex_to_rgba_hypr(pal['primary'], 'ff')}
$accent_border = {hex_to_rgba_hypr(pal['primary'], 'aa')}
$text_primary = {hex_to_rgba_hypr(pal['on_surface'], 'ff')}
$text_secondary = {hex_to_rgba_hypr(pal['on_surface_variant'], 'dd')}
$text_muted = {hex_to_rgba_hypr(pal['outline'], 'cc')}
$danger = {hex_to_rgba_hypr(pal['error'], 'ff')}
$warning = rgba(fbbf24ff)
"""
    write_atomic(CONFIG_DIR / "hypr" / "hyprlock-colors.conf", hyprlock_colors)


def main() -> int:
    parser = argparse.ArgumentParser(description="Quiet Glass Matugen Theme Sync")
    parser.add_argument("image", help="Path to wallpaper image")
    parser.add_argument("--mode", choices=["dark", "light"], default="dark")
    parser.add_argument("--scheme", default="scheme-tonal-spot")
    parser.add_argument("--source-index", type=int, default=0)
    parser.add_argument("--tint", type=float, default=0.08)
    args = parser.parse_args()

    img = os.path.expanduser(args.image)
    if not os.path.isfile(img):
        print(json.dumps({"ok": False, "error": f"Image not found: {img}"}))
        return 1

    try:
        raw, used_idx, sources = run_matugen(img, args.mode, args.scheme, max(0, args.source_index))
        dark_pal = build_flat_palette(raw, "dark", args.tint)
        light_pal = build_flat_palette(raw, "light", args.tint)
        active = dark_pal if args.mode == "dark" else light_pal

        sync_quickshell_palette(img, args.mode, args.scheme, used_idx, sources, dark_pal, light_pal)
        sync_hyprland(active)
        sync_hyprlock(img, active, args.mode)
        sync_gtk(active, args.mode)
        sync_qt_kde(active)
        sync_folder_icons(active, args.mode)
        sync_firefox(active, args.mode)
        sync_kitty(active, args.mode, args.tint)
        sync_shell_cli(active, args.mode)

        print(json.dumps({
            "ok": True,
            "accent": active["primary"],
            "secondary": active["secondary"],
            "tertiary": active["tertiary"],
            "surface": active["surface"],
            "error": active["error"],
            "sourceIndex": used_idx,
            "sourceCount": len(sources),
        }))
        return 0
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        return 1


if __name__ == "__main__":
    sys.exit(main())
