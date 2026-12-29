pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: wp

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/scripts/apply-theme.py"

    // Array of { path, name, folder }
    property var wallpapers: []
    property bool scanning: false
    property bool syncingTheme: false
    property string statusMessage: ""
    property string lastError: ""

    property bool _cancellingSync: false
    property bool _pendingTintOnly: false

    function expandHome(p: string): string {
        const s = String(p || "").trim();
        if (s.startsWith("~/"))
            return Quickshell.env("HOME") + s.substring(1);
        if (s === "~")
            return Quickshell.env("HOME");
        return s;
    }

    function toFileUrl(p: string): string {
        const s = String(p || "");
        if (s.length === 0)
            return "";
        if (s.startsWith("file://"))
            return s;
        return "file://" + s.replace(/%/g, "%25").replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    readonly property string resolvedDirectory: expandHome(Config.wallpaper.directory || "~/Pictures/Wallpapers")
    readonly property string currentPath: expandHome(Config.wallpaper.currentPath || "")

    function scanDirectory(): void {
        if (scanProc.running)
            return;
        scanning = true;
        const dir = resolvedDirectory;
        scanProc.command = [
            "bash", "-c",
            "mkdir -p \"$1\" && find \"$1\" -maxdepth 3 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.avif' \\) 2>/dev/null | sort",
            "--", dir
        ];
        scanProc.running = true;
    }

    function applyWallpaper(path: string): void {
        const full = expandHome(path);
        if (!full)
            return;
        Config.wallpaper.currentPath = full;
        if (Config.wallpaper.autoSyncTheme)
            Config.appearance.useDynamicPalette = true;
        Config.save();

        if (Config.wallpaper.autoSyncTheme)
            syncThemeFor(full, false);
    }

    function applyRandom(): void {
        if (wallpapers.length === 0) {
            scanDirectory();
            return;
        }
        if (wallpapers.length === 1) {
            applyWallpaper(wallpapers[0].path);
            return;
        }
        let tries = 0;
        let pick = wallpapers[0];
        while (tries < 6) {
            const idx = Math.floor(Math.random() * wallpapers.length);
            pick = wallpapers[idx];
            if (pick.path !== currentPath)
                break;
            tries++;
        }
        applyWallpaper(pick.path);
    }

    function resyncTheme(): void {
        if (currentPath.length > 0)
            syncThemeFor(currentPath, false);
    }

    function syncThemeFor(imagePath: string, tintOnly: bool): void {
        if (!imagePath)
            return;
        syncingTheme = true;
        lastError = "";
        statusMessage = tintOnly ? "Updating surface tint..." : "Generating matugen palette & syncing apps...";
        const mode = Config.appearance.darkMode ? "dark" : "light";
        const scheme = Config.wallpaper.schemeType || "scheme-tonal-spot";
        const srcIdx = Math.max(0, Math.min(4, Config.wallpaper.sourceColorIndex || 0));
        const rawTint = (Config.appearance.tintStrength !== undefined && Config.appearance.tintStrength !== null)
            ? Number(Config.appearance.tintStrength)
            : 0.08;
        const tint = (isNaN(rawTint) ? 0.08 : Math.max(0, Math.min(0.35, rawTint))).toFixed(2);

        if (syncProc.running) {
            _cancellingSync = true;
            syncProc.running = false;
        }

        const cmd = [
            "python3", scriptPath,
            imagePath,
            "--mode", mode,
            "--scheme", scheme,
            "--source-index", String(srcIdx),
            "--tint", tint
        ];
        if (tintOnly)
            cmd.push("--tint-only");

        _cancellingSync = false;
        syncProc.command = cmd;
        syncProc.running = true;
    }

    function openWallpaperFolder(): void {
        Quickshell.execDetached([
            "bash", "-c",
            "mkdir -p \"$1\" && exec xdg-open \"$1\"",
            "--", resolvedDirectory
        ]);
    }

    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: {
                wp.scanning = false;
                const lines = this.text.split("\n");
                const items = [];
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].trim();
                    if (!p)
                        continue;
                    const parts = p.split("/");
                    const name = parts[parts.length - 1] || p;
                    const folder = parts.length > 1 ? parts[parts.length - 2] : "";
                    items.push({ path: p, name: name, folder: folder });
                }
                wp.wallpapers = items;
            }
        }
    }

    Process {
        id: syncProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (wp._cancellingSync)
                    return;
                wp.syncingTheme = false;
                const raw = (this.text || "").trim();
                if (!raw)
                    return;
                try {
                    const res = JSON.parse(raw);
                    if (res.ok) {
                        wp.lastError = "";
                        wp.statusMessage = `Synced Shell, Hyprland, GTK, Qt & Kitty (${res.accent})`;
                        statusClearTimer.restart();
                    } else {
                        wp.lastError = res.error || "Theme sync failed";
                        wp.statusMessage = "";
                    }
                } catch (e) {
                    wp.lastError = "Unexpected matugen output";
                    wp.statusMessage = "";
                }
            }
        }
        stderr: StdioCollector {}
    }

    Timer {
        id: statusClearTimer
        interval: 3600
        repeat: false
        onTriggered: wp.statusMessage = ""
    }

    // Re-sync system-wide theme automatically when Dark/Light mode or scheme changes
    Connections {
        target: Config.appearance
        function onDarkModeChanged(): void {
            if (Config.appearance.useDynamicPalette && wp.currentPath.length > 0) {
                wp._pendingTintOnly = false;
                resyncDebounce.restart();
            }
        }
        function onTintStrengthChanged(): void {
            if (Config.appearance.useDynamicPalette && wp.currentPath.length > 0) {
                if (!resyncDebounce.running)
                    wp._pendingTintOnly = true;
                resyncDebounce.restart();
            }
        }
    }

    Connections {
        target: Config.wallpaper
        function onSchemeTypeChanged(): void {
            if (Config.wallpaper.autoSyncTheme && wp.currentPath.length > 0) {
                wp._pendingTintOnly = false;
                resyncDebounce.restart();
            }
        }
        function onSourceColorIndexChanged(): void {
            if (Config.wallpaper.autoSyncTheme && wp.currentPath.length > 0) {
                wp._pendingTintOnly = false;
                resyncDebounce.restart();
            }
        }
        function onDirectoryChanged(): void {
            wp.scanDirectory();
        }
    }

    Timer {
        id: resyncDebounce
        interval: 220
        repeat: false
        onTriggered: {
            const tintOnly = wp._pendingTintOnly;
            wp._pendingTintOnly = false;
            if (wp.currentPath.length > 0)
                wp.syncThemeFor(wp.currentPath, tintOnly);
        }
    }

    Component.onCompleted: scanDirectory()
}
