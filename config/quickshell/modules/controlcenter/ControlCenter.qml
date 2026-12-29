import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: ccScope

    Variants {
        model: Quickshell.screens

        Scope {
            id: ccLoader
            required property var modelData

            readonly property bool wantOpen: ShellState.controlCenterOpen && ShellState.controlCenterScreen === modelData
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
                    if (!ccLoader.wantOpen)
                        ccLoader.keepAlive = false;
                }
            }

            LazyLoader {
                active: ccLoader.wantOpen || ccLoader.keepAlive

                component: PanelWindow {
                id: ccWin
                screen: ccLoader.modelData
                color: "transparent"

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "shell:panel"
                WlrLayershell.keyboardFocus: ccLoader.wantOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

                property bool revealed: false

                readonly property bool isDockedBar: Config.bar.style === "docked"
                readonly property int barBottomY: (isDockedBar ? 0 : Config.bar.marginTop) + Config.bar.height
                readonly property int sideMargin: isDockedBar ? 8 : Math.max(8, Config.bar.marginHorizontal)
                readonly property int topOffset: barBottomY + Config.controlCenter.topGap
                readonly property int drawerWidth: Math.min(screen ? (screen.width - 32) : 400, Config.controlCenter.width)
                readonly property int drawerHeight: Math.min(screen ? (screen.height - topOffset - 16) : 680, Config.controlCenter.height)

                Component.onCompleted: {
                    Qt.callLater(function() {
                        if (ccLoader.wantOpen) {
                            ccWin.revealed = true;
                            backdrop.forceActiveFocus();
                        } else {
                            ccLoader.keepAlive = false;
                        }
                    });
                }

                Connections {
                    target: ccLoader
                    function onWantOpenChanged(): void {
                        ccWin.revealed = ccLoader.wantOpen;
                        if (ccLoader.wantOpen)
                            Qt.callLater(function() { backdrop.forceActiveFocus(); });
                    }
                }

                Shortcut {
                    sequence: "Escape"
                    context: Qt.WindowShortcut
                    enabled: ccLoader.wantOpen
                    onActivated: {
                        if (ShellState.controlCenterSubPage.length > 0)
                            ShellState.controlCenterSubPage = "";
                        else
                            ShellState.closeControlCenter();
                    }
                }

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                exclusiveZone: -1

                Item {
                    id: emptyMask
                    width: 0
                    height: 0
                }

                mask: Region {
                    item: (ccLoader.wantOpen || drawerCard.opacity > 0.02) ? backdrop : emptyMask
                }

                Item {
                    id: backdrop
                    anchors.fill: parent
                    focus: ccLoader.wantOpen

                    // Click outside sidebar to dismiss cleanly
                    MouseArea {
                        anchors.fill: parent
                        enabled: ccLoader.wantOpen
                        onClicked: ShellState.closeControlCenter()
                    }

                    // Keyboard Escape: back out of picker first, then close sidebar
                    Keys.onEscapePressed: {
                        if (ShellState.controlCenterSubPage.length > 0)
                            ShellState.controlCenterSubPage = "";
                        else
                            ShellState.closeControlCenter();
                    }

                    // GPU-composited right-side frosted Control Center sidebar
                    Item {
                        id: drawerCard
                        anchors.right: parent.right
                        anchors.rightMargin: ccWin.sideMargin
                        y: ccWin.topOffset
                        width: ccWin.drawerWidth
                        height: ccWin.drawerHeight

                        opacity: ccWin.revealed ? 1.0 : 0.0

                        onOpacityChanged: {
                            if (!ccWin.revealed && opacity <= 0.01)
                                Qt.callLater(function() {
                                    if (!ccLoader.wantOpen)
                                        ccLoader.keepAlive = false;
                                });
                        }

                        transform: [
                            Translate {
                                x: ccWin.revealed ? 0 : 42
                                Behavior on x {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            },
                            Scale {
                                origin.x: drawerCard.width
                                origin.y: 0
                                xScale: ccWin.revealed ? 1.0 : 0.96
                                yScale: ccWin.revealed ? 1.0 : 0.96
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
                                duration: Animations.normal
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }

                        // Absorb clicks inside the drawer so backdrop doesn't dismiss it
                        MouseArea {
                            anchors.fill: parent
                        }

                        GlassSurface {
                            anchors.fill: parent
                            tier: "panel"
                            radius: Theme.radiusLg
                            clip: true

                            readonly property bool inSubPage: ShellState.controlCenterSubPage.length > 0

                            // =====================================================
                            // LAYER 1: MAIN CONTROL CENTER PAGE (LARGE ICON TILES)
                            // =====================================================
                            ColumnLayout {
                                id: mainPage
                                anchors.fill: parent
                                anchors.margins: Theme.spaceMd + 2
                                spacing: Theme.spaceMd

                                visible: opacity > 0.01
                                enabled: !parent.inSubPage
                                opacity: parent.inSubPage ? 0.0 : 1.0

                                transform: Translate {
                                    x: mainPage.parent.inSubPage ? -34 : 0
                                    Behavior on x {
                                        NumberAnimation {
                                            duration: Animations.normal
                                            easing.type: Animations.activeEasingType
                                            easing.bezierCurve: Animations.spatialCurve
                                        }
                                    }
                                }
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Animations.fast
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }

                                // TOP HEADER: Title + Settings + Power + Close
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceXs + 2

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Control Center"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle + 1
                                            font.weight: Font.Bold
                                            color: Theme.textPrimary
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: "Up " + SystemMonitorService.uptimeText
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontMicro
                                            color: Theme.textMuted
                                            elide: Text.ElideRight
                                        }
                                    }

                                    // Settings Icon Button
                                    GlassButton {
                                        compact: true
                                        iconText: "󰒓"
                                        onClicked: {
                                            ShellState.closeControlCenter();
                                            ShellState.openSettings(0);
                                        }
                                    }

                                    // Fullscreen Power Menu Button
                                    GlassButton {
                                        compact: true
                                        danger: true
                                        iconText: "󰐥"
                                        onClicked: ShellState.openPowerMenu(ccLoader.modelData)
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "󰅖"
                                        onClicked: ShellState.closeControlCenter()
                                    }
                                }

                                // 4x2 LARGE ICON TILE GRID (ZERO SWITCHES ON MAIN PAGE)
                                GridLayout {
                                    Layout.fillWidth: true
                                    uniformCellWidths: true
                                    columns: 4
                                    rowSpacing: Theme.spaceSm
                                    columnSpacing: Theme.spaceSm

                                    // 1. Network / Wi-Fi
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: NetworkService.connectionType === "ethernet" ? "󰈀"
                                                : NetworkService.connected ? "󰤨" : "󰤭"
                                        title: NetworkService.connectionType === "ethernet" ? "Ethernet" : "Wi-Fi"
                                        subtitle: NetworkService.connected ? NetworkService.activeName : "Offline"
                                        active: NetworkService.connected
                                        hasPicker: true
                                        clickOpensPicker: !NetworkService.hasWifiDevice || NetworkService.connectionType === "ethernet"
                                        onClicked: NetworkService.toggleWifi()
                                        onPickerRequested: ShellState.controlCenterSubPage = "network"
                                    }

                                    // 2. Bluetooth
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: BluetoothService.connectedCount > 0 ? "󰂱"
                                                : BluetoothService.powered ? "󰂯" : "󰂲"
                                        title: "Bluetooth"
                                        subtitle: BluetoothService.connectedCount > 0
                                                ? BluetoothService.connectedDeviceName
                                                : (BluetoothService.powered ? "On" : "Off")
                                        active: BluetoothService.powered
                                        hasPicker: true
                                        onClicked: BluetoothService.togglePower()
                                        onPickerRequested: ShellState.controlCenterSubPage = "bluetooth"
                                    }

                                    // 3. Audio Output Source
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: AudioService.volumeGlyph
                                        title: "Output"
                                        subtitle: AudioService.muted ? "Muted" : AudioService.activeSinkName
                                        active: AudioService.ready && !AudioService.muted
                                        alertState: AudioService.muted
                                        hasPicker: true
                                        onClicked: AudioService.toggleMute()
                                        onPickerRequested: ShellState.controlCenterSubPage = "audioOut"
                                    }

                                    // 4. Microphone Source
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: AudioService.micMuted ? "󰍭" : "󰍬"
                                        title: "Mic"
                                        subtitle: AudioService.micMuted ? "Muted" : AudioService.activeSourceName
                                        active: AudioService.micReady && !AudioService.micMuted
                                        alertState: AudioService.micReady && AudioService.micMuted
                                        hasPicker: true
                                        onClicked: AudioService.toggleMicMute()
                                        onPickerRequested: ShellState.controlCenterSubPage = "audioIn"
                                    }

                                    // 5. Do Not Disturb
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: ShellState.dnd ? "󰂛" : "󰂚"
                                        title: "DND"
                                        subtitle: ShellState.dnd ? "Silenced" : "Normal"
                                        active: ShellState.dnd
                                        onClicked: ShellState.dnd = !ShellState.dnd
                                    }

                                    // 6. Night Light (hyprsunset)
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: NightLightService.active ? "󰖔" : "󰖨"
                                        title: "Night"
                                        subtitle: NightLightService.active ? `${NightLightService.temperature}K` : "Off"
                                        active: NightLightService.active
                                        hasPicker: true
                                        onClicked: NightLightService.toggle()
                                        onPickerRequested: ShellState.controlCenterSubPage = "nightlight"
                                    }

                                    // 7. Gaming / Performance Mode
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: "󰊗"
                                        title: "Gaming"
                                        subtitle: ShellState.gamingMode ? "Active" : "Off"
                                        active: ShellState.gamingMode
                                        onClicked: ShellState.toggleGamingMode()
                                    }

                                    // 8. Capture & Utilities Picker
                                    GlassIconTile {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        Layout.preferredHeight: 84
                                        iconText: "󰄀"
                                        title: "Capture"
                                        subtitle: "Tools"
                                        active: false
                                        hasPicker: true
                                        clickOpensPicker: true
                                        onPickerRequested: ShellState.controlCenterSubPage = "utilities"
                                    }
                                }

                                // AUDIO & MIC LEVEL SLIDERS CARD (No switches, pure sliders)
                                GlassSurface {
                                    Layout.fillWidth: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    implicitHeight: slidersCol.implicitHeight + Theme.spaceMd * 2

                                    ColumnLayout {
                                        id: slidersCol
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceSm

                                        // Output Volume Row
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Text {
                                                text: AudioService.volumeGlyph
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 17
                                                color: AudioService.muted ? Theme.statusDanger : Theme.accent
                                                Layout.preferredWidth: 20
                                                horizontalAlignment: Text.AlignHCenter

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: AudioService.toggleMute()
                                                }
                                            }

                                            GlassSlider {
                                                Layout.fillWidth: true
                                                showHeader: false
                                                wheelEnabled: true
                                                from: 0; to: 150; stepSize: 2; decimals: 0
                                                value: AudioService.volumePercent
                                                onMoved: function(v) { AudioService.setVolume(v / 100.0); }
                                            }

                                            Text {
                                                text: `${AudioService.volumePercent}%`
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontCaption
                                                color: Theme.textSecondary
                                                Layout.preferredWidth: 38
                                                horizontalAlignment: Text.AlignRight
                                            }
                                        }

                                        // Mic Gain Row
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: AudioService.micReady
                                            spacing: Theme.spaceSm

                                            Text {
                                                text: AudioService.micMuted ? "󰍭" : "󰍬"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 16
                                                color: AudioService.micMuted ? Theme.statusDanger : Theme.textSecondary
                                                Layout.preferredWidth: 20
                                                horizontalAlignment: Text.AlignHCenter

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: AudioService.toggleMicMute()
                                                }
                                            }

                                            GlassSlider {
                                                Layout.fillWidth: true
                                                showHeader: false
                                                wheelEnabled: true
                                                from: 0; to: 150; stepSize: 2; decimals: 0
                                                value: AudioService.micVolumePercent
                                                onMoved: function(v) { AudioService.setMicVolume(v / 100.0); }
                                            }

                                            Text {
                                                text: `${AudioService.micVolumePercent}%`
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontCaption
                                                color: Theme.textSecondary
                                                Layout.preferredWidth: 38
                                                horizontalAlignment: Text.AlignRight
                                            }
                                        }
                                    }
                                }

                                // NOTIFICATIONS CENTER (Inline bottom panel)
                                GlassSurface {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    tier: "elevated"
                                    radius: Theme.radiusMd
                                    clip: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: Theme.spaceSm

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceSm

                                            Text {
                                                text: "NOTIFICATIONS"
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: Theme.textMuted
                                            }

                                            Rectangle {
                                                visible: NotifService.count > 0
                                                width: countLbl.implicitWidth + 10
                                                height: 18
                                                radius: 9
                                                color: Theme.accentSoft

                                                Text {
                                                    id: countLbl
                                                    anchors.centerIn: parent
                                                    text: String(NotifService.count)
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: Theme.fontMicro
                                                    font.weight: Font.Bold
                                                    color: Theme.accent
                                                }
                                            }

                                            Item { Layout.fillWidth: true }

                                            GlassButton {
                                                visible: NotifService.count > 0
                                                compact: true
                                                text: "Clear All"
                                                onClicked: NotifService.clearAll()
                                            }
                                        }

                                        // Empty state
                                        ColumnLayout {
                                            visible: NotifService.count === 0
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            spacing: 4

                                            Item { Layout.fillHeight: true }
                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: ShellState.dnd ? "󰂛" : "󰂚"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 28
                                                color: Theme.textMuted
                                                opacity: 0.65
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignHCenter
                                                text: ShellState.dnd ? "Do Not Disturb is on" : "All caught up"
                                                font.family: Theme.fontSans
                                                font.pixelSize: Theme.fontCaption
                                                color: Theme.textMuted
                                            }
                                            Item { Layout.fillHeight: true }
                                        }

                                        // Scrollable live notifications
                                        ScrollArea {
                                            id: notifScroll
                                            visible: NotifService.count > 0
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            contentWidth: width
                                            contentHeight: notifListCol.implicitHeight

                                            ColumnLayout {
                                                id: notifListCol
                                                width: notifScroll.width
                                                spacing: Theme.spaceXs + 2

                                                Repeater {
                                                    model: NotifService.list

                                                    GlassSurface {
                                                        id: nCard
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        implicitHeight: nCol.implicitHeight + Theme.spaceSm * 2
                                                        tier: "solid"
                                                        radius: Theme.radiusSm

                                                        ColumnLayout {
                                                            id: nCol
                                                            anchors.left: parent.left
                                                            anchors.right: parent.right
                                                            anchors.top: parent.top
                                                            anchors.margins: Theme.spaceSm
                                                            spacing: 2

                                                            RowLayout {
                                                                Layout.fillWidth: true
                                                                spacing: Theme.spaceXs

                                                                Text {
                                                                    text: (nCard.modelData && nCard.modelData.appName) ? nCard.modelData.appName : "Notification"
                                                                    textFormat: Text.PlainText
                                                                    font.family: Theme.fontMono
                                                                    font.pixelSize: Theme.fontMicro
                                                                    color: Theme.accent
                                                                    Layout.fillWidth: true
                                                                    Layout.minimumWidth: 0
                                                                    elide: Text.ElideRight
                                                                }

                                                                Text {
                                                                    text: "󰅖"
                                                                    font.family: Theme.fontIcon
                                                                    font.pixelSize: 13
                                                                    color: nCloseMouse.containsMouse ? Theme.statusDanger : Theme.textMuted

                                                                    MouseArea {
                                                                        id: nCloseMouse
                                                                        anchors.fill: parent
                                                                        anchors.margins: -4
                                                                        hoverEnabled: true
                                                                        cursorShape: Qt.PointingHandCursor
                                                                        onClicked: NotifService.dismiss(nCard.modelData)
                                                                    }
                                                                }
                                                            }

                                                            Text {
                                                                text: (nCard.modelData && nCard.modelData.summary) ? nCard.modelData.summary : ""
                                                                textFormat: Text.PlainText
                                                                font.family: Theme.fontSans
                                                                font.pixelSize: Theme.fontBody
                                                                font.weight: Font.DemiBold
                                                                color: Theme.textPrimary
                                                                Layout.fillWidth: true
                                                                Layout.minimumWidth: 0
                                                                elide: Text.ElideRight
                                                            }

                                                            Text {
                                                                visible: text.length > 0
                                                                text: (nCard.modelData && nCard.modelData.body) ? nCard.modelData.body : ""
                                                                textFormat: Text.PlainText
                                                                font.family: Theme.fontSans
                                                                font.pixelSize: Theme.fontCaption
                                                                color: Theme.textSecondary
                                                                Layout.fillWidth: true
                                                                Layout.minimumWidth: 0
                                                                wrapMode: Text.WordWrap
                                                                maximumLineCount: 3
                                                                elide: Text.ElideRight
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // =====================================================
                            // LAYER 2: ANIMATED PICKER SUB-PAGE (SLIDES FROM RIGHT)
                            // =====================================================
                            PickerPages {
                                id: pickerLayer
                                anchors.fill: parent
                                anchors.margins: Theme.spaceMd + 2
                                page: ShellState.controlCenterSubPage

                                visible: opacity > 0.01
                                enabled: parent.inSubPage
                                opacity: parent.inSubPage ? 1.0 : 0.0

                                transform: Translate {
                                    x: pickerLayer.parent.inSubPage ? 0 : 38
                                    Behavior on x {
                                        NumberAnimation {
                                            duration: Animations.normal
                                            easing.type: Animations.activeEasingType
                                            easing.bezierCurve: Animations.spatialCurve
                                        }
                                    }
                                }
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Animations.fast
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }

                                onBackRequested: ShellState.controlCenterSubPage = ""
                            }
                        }
                    }
                }
            }
            }
        }
    }
}
