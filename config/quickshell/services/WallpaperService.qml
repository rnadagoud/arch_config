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

    function expandHome(p: string): string {
        const s = String(p || "").trim();
        if (s.startsWith("~/"))
            return Quickshell.env("HOME") + s.substring(1);
        if (s === "~")
            return Quickshell.env("HOME");
        return s;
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
            `mkdir -p "${dir}" && find "${dir}" -maxdepth 3 -type f \\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" -o -iname "*.avif" \\) 2>/dev/null | sort`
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
            syncThemeFor(full);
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
            syncThemeFor(currentPath);
    }

    function syncThemeFor(imagePath: string): void {
        if (!imagePath)
            return;
        syncingTheme = true;
        lastError = "";
        statusMessage = "Generating matugen palette & syncing apps...";
        const mode = Config.appearance.darkMode ? "dark" : "light";
        const scheme = Config.wallpaper.schemeType || "scheme-tonal-spot";
        const srcIdx = Math.max(0, Math.min(4, Config.wallpaper.sourceColorIndex || 0));
        const tint = Number(Config.appearance.tintStrength || 0.08).toFixed(2);

        if (syncProc.running)
            syncProc.running = false;
        syncProc.command = [
            "python3", scriptPath,
            imagePath,
            "--mode", mode,
            "--scheme", scheme,
            "--source-index", String(srcIdx),
            "--tint", tint
        ];
        syncProc.running = true;
    }

    function openWallpaperFolder(): void {
        Quickshell.execDetached(["bash", "-c", `mkdir -p "${resolvedDirectory}" && xdg-open "${resolvedDirectory}"`]);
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
                wp.syncingTheme = false;
                try {
                    const res = JSON.parse(this.text || "{}");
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
            if (Config.appearance.useDynamicPalette && wp.currentPath.length > 0)
                resyncDebounce.restart();
        }
        function onTintStrengthChanged(): void {
            if (Config.appearance.useDynamicPalette && wp.currentPath.length > 0)
                resyncDebounce.restart();
        }
    }

    Connections {
        target: Config.wallpaper
        function onSchemeTypeChanged(): void {
            if (Config.wallpaper.autoSyncTheme && wp.currentPath.length > 0)
                resyncDebounce.restart();
        }
        function onSourceColorIndexChanged(): void {
            if (Config.wallpaper.autoSyncTheme && wp.currentPath.length > 0)
                resyncDebounce.restart();
        }
        function onDirectoryChanged(): void {
            wp.scanDirectory();
        }
    }

    Timer {
        id: resyncDebounce
        interval: 220
        repeat: false
        onTriggered: wp.resyncTheme()
    }

    Component.onCompleted: scanDirectory()
}
