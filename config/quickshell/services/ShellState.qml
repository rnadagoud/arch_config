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

    // Mutual-exclusion slot for future overlays ("launcher", "controlCenter", "notifCenter", "overview", "powerMenu", "")
    property string activeOverlay: ""
    property bool dnd: false
    property bool gamingMode: false

    Timer {
        id: hoverOpenTimer
        interval: Math.max(20, Config.dashboard.hoverOpenDelay)
        repeat: false
        onTriggered: {
            if (state.clockHovered && Config.dashboard.enabled && Config.dashboard.openOnHover) {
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
                state.dashboardOpen = false;
            }
        }
    }

    function setClockHover(hovered: bool, screen: var): void {
        clockHovered = hovered;
        if (hovered) {
            hoverCloseTimer.stop();
            if (screen)
                dashboardScreen = screen;
            if (!dashboardOpen && Config.dashboard.enabled && Config.dashboard.openOnHover) {
                hoverOpenTimer.restart();
            }
        } else {
            hoverOpenTimer.stop();
            if (!dashboardHovered && !dashboardPinned)
                hoverCloseTimer.restart();
        }
    }

    function setDashboardHover(hovered: bool): void {
        dashboardHovered = hovered;
        if (hovered) {
            hoverCloseTimer.stop();
        } else if (!clockHovered && !dashboardPinned) {
            hoverCloseTimer.restart();
        }
    }

    function toggleDashboardPin(screen: var): void {
        if (screen)
            dashboardScreen = screen;
        if (dashboardOpen && dashboardPinned) {
            dashboardPinned = false;
            dashboardOpen = false;
        } else {
            dashboardOpen = true;
            dashboardPinned = true;
            hoverCloseTimer.stop();
            hoverOpenTimer.stop();
        }
    }

    function openDashboard(tabIndex: int, screen: var): void {
        if (tabIndex >= 0)
            dashboardTab = tabIndex;
        if (screen)
            dashboardScreen = screen;
        dashboardOpen = true;
        dashboardPinned = true;
        hoverCloseTimer.stop();
    }

    function closeDashboard(): void {
        dashboardPinned = false;
        dashboardOpen = false;
        hoverOpenTimer.stop();
        hoverCloseTimer.stop();
    }

    function toggleControlCenter(screen: var): void {
        if (screen)
            controlCenterScreen = screen;
        if (controlCenterOpen) {
            closeControlCenter();
        } else {
            closeDashboard();
            controlCenterSubPage = "";
            controlCenterOpen = true;
        }
    }

    function openControlCenter(screen: var, subPage: string): void {
        if (screen)
            controlCenterScreen = screen;
        closeDashboard();
        controlCenterSubPage = subPage || "";
        controlCenterOpen = true;
    }

    function closeControlCenter(): void {
        controlCenterOpen = false;
        controlCenterSubPage = "";
    }

    function toggleOverview(screen: var): void {
        if (screen)
            overviewScreen = screen;
        if (overviewOpen) {
            closeOverview();
        } else {
            closeDashboard();
            closeControlCenter();
            HyprlandService.refreshOverviewGeometry();
            overviewOpen = true;
        }
    }

    function openOverview(screen: var): void {
        if (screen)
            overviewScreen = screen;
        closeDashboard();
        closeControlCenter();
        HyprlandService.refreshOverviewGeometry();
        overviewOpen = true;
    }

    function closeOverview(): void {
        overviewOpen = false;
    }

    function togglePowerMenu(screen: var): void {
        if (screen)
            powerMenuScreen = screen;
        if (powerMenuOpen) {
            closePowerMenu();
        } else {
            closeDashboard();
            closeControlCenter();
            closeOverview();
            powerMenuOpen = true;
        }
    }

    function openPowerMenu(screen: var): void {
        if (screen)
            powerMenuScreen = screen;
        closeDashboard();
        closeControlCenter();
        closeOverview();
        powerMenuOpen = true;
    }

    function closePowerMenu(): void {
        powerMenuOpen = false;
    }

    function toggleWallpaperPicker(screen: var): void {
        if (screen)
            wallpaperPickerScreen = screen;
        if (wallpaperPickerOpen) {
            closeWallpaperPicker();
        } else {
            closeDashboard();
            closeControlCenter();
            closeOverview();
            closePowerMenu();
            WallpaperService.scanDirectory();
            wallpaperPickerOpen = true;
        }
    }

    function openWallpaperPicker(screen: var): void {
        if (screen)
            wallpaperPickerScreen = screen;
        closeDashboard();
        closeControlCenter();
        closeOverview();
        closePowerMenu();
        WallpaperService.scanDirectory();
        wallpaperPickerOpen = true;
    }

    function closeWallpaperPicker(): void {
        wallpaperPickerOpen = false;
    }

    function toggleClipboard(screen: var): void {
        if (screen)
            clipboardScreen = screen;
        if (clipboardOpen) {
            closeClipboard();
        } else {
            closeDashboard();
            closeControlCenter();
            closeOverview();
            closePowerMenu();
            closeWallpaperPicker();
            clipboardOpen = true;
        }
    }

    function closeClipboard(): void {
        clipboardOpen = false;
    }

    function toggleBar(): void {
        barVisible = !barVisible;
        if (!barVisible) {
            closeDashboard();
            closeControlCenter();
            closeOverview();
            closePowerMenu();
            closeWallpaperPicker();
            closeClipboard();
        }
    }

    function toggleSettings(): void {
        settingsOpen = !settingsOpen;
    }

    function openSettings(tabIndex: int): void {
        if (tabIndex >= 0)
            settingsTab = tabIndex;
        settingsOpen = true;
    }

    function toggleOverlay(name: string): void {
        activeOverlay = (activeOverlay === name) ? "" : name;
    }

    function closeOverlays(): void {
        activeOverlay = "";
        closeDashboard();
        closeControlCenter();
        closeOverview();
        closePowerMenu();
        closeWallpaperPicker();
        closeClipboard();
    }
}
