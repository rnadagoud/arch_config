pragma Singleton

import QtQuick
import Quickshell
import "../config"

Singleton {
    id: state

    property bool barVisible: true
    property bool settingsOpen: false
    property int settingsTab: 0

    // Clock-attached Overview Dashboard state
    property bool dashboardOpen: false
    property bool dashboardPinned: false
    property int dashboardTab: 0
    property var dashboardScreen: null
    property bool clockHovered: false
    property bool dashboardHovered: false

    // Right-side Control Center Drawer state
    property bool controlCenterOpen: false
    property var controlCenterScreen: null
    // "" | "network" | "bluetooth" | "audioOut" | "audioIn" | "nightlight" | "utilities"
    property string controlCenterSubPage: ""

    // Unified App Launcher + Live Workspace Overview state
    property bool overviewOpen: false
    property var overviewScreen: null

    // Fullscreen Power & Session Menu state
    property bool powerMenuOpen: false
    property var powerMenuScreen: null

    // Wallpaper Picker & Theme Studio state
    property bool wallpaperPickerOpen: false
    property var wallpaperPickerScreen: null

    // Clipboard History popup state
    property bool clipboardOpen: false
    property var clipboardScreen: null

    // Mutual-exclusion slot & global desktop modes
    property string activeOverlay: ""
    property bool dnd: false
    property bool gamingMode: false
    property bool _preGamingDnd: false

    readonly property bool anyModalOpen: controlCenterOpen
        || overviewOpen
        || powerMenuOpen
        || wallpaperPickerOpen
        || clipboardOpen

    function resolveTargetScreen(explicitScreen: var): var {
        if (explicitScreen)
            return explicitScreen;
        const focused = HyprlandService.focusedMonitor;
        if (focused && focused.name) {
            const list = Quickshell.screens;
            for (let i = 0; i < list.length; i++) {
                if (list[i] && list[i].name === focused.name)
                    return list[i];
            }
        }
        return Quickshell.screens.length > 0 ? Quickshell.screens[0] : null;
    }

    function closeAllOverlays(exceptName: string): void {
        if (exceptName !== "dashboard")
            closeDashboard();
        if (exceptName !== "controlCenter")
            closeControlCenter();
        if (exceptName !== "overview")
            closeOverview();
        if (exceptName !== "powerMenu")
            closePowerMenu();
        if (exceptName !== "wallpaperPicker")
            closeWallpaperPicker();
        if (exceptName !== "clipboard")
            closeClipboard();
        if (exceptName === "")
            activeOverlay = "";
    }

    Timer {
        id: hoverOpenTimer
        interval: Math.max(20, Config.dashboard.hoverOpenDelay)
        repeat: false
        onTriggered: {
            if (state.clockHovered
                && Config.dashboard.enabled
                && Config.dashboard.openOnHover
                && !state.anyModalOpen) {
                state.dashboardScreen = state.resolveTargetScreen(state.dashboardScreen);
                state.closeAllOverlays("dashboard");
                state.dashboardOpen = true;
            }
        }
    }

    Timer {
        id: hoverCloseTimer
        interval: Math.max(80, Config.dashboard.hoverCloseDelay)
        repeat: false
        onTriggered: {
            if (!state.clockHovered && !state.dashboardHovered && !state.dashboardPinned) {
                state.closeDashboard();
            }
        }
    }

    function setClockHover(hovered: bool, screen: var): void {
        clockHovered = hovered;
        if (hovered) {
            hoverCloseTimer.stop();
            // Do not teleport an already-pinned dashboard to the other monitor on hover
            if (!dashboardPinned && !dashboardOpen && screen)
                dashboardScreen = screen;
            if (!dashboardOpen && !anyModalOpen && Config.dashboard.enabled && Config.dashboard.openOnHover) {
                hoverOpenTimer.restart();
            }
        } else {
            hoverOpenTimer.stop();
            if (!dashboardHovered && !dashboardPinned)
                hoverCloseTimer.restart();
        }
    }

    function setDashboardHover(hovered: bool): void {
        if (!dashboardOpen) {
            dashboardHovered = false;
            return;
        }
        dashboardHovered = hovered;
        if (hovered) {
            hoverCloseTimer.stop();
        } else if (!clockHovered && !dashboardPinned) {
            hoverCloseTimer.restart();
        }
    }

    function toggleDashboardPin(screen: var): void {
        if (!Config.dashboard.enabled)
            return;
        if (dashboardOpen && dashboardPinned) {
            closeDashboard();
        } else {
            closeAllOverlays("dashboard");
            dashboardScreen = resolveTargetScreen(screen || dashboardScreen);
            dashboardOpen = true;
            dashboardPinned = true;
            hoverCloseTimer.stop();
            hoverOpenTimer.stop();
        }
    }

    function openDashboard(tabIndex: int, screen: var): void {
        if (!Config.dashboard.enabled)
            return;
        if (tabIndex >= 0)
            dashboardTab = Math.max(0, Math.min(4, tabIndex));
        closeAllOverlays("dashboard");
        dashboardScreen = resolveTargetScreen(screen);
        dashboardOpen = true;
        dashboardPinned = true;
        hoverCloseTimer.stop();
        hoverOpenTimer.stop();
    }

    function closeDashboard(): void {
        if (dashboardOpen)
            ScratchpadService.flush();
        dashboardPinned = false;
        dashboardOpen = false;
        dashboardHovered = false;
        dashboardScreen = null;
        hoverOpenTimer.stop();
        hoverCloseTimer.stop();
    }

    function toggleControlCenter(screen: var): void {
        if (controlCenterOpen) {
            closeControlCenter();
        } else {
            openControlCenter(screen, "");
        }
    }

    function openControlCenter(screen: var, subPage: string): void {
        closeAllOverlays("controlCenter");
        controlCenterScreen = resolveTargetScreen(screen);
        controlCenterSubPage = subPage || "";
        SystemMonitorService.refreshUptime();
        controlCenterOpen = true;
    }

    function closeControlCenter(): void {
        controlCenterOpen = false;
        controlCenterSubPage = "";
        controlCenterScreen = null;
        NetworkService.stopScan();
        BluetoothService.stopScan();
    }

    function toggleOverview(screen: var): void {
        if (overviewOpen) {
            closeOverview();
        } else {
            openOverview(screen);
        }
    }

    function openOverview(screen: var): void {
        closeAllOverlays("overview");
        overviewScreen = resolveTargetScreen(screen);
        HyprlandService.refreshOverviewGeometry();
        overviewOpen = true;
    }

    function closeOverview(): void {
        overviewOpen = false;
        overviewScreen = null;
        overviewCleanupTimer.restart();
    }

    // Release ScreencopyView toplevel handles cleanly after exit animation finishes
    Timer {
        id: overviewCleanupTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (!state.overviewOpen)
                HyprlandService.clearOverviewGeometry();
        }
    }

    function togglePowerMenu(screen: var): void {
        if (powerMenuOpen) {
            closePowerMenu();
        } else {
            openPowerMenu(screen);
        }
    }

    function openPowerMenu(screen: var): void {
        closeAllOverlays("powerMenu");
        powerMenuScreen = resolveTargetScreen(screen);
        SystemMonitorService.refreshUptime();
        powerMenuOpen = true;
    }

    function closePowerMenu(): void {
        powerMenuOpen = false;
        powerMenuScreen = null;
    }

    function toggleWallpaperPicker(screen: var): void {
        if (wallpaperPickerOpen) {
            closeWallpaperPicker();
        } else {
            openWallpaperPicker(screen);
        }
    }

    function openWallpaperPicker(screen: var): void {
        closeAllOverlays("wallpaperPicker");
        wallpaperPickerScreen = resolveTargetScreen(screen);
        WallpaperService.scanDirectory();
        wallpaperPickerOpen = true;
    }

    function closeWallpaperPicker(): void {
        wallpaperPickerOpen = false;
        wallpaperPickerScreen = null;
    }

    function toggleClipboard(screen: var): void {
        if (clipboardOpen) {
            closeClipboard();
        } else {
            closeAllOverlays("clipboard");
            clipboardScreen = resolveTargetScreen(screen);
            clipboardOpen = true;
        }
    }

    function closeClipboard(): void {
        clipboardOpen = false;
        clipboardScreen = null;
    }

    function toggleBar(): void {
        barVisible = !barVisible;
        if (!barVisible)
            closeAllOverlays("");
    }

    function toggleSettings(): void {
        settingsOpen = !settingsOpen;
    }

    function openSettings(tabIndex: int): void {
        if (tabIndex >= 0)
            settingsTab = Math.max(0, Math.min(5, tabIndex));
        settingsOpen = true;
    }

    function toggleGamingMode(): void {
        if (!gamingMode) {
            _preGamingDnd = dnd;
            gamingMode = true;
            Config.animationsSuppressed = true;
            dnd = true;
        } else {
            gamingMode = false;
            Config.animationsSuppressed = false;
            dnd = _preGamingDnd;
        }
    }

    function toggleOverlay(name: string): void {
        activeOverlay = (activeOverlay === name) ? "" : name;
    }

    function closeOverlays(): void {
        closeAllOverlays("");
    }
}
