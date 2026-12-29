pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: Quickshell.env("HOME") + "/.config/quickshell/config.json"

    // Exposed reactive sections (direct aliases to JsonAdapter sub-objects)
    readonly property alias appearance: adapter.appearance
    readonly property alias glass: adapter.glass
    readonly property alias geometry: adapter.geometry
    readonly property alias typography: adapter.typography
    readonly property alias animations: adapter.animations
    readonly property alias bar: adapter.bar
    readonly property alias dashboard: adapter.dashboard
    readonly property alias controlCenter: adapter.controlCenter
    readonly property alias notifications: adapter.notifications
    readonly property alias overview: adapter.overview
    readonly property alias powerMenu: adapter.powerMenu
    readonly property alias wallpaper: adapter.wallpaper
    readonly property alias osd: adapter.osd

    property bool loaded: false
    property bool loadFailed: false
    // Runtime-only override (e.g. Gaming Mode) — never persisted to config.json
    property bool animationsSuppressed: false

    Timer {
        id: saveTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (root.loaded && !root.loadFailed)
                configFile.writeAdapter();
        }
    }

    function save(): void {
        if (!root.loaded || root.loadFailed)
            return;
        saveTimer.restart();
    }

    function saveNow(): void {
        if (!root.loaded || root.loadFailed)
            return;
        saveTimer.stop();
        configFile.writeAdapter();
    }

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        atomicWrites: true
        blockLoading: true

        onLoaded: {
            try {
                const raw = configFile.text();
                if (raw && raw.trim().length > 0)
                    JSON.parse(raw);
                root.loadFailed = false;
                root.loaded = true;
            } catch (e) {
                console.warn("[Config] Malformed config.json; refusing to overwrite with defaults:", e);
                root.loadFailed = true;
                root.loaded = false;
            }
        }
        onFileChanged: reload()
        onAdapterUpdated: root.save()
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) {
                root.loadFailed = false;
                root.loaded = true;
                writeAdapter();
            } else {
                console.warn("[Config] Failed to load config.json:", FileViewError.toString(error));
                root.loadFailed = true;
                root.loaded = false;
            }
        }
        onSaveFailed: function(error) {
            console.warn("[Config] Failed to save config.json:", FileViewError.toString(error));
        }

        JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                property bool darkMode: true
                property string preset: "quiet-glass"
                property string accentColor: "#7AB8FF"
                property bool useDynamicPalette: false
                property real tintStrength: 0.08
            }

            property JsonObject glass: JsonObject {
                property real barOpacity: 0.68
                property real panelOpacity: 0.80
                property real elevatedOpacity: 0.08
                property real borderOpacity: 0.14
                property int borderWidth: 1
                property real hoverOpacity: 0.12
                property real pressOpacity: 0.18
                property real accentSoftOpacity: 0.20
            }

            property JsonObject geometry: JsonObject {
                property int radiusSm: 8
                property int radiusMd: 12
                property int radiusLg: 18
                property real spacingScale: 1.0
            }

            property JsonObject typography: JsonObject {
                property string fontSans: "Adwaita Sans"
                property string fontMono: "Adwaita Mono"
                property real fontScale: 1.0
            }

            property JsonObject animations: JsonObject {
                property bool enabled: true
                // "expressive" | "springy" | "snappy" | "smooth" | "instant"
                property string preset: "expressive"
                property real speedMultiplier: 1.0
                property real springStrength: 4.5
                property real springDamping: 0.34
                property bool workspacePillGlide: true
                property bool hoverScale: true
                property real hoverScaleFactor: 1.035
                property bool layoutTransitions: true
            }

            property JsonObject bar: JsonObject {
                // "islands" | "floating" | "docked"
                property string style: "islands"
                property int height: 38
                property int marginTop: 8
                property int marginHorizontal: 10
                property int islandSpacing: 8
                property int paddingHorizontal: 10

                property bool showWorkspaces: true
                property int workspaceCount: 6
                // "pills" | "numbers" | "dots" | "roman"
                property string workspaceStyle: "pills"
                property bool showEmptyWorkspaces: true
                property bool showActiveWindow: true
                property int activeWindowMaxWidth: 280

                property bool showClock: true
                property bool clock24h: true
                property bool clockShowSeconds: false
                property bool clockShowDate: true

                property bool showMedia: true
                property int mediaMaxWidth: 220

                property bool showTray: true
                property int trayIconSize: 16
                property bool showAudio: true
                property bool showSettingsButton: true
            }

            property JsonObject dashboard: JsonObject {
                property bool enabled: true
                property bool openOnHover: true
                property int hoverOpenDelay: 110
                property int hoverCloseDelay: 300
                property int width: 840
                property int height: 470
                property int topGap: 6
                property bool attachedStyle: true
                property string weatherLocation: ""
                property string weatherUnit: "C"
                property int pollIntervalMs: 1500
            }

            property JsonObject controlCenter: JsonObject {
                property int width: 400
                property int height: 660
                property int topGap: 8
            }

            property JsonObject notifications: JsonObject {
                property bool enabled: true
                property int toastWidth: 364
                property int defaultTimeoutMs: 5000
                property int maxVisibleToasts: 4
                property bool showProgressBar: true
                property int topGap: 10
            }

            property JsonObject overview: JsonObject {
                property int columns: 5
                property int rows: 2
                property real widthFraction: 0.86
                property int searchWidth: 540
                property int topGap: 18
                property real scrimOpacity: 0.24
                property bool livePreview: true
                property bool showAppIcons: true
            }

            property JsonObject powerMenu: JsonObject {
                property int tileWidth: 184
                property int tileHeight: 162
                property bool confirmDestructive: true
                property bool showClock: true
                property real scrimOpacity: 0.48
            }

            property JsonObject wallpaper: JsonObject {
                property string currentPath: ""
                property string directory: "~/Pictures/Wallpapers"
                property string schemeType: "scheme-tonal-spot"
                property int sourceColorIndex: 0
                property bool autoSyncTheme: true
                property bool crossfade: true
                property int pickerWidth: 980
                property int pickerHeight: 620
            }

            property JsonObject osd: JsonObject {
                property bool enabled: true
                property int timeoutMs: 1600
            }
        }
    }

    function applyPreset(name: string): void {
        const validPresets = ["quiet-glass", "caelestia-expressive", "macos-docked", "light-frost", "minimal-snappy"];
        if (validPresets.indexOf(name) < 0) {
            console.warn("[Config] Ignoring unknown preset:", name);
            return;
        }
        appearance.preset = name;
        appearance.useDynamicPalette = false;

        if (name === "quiet-glass") {
            appearance.darkMode = true;
            appearance.accentColor = "#7AB8FF";
            appearance.tintStrength = 0.08;
            glass.barOpacity = 0.68;
            glass.panelOpacity = 0.80;
            glass.borderOpacity = 0.14;
            glass.borderWidth = 1;
            geometry.radiusSm = 8;
            geometry.radiusMd = 12;
            geometry.radiusLg = 18;
            animations.enabled = true;
            animations.preset = "expressive";
            animations.speedMultiplier = 1.0;
            bar.style = "islands";
            bar.height = 38;
            bar.marginTop = 8;
            bar.workspaceStyle = "pills";
        } else if (name === "caelestia-expressive") {
            appearance.darkMode = true;
            appearance.accentColor = "#C6A0F6";
            appearance.tintStrength = 0.16;
            glass.barOpacity = 0.74;
            glass.panelOpacity = 0.84;
            glass.borderOpacity = 0.18;
            glass.borderWidth = 1;
            geometry.radiusSm = 10;
            geometry.radiusMd = 16;
            geometry.radiusLg = 22;
            animations.enabled = true;
            animations.preset = "springy";
            animations.speedMultiplier = 1.1;
            animations.springStrength = 4.2;
            animations.springDamping = 0.28;
            bar.style = "floating";
            bar.height = 40;
            bar.marginTop = 8;
            bar.workspaceStyle = "pills";
        } else if (name === "macos-docked") {
            appearance.darkMode = true;
            appearance.accentColor = "#60A5FA";
            appearance.tintStrength = 0.05;
            glass.barOpacity = 0.62;
            glass.panelOpacity = 0.78;
            glass.borderOpacity = 0.10;
            glass.borderWidth = 1;
            geometry.radiusSm = 6;
            geometry.radiusMd = 10;
            geometry.radiusLg = 14;
            animations.enabled = true;
            animations.preset = "smooth";
            animations.speedMultiplier = 0.9;
            bar.style = "docked";
            bar.height = 34;
            bar.marginTop = 0;
            bar.workspaceStyle = "numbers";
        } else if (name === "light-frost") {
            appearance.darkMode = false;
            appearance.accentColor = "#2563EB";
            appearance.tintStrength = 0.07;
            glass.barOpacity = 0.72;
            glass.panelOpacity = 0.84;
            glass.borderOpacity = 0.16;
            glass.borderWidth = 1;
            geometry.radiusSm = 8;
            geometry.radiusMd = 12;
            geometry.radiusLg = 18;
            animations.enabled = true;
            animations.preset = "expressive";
            animations.speedMultiplier = 1.0;
            bar.style = "islands";
            bar.height = 38;
            bar.marginTop = 8;
            bar.workspaceStyle = "pills";
        } else if (name === "minimal-snappy") {
            appearance.darkMode = true;
            appearance.accentColor = "#34D399";
            appearance.tintStrength = 0.04;
            glass.barOpacity = 0.82;
            glass.panelOpacity = 0.90;
            glass.borderOpacity = 0.12;
            glass.borderWidth = 1;
            geometry.radiusSm = 6;
            geometry.radiusMd = 8;
            geometry.radiusLg = 12;
            animations.enabled = true;
            animations.preset = "snappy";
            animations.speedMultiplier = 0.75;
            bar.style = "floating";
            bar.height = 34;
            bar.marginTop = 6;
            bar.workspaceStyle = "dots";
        }
        save();
    }

    function resetAll(): void {
        applyPreset("quiet-glass");
        appearance.useDynamicPalette = false;
        glass.elevatedOpacity = 0.08;
        glass.hoverOpacity = 0.12;
        glass.pressOpacity = 0.18;
        glass.accentSoftOpacity = 0.20;
        geometry.spacingScale = 1.0;
        typography.fontSans = "Adwaita Sans";
        typography.fontMono = "Adwaita Mono";
        typography.fontScale = 1.0;
        animations.springStrength = 4.5;
        animations.springDamping = 0.34;
        animations.workspacePillGlide = true;
        animations.hoverScale = true;
        animations.hoverScaleFactor = 1.035;
        animations.layoutTransitions = true;
        bar.marginHorizontal = 10;
        bar.islandSpacing = 8;
        bar.paddingHorizontal = 10;
        bar.showWorkspaces = true;
        bar.workspaceCount = 6;
        bar.showEmptyWorkspaces = true;
        bar.showActiveWindow = true;
        bar.activeWindowMaxWidth = 280;
        bar.showClock = true;
        bar.clock24h = true;
        bar.clockShowSeconds = false;
        bar.clockShowDate = true;
        bar.showMedia = true;
        bar.mediaMaxWidth = 220;
        bar.showTray = true;
        bar.trayIconSize = 16;
        bar.showAudio = true;
        bar.showSettingsButton = true;
        dashboard.enabled = true;
        dashboard.openOnHover = true;
        dashboard.hoverOpenDelay = 110;
        dashboard.hoverCloseDelay = 300;
        dashboard.width = 840;
        dashboard.height = 470;
        dashboard.topGap = 6;
        dashboard.attachedStyle = true;
        dashboard.weatherLocation = "";
        dashboard.weatherUnit = "C";
        dashboard.pollIntervalMs = 1500;
        controlCenter.width = 400;
        controlCenter.height = 660;
        controlCenter.topGap = 8;
        notifications.enabled = true;
        notifications.toastWidth = 364;
        notifications.defaultTimeoutMs = 5000;
        notifications.maxVisibleToasts = 4;
        notifications.showProgressBar = true;
        notifications.topGap = 10;
        overview.columns = 5;
        overview.rows = 2;
        overview.widthFraction = 0.86;
        overview.searchWidth = 540;
        overview.topGap = 18;
        overview.scrimOpacity = 0.24;
        overview.livePreview = true;
        overview.showAppIcons = true;
        powerMenu.tileWidth = 184;
        powerMenu.tileHeight = 162;
        powerMenu.confirmDestructive = true;
        powerMenu.showClock = true;
        powerMenu.scrimOpacity = 0.48;
        wallpaper.directory = "~/Pictures/Wallpapers";
        wallpaper.schemeType = "scheme-tonal-spot";
        wallpaper.sourceColorIndex = 0;
        wallpaper.autoSyncTheme = true;
        wallpaper.crossfade = true;
        wallpaper.pickerWidth = 980;
        wallpaper.pickerHeight = 620;
        osd.enabled = true;
        osd.timeoutMs = 1600;
        saveNow();
    }
}
