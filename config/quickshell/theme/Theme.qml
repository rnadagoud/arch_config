pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: theme

    // Optional matugen dynamic palette (~/.cache/shell/palette.json)
    property string dynamicAccentDark: ""
    property string dynamicAccentLight: ""
    property string dynamicSecondary: ""
    property string dynamicTertiary: ""
    property var dynamicSwatches: []

    readonly property string dynamicAccent: isDark
        ? (dynamicAccentDark || dynamicAccentLight)
        : (dynamicAccentLight || dynamicAccentDark)

    FileView {
        id: paletteFile
        path: Config.appearance.useDynamicPalette
            ? (Quickshell.env("HOME") + "/.cache/shell/palette.json")
            : ""
        watchChanges: Config.appearance.useDynamicPalette
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (!parsed)
                    return;
                if (parsed.dark && parsed.dark.primary)
                    theme.dynamicAccentDark = String(parsed.dark.primary);
                if (parsed.light && parsed.light.primary)
                    theme.dynamicAccentLight = String(parsed.light.primary);
                if (!theme.dynamicAccentDark && parsed.accent)
                    theme.dynamicAccentDark = String(parsed.accent);
                if (!theme.dynamicAccentLight && parsed.accent)
                    theme.dynamicAccentLight = String(parsed.accent);
                theme.dynamicSecondary = parsed.secondary ? String(parsed.secondary) : "";
                theme.dynamicTertiary = parsed.tertiary ? String(parsed.tertiary) : "";

                const activeSet = theme.isDark ? (parsed.dark || parsed) : (parsed.light || parsed);
                const sw = [];
                if (activeSet.primary) sw.push(String(activeSet.primary));
                if (activeSet.secondary) sw.push(String(activeSet.secondary));
                if (activeSet.tertiary) sw.push(String(activeSet.tertiary));
                if (activeSet.surface_container) sw.push(String(activeSet.surface_container));
                if (activeSet.error) sw.push(String(activeSet.error));
                theme.dynamicSwatches = sw;
            } catch (e) {
                console.warn("[Theme] Ignoring malformed palette.json:", e);
            }
        }
    }

    // Color math utilities
    function mix(c1: color, c2: color, weight: real): color {
        const w = Math.max(0, Math.min(1, weight));
        return Qt.rgba(
            c1.r * (1 - w) + c2.r * w,
            c1.g * (1 - w) + c2.g * w,
            c1.b * (1 - w) + c2.b * w,
            c1.a * (1 - w) + c2.a * w
        );
    }

    function withAlpha(c: color, alpha: real): color {
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, alpha)));
    }

    function luminance(c: color): real {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    }

    readonly property bool isDark: Config.appearance.darkMode

    // Base accent (custom or matugen)
    readonly property color accent: {
        const raw = (Config.appearance.useDynamicPalette && dynamicAccent.length > 0)
            ? dynamicAccent
            : Config.appearance.accentColor;
        return Qt.color(raw);
    }

    readonly property color accentSoft: withAlpha(accent, Config.glass.accentSoftOpacity)
    readonly property color accentMuted: withAlpha(accent, Config.glass.accentSoftOpacity * 0.55)
    readonly property color accentBorder: withAlpha(accent, isDark ? 0.48 : 0.55)
    readonly property color textOnAccent: luminance(accent) > 0.52 ? Qt.color("#0B0D12") : Qt.color("#FFFFFF")

    // Neutral slate bases subtly tinted by accent
    readonly property color _baseNeutralDark: Qt.color("#11141B")
    readonly property color _baseNeutralLight: Qt.color("#F4F6FB")
    readonly property color _baseNeutral: isDark ? _baseNeutralDark : _baseNeutralLight
    readonly property color _tintedBase: mix(_baseNeutral, accent, Config.appearance.tintStrength)

    // Surface tiers
    readonly property color surfaceBar: withAlpha(_tintedBase, Config.glass.barOpacity)
    readonly property color surfacePanel: withAlpha(_tintedBase, Config.glass.panelOpacity)
    readonly property color surfaceSolid: isDark
        ? mix(Qt.color("#141821"), accent, Config.appearance.tintStrength * 0.8)
        : mix(Qt.color("#F7F9FC"), accent, Config.appearance.tintStrength * 0.6)

    readonly property color _overlayTint: isDark ? Qt.color("#FFFFFF") : Qt.color("#0B0D12")
    readonly property color surfaceElevated: withAlpha(_overlayTint, Config.glass.elevatedOpacity)
    readonly property color surfaceHover: withAlpha(_overlayTint, Config.glass.hoverOpacity)
    readonly property color surfacePressed: withAlpha(_overlayTint, Config.glass.pressOpacity)
    readonly property color surfaceScrim: isDark ? Qt.rgba(0.03, 0.04, 0.06, 0.55) : Qt.rgba(0.10, 0.12, 0.18, 0.25)

    // Borders
    readonly property color borderSubtle: withAlpha(_overlayTint, Config.glass.borderOpacity)
    readonly property color borderStrong: withAlpha(_overlayTint, Math.min(1.0, Config.glass.borderOpacity * 1.7))
    readonly property int borderWidth: Config.glass.borderWidth

    // Text hierarchy — 100% opaque premixed colors so secondary/muted text never
    // bleeds into Hyprland's blurred layer alpha channel or turns fuzzy at 1080p.
    readonly property color textPrimary: isDark ? Qt.color("#F3F6FC") : Qt.color("#111521")
    readonly property color textSecondary: mix(textPrimary, _tintedBase, isDark ? 0.25 : 0.30)
    readonly property color textMuted: mix(textPrimary, _tintedBase, isDark ? 0.44 : 0.48)

    // Semantic status colors
    readonly property color statusSuccess: isDark ? Qt.color("#4ADE80") : Qt.color("#16A34A")
    readonly property color statusWarning: isDark ? Qt.color("#FBBF24") : Qt.color("#D97706")
    readonly property color statusDanger: isDark ? Qt.color("#F87171") : Qt.color("#DC2626")
    readonly property color statusInfo: isDark ? Qt.color("#60A5FA") : Qt.color("#2563EB")

    // Spacing tokens (4px grid scaled)
    function space(units: real): int {
        return Math.max(0, Math.round(units * 4 * Config.geometry.spacingScale));
    }

    readonly property int spaceXs: space(1)   // 4
    readonly property int spaceSm: space(2)   // 8
    readonly property int spaceMd: space(3)   // 12
    readonly property int spaceLg: space(4)   // 16
    readonly property int spaceXl: space(6)   // 24

    // Geometry / Concentric Radii
    readonly property int radiusSm: Config.geometry.radiusSm
    readonly property int radiusMd: Config.geometry.radiusMd
    readonly property int radiusLg: Config.geometry.radiusLg
    readonly property int radiusFull: 9999

    function innerRadius(outer: int, padding: int): int {
        return Math.max(4, outer - Math.round(padding * 0.65));
    }

    // Typography
    readonly property string fontSans: Config.typography.fontSans
    readonly property string fontMono: Config.typography.fontMono
    readonly property string fontIcon: "JetBrainsMono Nerd Font Propo"

    function fontSize(px: real): int {
        return Math.max(9, Math.round(px * Config.typography.fontScale));
    }

    readonly property int fontMicro: fontSize(11)
    readonly property int fontCaption: fontSize(12)
    readonly property int fontBody: fontSize(13)
    readonly property int fontTitle: fontSize(15)
    readonly property int fontTitleLg: fontSize(20)
    readonly property int fontDisplay: fontSize(44)
}
