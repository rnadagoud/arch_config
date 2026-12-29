import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: pickerScope

    readonly property var schemeOptions: [
        { id: "scheme-tonal-spot", label: "Tonal Spot" },
        { id: "scheme-expressive", label: "Expressive" },
        { id: "scheme-vibrant", label: "Vibrant" },
        { id: "scheme-content", label: "Content" },
        { id: "scheme-fidelity", label: "Fidelity" },
        { id: "scheme-neutral", label: "Neutral" },
        { id: "scheme-monochrome", label: "Mono" }
    ]

    Variants {
        model: Quickshell.screens

        Scope {
            id: pkLoader
            required property var modelData

            readonly property bool wantOpen: ShellState.wallpaperPickerOpen && ShellState.wallpaperPickerScreen === modelData
            property bool keepAlive: false

            onWantOpenChanged: {
                if (wantOpen) {
                    exitGuard.stop();
                    keepAlive = true;
                } else if (keepAlive) {
                    exitGuard.restart();
                }
            }

            Timer {
                id: exitGuard
                interval: Animations.enabled ? (Animations.expressive + 120) : 32
                repeat: false
                onTriggered: {
                    if (!pkLoader.wantOpen)
                        pkLoader.keepAlive = false;
                }
            }

            LazyLoader {
                active: pkLoader.wantOpen || pkLoader.keepAlive

                component: PanelWindow {
                id: pkWin
                screen: pkLoader.modelData
                color: "transparent"

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "shell:panel"
                WlrLayershell.keyboardFocus: pkLoader.wantOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                property bool revealed: false
                property string filterText: ""

                readonly property var filteredWallpapers: {
                    const all = WallpaperService.wallpapers;
                    const q = filterText.trim().toLowerCase();
                    if (!q)
                        return all;
                    const out = [];
                    for (let i = 0; i < all.length; i++) {
                        if (all[i].name.toLowerCase().indexOf(q) >= 0 || all[i].folder.toLowerCase().indexOf(q) >= 0)
                            out.push(all[i]);
                    }
                    return out;
                }

                Component.onCompleted: {
                    Qt.callLater(function() {
                        if (pkLoader.wantOpen) {
                            pkWin.revealed = true;
                            keyHost.forceActiveFocus();
                        } else {
                            pkLoader.keepAlive = false;
                        }
                    });
                }

                Connections {
                    target: pkLoader
                    function onWantOpenChanged(): void {
                        pkWin.revealed = pkLoader.wantOpen;
                        if (pkLoader.wantOpen)
                            Qt.callLater(function() { keyHost.forceActiveFocus(); });
                    }
                }

                Shortcut {
                    sequence: "Escape"
                    context: Qt.WindowShortcut
                    enabled: pkLoader.wantOpen
                    onActivated: ShellState.closeWallpaperPicker()
                }

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                exclusiveZone: -1

                Rectangle {
                    id: scrimWrap
                    anchors.fill: parent
                    opacity: pkWin.revealed ? 1.0 : 0.0
                    color: Theme.withAlpha(Theme.isDark ? Qt.color("#05070B") : Qt.color("#0B0E16"), 0.30)

                    onOpacityChanged: {
                        if (!pkWin.revealed && opacity <= 0.01)
                            Qt.callLater(function() {
                                if (!pkLoader.wantOpen)
                                    pkLoader.keepAlive = false;
                            });
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.activeCurve
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: pkLoader.wantOpen
                        onClicked: ShellState.closeWallpaperPicker()
                    }

                    Item {
                        id: keyHost
                        anchors.fill: parent
                        focus: pkLoader.wantOpen
                        Keys.onEscapePressed: ShellState.closeWallpaperPicker()
                    }

                    // Centered Frosted Gallery Modal
                    Item {
                        id: modalCard
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 48, Config.wallpaper.pickerWidth)
                        height: Math.min(parent.height - 88, Config.wallpaper.pickerHeight)

                        opacity: pkWin.revealed ? 1.0 : 0.0
                        transform: [
                            Translate {
                                y: pkWin.revealed ? 0 : 18
                                Behavior on y {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            },
                            Scale {
                                origin.x: modalCard.width / 2
                                origin.y: modalCard.height / 2
                                xScale: pkWin.revealed ? 1.0 : 0.94
                                yScale: pkWin.revealed ? 1.0 : 0.94
                                Behavior on xScale {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                                Behavior on yScale {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            }
                        ]

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Animations.fast
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }

                        // Absorb clicks inside modal
                        MouseArea { anchors.fill: parent }

                        GlassSurface {
                            anchors.fill: parent
                            tier: "panel"
                            radius: Theme.radiusLg
                            clip: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.spaceLg
                                spacing: Theme.spaceMd

                                // ROW 1: HEADER + FILTER + QUICK ACTIONS
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceSm

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 1

                                        Text {
                                            text: "Wallpaper & Matugen Studio"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle + 2
                                            font.weight: Font.Bold
                                            color: Theme.textPrimary
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: WallpaperService.lastError.length > 0 ? WallpaperService.lastError
                                                : WallpaperService.statusMessage.length > 0 ? WallpaperService.statusMessage
                                                : `${pkWin.filteredWallpapers.length} wallpaper${pkWin.filteredWallpapers.length === 1 ? "" : "s"}  ·  Syncs Shell, Hyprland, GTK, Qt & Kitty`
                                            textFormat: Text.PlainText
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontMicro
                                            color: WallpaperService.lastError.length > 0 ? Theme.statusDanger
                                                 : WallpaperService.syncingTheme || WallpaperService.statusMessage.length > 0 ? Theme.accent
                                                 : Theme.textMuted
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                    }

                                    GlassTextField {
                                        id: filterField
                                        Layout.preferredWidth: 210
                                        placeholder: "Filter wallpapers..."
                                        onEdited: function(v) { pkWin.filterText = v; }
                                        onCleared: pkWin.filterText = ""
                                        onEscapePressed: ShellState.closeWallpaperPicker()
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "󰒟"
                                        text: "Random"
                                        enabled: WallpaperService.wallpapers.length > 0
                                        onClicked: WallpaperService.applyRandom()
                                    }

                                    GlassButton {
                                        compact: true
                                        active: Config.appearance.darkMode
                                        iconText: "󰔎"
                                        text: Config.appearance.darkMode ? "Dark" : "Light"
                                        onClicked: {
                                            Config.appearance.darkMode = !Config.appearance.darkMode;
                                            Config.save();
                                        }
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "󰑐"
                                        onClicked: WallpaperService.scanDirectory()
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "󰅖"
                                        onClicked: ShellState.closeWallpaperPicker()
                                    }
                                }

                                // ROW 2: MATUGEN SCHEME + SOURCE COLOR INDEX + LIVE SWATCHES + FOLDER PATH
                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: matugenBar.implicitHeight + Theme.spaceSm * 2

                                    ColumnLayout {
                                        id: matugenBar
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceSm + 2
                                        spacing: Theme.spaceSm

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceXs + 2

                                            Text {
                                                text: "SCHEME"
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: Theme.textMuted
                                            }

                                            Repeater {
                                                model: pickerScope.schemeOptions

                                                GlassButton {
                                                    required property var modelData
                                                    compact: true
                                                    text: modelData.label
                                                    active: Config.wallpaper.schemeType === modelData.id
                                                    onClicked: {
                                                        Config.wallpaper.schemeType = modelData.id;
                                                        Config.save();
                                                    }
                                                }
                                            }

                                            Item { Layout.fillWidth: true }

                                            // Seed Color Index (0..3)
                                            Text {
                                                text: "SEED"
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: Theme.textMuted
                                            }

                                            Repeater {
                                                model: [0, 1, 2, 3]

                                                GlassButton {
                                                    required property int modelData
                                                    compact: true
                                                    text: String(modelData)
                                                    active: Config.wallpaper.sourceColorIndex === modelData
                                                    onClicked: {
                                                        Config.wallpaper.sourceColorIndex = modelData;
                                                        Config.save();
                                                    }
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Text {
                                                text: "FOLDER"
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: Theme.textMuted
                                            }

                                            GlassTextField {
                                                id: dirField
                                                Layout.fillWidth: true
                                                monospace: true
                                                text: Config.wallpaper.directory
                                                placeholder: "~/Pictures/Wallpapers"
                                                onSubmitted: function(v) {
                                                    const clean = v.trim();
                                                    if (clean.length > 0 && clean !== Config.wallpaper.directory) {
                                                        Config.wallpaper.directory = clean;
                                                        Config.save();
                                                    }
                                                }
                                                onEditingFinished: function(v) {
                                                    const clean = v.trim();
                                                    if (clean.length > 0 && clean !== Config.wallpaper.directory) {
                                                        Config.wallpaper.directory = clean;
                                                        Config.save();
                                                    }
                                                }
                                                onEscapePressed: ShellState.closeWallpaperPicker()
                                            }

                                            GlassButton {
                                                compact: true
                                                iconText: "󰉋"
                                                text: "Open"
                                                onClicked: WallpaperService.openWallpaperFolder()
                                            }

                                            GlassButton {
                                                compact: true
                                                active: Config.wallpaper.autoSyncTheme
                                                iconText: "󰏘"
                                                text: Config.wallpaper.autoSyncTheme ? "Auto-Sync On" : "Auto-Sync Off"
                                                onClicked: {
                                                    Config.wallpaper.autoSyncTheme = !Config.wallpaper.autoSyncTheme;
                                                    Config.save();
                                                }
                                            }

                                            // Live Extracted Palette Swatches
                                            Row {
                                                visible: Theme.dynamicSwatches.length > 0
                                                spacing: 4

                                                Repeater {
                                                    model: Theme.dynamicSwatches

                                                    Rectangle {
                                                        required property string modelData
                                                        width: 16
                                                        height: 16
                                                        radius: 8
                                                        color: Theme.safeColor(modelData, "#7AB8FF")
                                                        border.width: 1
                                                        border.color: Theme.borderStrong
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // ROW 3: 16:9 THUMBNAIL GALLERY GRID (or helpful Empty State)
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    // Empty state
                                    ColumnLayout {
                                        visible: pkWin.filteredWallpapers.length === 0
                                        anchors.centerIn: parent
                                        spacing: Theme.spaceSm
                                        width: Math.min(parent.width - 40, 440)

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "󰸉"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 48
                                            color: Theme.textMuted
                                            opacity: 0.7
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: pkWin.filterText.length > 0
                                                ? "No wallpapers match that filter"
                                                : "No wallpapers found in folder"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle
                                            font.weight: Font.DemiBold
                                            color: Theme.textPrimary
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: `Drop .png, .jpg, or .webp images into\n${WallpaperService.resolvedDirectory}`
                                            textFormat: Text.PlainText
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.textSecondary
                                            wrapMode: Text.WordWrap
                                        }

                                        RowLayout {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.topMargin: Theme.spaceSm
                                            spacing: Theme.spaceSm

                                            GlassButton {
                                                primary: true
                                                iconText: "󰉋"
                                                text: "Open Wallpapers Folder"
                                                onClicked: WallpaperService.openWallpaperFolder()
                                            }

                                            GlassButton {
                                                iconText: "󰑐"
                                                text: "Rescan"
                                                onClicked: WallpaperService.scanDirectory()
                                            }
                                        }
                                    }

                                    // Responsive 4-column 16:9 GridView
                                    GridView {
                                        id: thumbGrid
                                        visible: pkWin.filteredWallpapers.length > 0
                                        anchors.fill: parent
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds

                                        readonly property int cols: Math.max(2, Math.floor(width / 220))
                                        cellWidth: Math.floor(width / cols)
                                        cellHeight: Math.round((cellWidth - 10) * 9 / 16) + 12

                                        model: pkWin.filteredWallpapers

                                        delegate: Item {
                                            id: wpCard
                                            required property var modelData
                                            readonly property bool isActive: WallpaperService.currentPath === modelData.path
                                            readonly property bool isHovered: cardMouse.containsMouse

                                            width: thumbGrid.cellWidth
                                            height: thumbGrid.cellHeight

                                            Item {
                                                anchors.fill: parent
                                                anchors.margins: 5

                                                scale: cardMouse.pressed ? 0.97
                                                     : wpCard.isHovered ? (Animations.hoverScaleEnabled ? 1.03 : 1.0)
                                                     : 1.0

                                                Behavior on scale {
                                                    NumberAnimation {
                                                        duration: Animations.instant
                                                        easing.type: Animations.activeEasingType
                                                        easing.bezierCurve: Animations.curveOvershoot
                                                    }
                                                }

                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: Theme.radiusMd
                                                    color: Theme.surfaceElevated
                                                    border.width: wpCard.isActive ? 2 : Theme.borderWidth
                                                    border.color: wpCard.isActive ? Theme.accent
                                                                : wpCard.isHovered ? Theme.accentBorder
                                                                : Theme.borderSubtle
                                                    clip: true

                                                    Behavior on border.color { ColorAnimation { duration: Animations.instant } }

                                                    Image {
                                                        anchors.fill: parent
                                                        source: WallpaperService.toFileUrl(wpCard.modelData.path)
                                                        asynchronous: true
                                                        sourceSize: Qt.size(360, 204)
                                                        fillMode: Image.PreserveAspectCrop
                                                        smooth: true
                                                    }

                                                    // Active checkmark badge
                                                    Rectangle {
                                                        visible: wpCard.isActive
                                                        anchors.top: parent.top
                                                        anchors.right: parent.right
                                                        anchors.margins: 8
                                                        width: 24
                                                        height: 24
                                                        radius: 12
                                                        color: Theme.accent

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "󰄬"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 14
                                                            color: Theme.textOnAccent
                                                        }
                                                    }

                                                    // Bottom translucent filename scrim
                                                    Rectangle {
                                                        anchors.left: parent.left
                                                        anchors.right: parent.right
                                                        anchors.bottom: parent.bottom
                                                        height: 26
                                                        color: Qt.rgba(0.04, 0.05, 0.08, wpCard.isHovered || wpCard.isActive ? 0.78 : 0.55)

                                                        Behavior on color { ColorAnimation { duration: Animations.instant } }

                                                        Text {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 8
                                                            anchors.rightMargin: 8
                                                            verticalAlignment: Text.AlignVCenter
                                                            text: wpCard.modelData.name
                                                            textFormat: Text.PlainText
                                                            font.family: Theme.fontSans
                                                            font.pixelSize: Theme.fontMicro
                                                            font.weight: wpCard.isActive ? Font.Bold : Font.Medium
                                                            color: "#F3F6FC"
                                                            elide: Text.ElideRight
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: cardMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: WallpaperService.applyWallpaper(wpCard.modelData.path)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
