//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "config"
import "theme"
import "services"
import "modules/bar"
import "modules/dashboard"
import "modules/controlcenter"
import "modules/notifications"
import "modules/overview"
import "modules/powermenu"
import "modules/wallpaper"
import "modules/osd"
import "modules/clipboard"
import "modules/settings"

ShellRoot {
    id: root

    // Core Active Modules
    WallpaperLayer {}
    TopBar {}
    DashboardOverlay {}
    ControlCenter {}
    OverviewLauncher {}
    PowerMenu {}
    WallpaperPicker {}
    ClipboardPopup {}
    NotificationToasts {}
    OsdOverlay {}
    SettingsWindow {}

    // Primary IPC Router (`qs ipc call shell <method>`)
    IpcHandler {
        target: "shell"

        function ping(): string {
            return "alive";
        }

        function toggleBar(): void {
            ShellState.toggleBar();
        }

        function toggleDashboard(): void {
            ShellState.toggleDashboardPin(null);
        }

        function openDashboard(tabIndex: int): void {
            ShellState.openDashboard(Math.max(0, Math.min(4, tabIndex)), null);
        }

        function closeDashboard(): void {
            ShellState.closeDashboard();
        }

        function toggleControlCenter(): void {
            ShellState.toggleControlCenter(null);
        }

        function openControlCenter(subPage: string): void {
            ShellState.openControlCenter(null, subPage);
        }

        function toggleOverview(): void {
            ShellState.toggleOverview(null);
        }

        function openOverview(): void {
            ShellState.openOverview(null);
        }

        function closeOverview(): void {
            ShellState.closeOverview();
        }

        function togglePowerMenu(): void {
            ShellState.togglePowerMenu(null);
        }

        function openPowerMenu(): void {
            ShellState.openPowerMenu(null);
        }

        function closePowerMenu(): void {
            ShellState.closePowerMenu();
        }

        function toggleWallpaperPicker(): void {
            ShellState.toggleWallpaperPicker(null);
        }

        function randomWallpaper(): void {
            WallpaperService.applyRandom();
        }

        function setWallpaper(path: string): void {
            WallpaperService.applyWallpaper(path);
        }

        function resyncTheme(): void {
            WallpaperService.resyncTheme();
        }

        function toggleClipboard(): void {
            ShellState.toggleClipboard(null);
        }

        function toggleSettings(): void {
            ShellState.toggleSettings();
        }

        function openSettings(tabIndex: int): void {
            ShellState.openSettings(Math.max(0, Math.min(5, tabIndex)));
        }

        function setPreset(name: string): void {
            Config.applyPreset(name);
        }

        function toggleDarkMode(): void {
            Config.appearance.darkMode = !Config.appearance.darkMode;
            Config.save();
        }
    }

    // GlobalShortcut hooks
    GlobalShortcut {
        name: "barToggle"
        description: "Toggle top bar visibility"
        onPressed: ShellState.toggleBar()
    }

    GlobalShortcut {
        name: "dashboardToggle"
        description: "Toggle clock overview hub"
        onPressed: ShellState.toggleDashboardPin(null)
    }

    GlobalShortcut {
        name: "sidebarRightToggle"
        description: "Toggle right control center sidebar"
        onPressed: ShellState.toggleControlCenter(null)
    }

    GlobalShortcut {
        name: "overviewWorkspacesToggle"
        description: "Toggle app launcher and live workspace overview"
        onPressed: ShellState.toggleOverview(null)
    }

    GlobalShortcut {
        name: "sessionToggle"
        description: "Toggle fullscreen power and session menu"
        onPressed: ShellState.togglePowerMenu(null)
    }

    GlobalShortcut {
        name: "wallpaperSelectorToggle"
        description: "Toggle wallpaper picker and matugen theme studio"
        onPressed: ShellState.toggleWallpaperPicker(null)
    }

    GlobalShortcut {
        name: "wallpaperSelectorRandom"
        description: "Pick random wallpaper and sync matugen theme"
        onPressed: WallpaperService.applyRandom()
    }

    GlobalShortcut {
        name: "overviewClipboardToggle"
        description: "Toggle clipboard history popup"
        onPressed: ShellState.toggleClipboard(null)
    }

    GlobalShortcut {
        name: "settingsToggle"
        description: "Toggle shell settings window"
        onPressed: ShellState.toggleSettings()
    }
}
