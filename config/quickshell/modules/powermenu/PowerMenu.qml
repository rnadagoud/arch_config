import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: powerScope

    readonly property var actions: [
        {
            id: "lock",
            label: "Lock",
            subtitle: "Secure session",
            icon: "󰌾",
            key: "L",
            tone: "accent",
            destructive: false,
            cmd: "loginctl lock-session"
        },
        {
            id: "sleep",
            label: "Sleep",
            subtitle: "Suspend to RAM",
            icon: "󰤄",
            key: "S",
            tone: "info",
            destructive: false,
            cmd: "systemctl suspend"
        },
        {
            id: "hibernate",
            label: "Hibernate",
            subtitle: "Save state to disk",
            icon: "󰋊",
            key: "H",
            tone: "accent",
            destructive: true,
            cmd: "systemctl hibernate"
        },
        {
            id: "dpms",
            label: "Monitors Off",
            subtitle: "Turn off displays",
            icon: "󰶐",
            key: "D",
            tone: "info",
            destructive: false,
            cmd: "sleep 0.35 && hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'"
        },
        {
            id: "logout",
            label: "Log Out",
            subtitle: "Exit Hyprland",
            icon: "󰍃",
            key: "E",
            tone: "warning",
            destructive: true,
            cmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"
        },
        {
            id: "reboot",
            label: "Reboot",
            subtitle: "Restart system",
            icon: "󰜉",
            key: "R",
            tone: "warning",
            destructive: true,
            cmd: "systemctl reboot"
        },
        {
            id: "uefi",
            label: "Reboot BIOS",
            subtitle: "Enter UEFI setup",
            icon: "󰍛",
            key: "U",
            tone: "warning",
            destructive: true,
            cmd: "systemctl reboot --firmware-setup"
        },
        {
            id: "poweroff",
            label: "Power Off",
            subtitle: "Shut down PC",
            icon: "󰐥",
            key: "P",
            tone: "danger",
            destructive: true,
            cmd: "systemctl poweroff"
        }
    ]

    function toneColor(tone: string): color {
        if (tone === "danger") return Theme.statusDanger;
        if (tone === "warning") return Theme.statusWarning;
        if (tone === "info") return Theme.statusInfo;
        return Theme.accent;
    }

    SystemClock {
        id: heroClock
        precision: SystemClock.Minutes
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: pmWin
            required property var modelData

            screen: modelData
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:scrim"
            WlrLayershell.keyboardFocus: isPrimaryScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            readonly property var focusedMon: HyprlandService.focusedMonitor
            readonly property bool isOpen: ShellState.powerMenuOpen
            readonly property bool isPrimaryScreen: {
                if (!isOpen)
                    return false;
                if (ShellState.powerMenuScreen)
                    return ShellState.powerMenuScreen === modelData;
                if (focusedMon && modelData && focusedMon.name === modelData.name)
                    return true;
                return Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData;
            }

            property int focusedIndex: 0
            property string armedActionId: ""

            onIsPrimaryScreenChanged: {
                if (isPrimaryScreen) {
                    focusedIndex = 0;
                    armedActionId = "";
                    Qt.callLater(function() { keyCatcher.forceActiveFocus(); });
                } else {
                    armedActionId = "";
                }
            }

            function triggerAction(actionObj: var): void {
                if (!actionObj)
                    return;
                if (actionObj.destructive && Config.powerMenu.confirmDestructive && armedActionId !== actionObj.id) {
                    armedActionId = actionObj.id;
                    confirmTimeout.restart();
                    return;
                }
                confirmTimeout.stop();
                armedActionId = "";
                ShellState.closePowerMenu();
                Quickshell.execDetached(["bash", "-c", actionObj.cmd]);
            }

            function triggerByKey(keyChar: string): void {
                const up = keyChar.toUpperCase();
                for (let i = 0; i < powerScope.actions.length; i++) {
                    if (powerScope.actions[i].key === up) {
                        focusedIndex = i;
                        triggerAction(powerScope.actions[i]);
                        return;
                    }
                }
            }

            Timer {
                id: confirmTimeout
                interval: 5000
                repeat: false
                onTriggered: pmWin.armedActionId = ""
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
                item: (pmWin.isOpen || scrimBg.opacity > 0.02) ? scrimBg : emptyMask
            }

            // Fullscreen frosted blurred scrim across every monitor
            Rectangle {
                id: scrimBg
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: pmWin.isOpen ? 1.0 : 0.0
                color: Theme.withAlpha(Theme.isDark ? Qt.color("#05070C") : Qt.color("#0D121C"), Config.powerMenu.scrimOpacity)

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.normal
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }

                // Click anywhere outside tiles to dismiss
                MouseArea {
                    anchors.fill: parent
                    enabled: pmWin.isOpen
                    onClicked: {
                        if (pmWin.armedActionId.length > 0)
                            pmWin.armedActionId = "";
                        else
                            ShellState.closePowerMenu();
                    }
                }

                // Keyboard controller on primary monitor
                Item {
                    id: keyCatcher
                    anchors.fill: parent
                    focus: pmWin.isPrimaryScreen

                    Keys.onEscapePressed: {
                        if (pmWin.armedActionId.length > 0)
                            pmWin.armedActionId = "";
                        else
                            ShellState.closePowerMenu();
                    }
                    Keys.onLeftPressed: {
                        pmWin.armedActionId = "";
                        pmWin.focusedIndex = (pmWin.focusedIndex + powerScope.actions.length - 1) % powerScope.actions.length;
                    }
                    Keys.onRightPressed: {
                        pmWin.armedActionId = "";
                        pmWin.focusedIndex = (pmWin.focusedIndex + 1) % powerScope.actions.length;
                    }
                    Keys.onUpPressed: {
                        pmWin.armedActionId = "";
                        pmWin.focusedIndex = (pmWin.focusedIndex + powerScope.actions.length - 4) % powerScope.actions.length;
                    }
                    Keys.onDownPressed: {
                        pmWin.armedActionId = "";
                        pmWin.focusedIndex = (pmWin.focusedIndex + 4) % powerScope.actions.length;
                    }
                    Keys.onReturnPressed: pmWin.triggerAction(powerScope.actions[pmWin.focusedIndex])
                    Keys.onEnterPressed: pmWin.triggerAction(powerScope.actions[pmWin.focusedIndex])
                    Keys.onPressed: function(event) {
                        if (event.text && event.text.length === 1 && /^[a-zA-Z]$/.test(event.text)) {
                            pmWin.triggerByKey(event.text);
                            event.accepted = true;
                        }
                    }
                }

                // CENTERED HERO CONTENT (Primary / Focused Monitor)
                Item {
                    id: heroStage
                    visible: pmWin.isPrimaryScreen || opacity > 0.01
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, contentCol.implicitWidth)
                    height: contentCol.implicitHeight

                    opacity: pmWin.isPrimaryScreen ? 1.0 : 0.0
                    transform: [
                        Translate {
                            y: pmWin.isPrimaryScreen ? 0 : 22
                            Behavior on y {
                                NumberAnimation {
                                    duration: Animations.expressive
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.activeCurve
                                }
                            }
                        },
                        Scale {
                            origin.x: heroStage.width / 2
                            origin.y: heroStage.height / 2
                            xScale: pmWin.isPrimaryScreen ? 1.0 : 0.92
                            yScale: pmWin.isPrimaryScreen ? 1.0 : 0.92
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

                    ColumnLayout {
                        id: contentCol
                        anchors.centerIn: parent
                        spacing: Theme.spaceXl

                        // HERO CLOCK & SESSION HEADER
                        ColumnLayout {
                            visible: Config.powerMenu.showClock
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: Qt.formatDateTime(heroClock.date, Config.bar.clock24h ? "HH:mm" : "h:mm AP")
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize(54)
                                font.weight: Font.Light
                                color: Theme.textPrimary
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: `${Qt.formatDateTime(heroClock.date, "dddd, MMMM d")}  ·  Up ${SystemMonitorService.uptimeText}`
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontTitle
                                font.weight: Font.Medium
                                color: Theme.textSecondary
                            }
                        }

                        // EXTRA-LARGE 4x2 POWER TILE GRID (Control Center Icon-Tile DNA)
                        Grid {
                            id: tileGrid
                            Layout.alignment: Qt.AlignHCenter
                            columns: 4
                            spacing: Theme.spaceLg

                            Repeater {
                                model: powerScope.actions

                                Item {
                                    id: heroTile
                                    required property var modelData
                                    required property int index

                                    readonly property color accentTone: powerScope.toneColor(modelData.tone)
                                    readonly property bool isArmed: pmWin.armedActionId === modelData.id
                                    readonly property bool isSelected: pmWin.focusedIndex === index
                                    readonly property bool isHovered: tileMouse.containsMouse
                                    readonly property bool isPressed: tileMouse.pressed
                                    readonly property bool lit: isArmed || isHovered || isSelected

                                    width: Config.powerMenu.tileWidth
                                    height: Config.powerMenu.tileHeight

                                    scale: isPressed ? 0.95
                                         : (isHovered || isArmed) ? (Animations.hoverScaleEnabled ? 1.05 : 1.0)
                                         : (isSelected ? (Animations.hoverScaleEnabled ? 1.02 : 1.0) : 1.0)

                                    Behavior on scale {
                                        NumberAnimation {
                                            duration: Animations.instant
                                            easing.type: Animations.activeEasingType
                                            easing.bezierCurve: Animations.curveOvershoot
                                        }
                                    }

                                    GlassSurface {
                                        anchors.fill: parent
                                        tier: "panel"
                                        radius: Theme.radiusLg + 4
                                        color: {
                                            if (heroTile.isArmed)
                                                return Theme.withAlpha(heroTile.accentTone, 0.34);
                                            if (heroTile.isPressed)
                                                return Theme.withAlpha(heroTile.accentTone, 0.28);
                                            if (heroTile.isHovered)
                                                return Theme.withAlpha(heroTile.accentTone, 0.20);
                                            if (heroTile.isSelected)
                                                return Theme.withAlpha(heroTile.accentTone, 0.13);
                                            return Theme.surfacePanel;
                                        }
                                        border.width: (heroTile.isArmed || heroTile.isHovered || heroTile.isSelected) ? 2 : Theme.borderWidth
                                        border.color: heroTile.isArmed ? heroTile.accentTone
                                                    : (heroTile.isHovered || heroTile.isSelected) ? Theme.withAlpha(heroTile.accentTone, 0.72)
                                                    : Theme.borderSubtle
                                    }

                                    // Top-right keyboard shortcut badge
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 12
                                        width: 24
                                        height: 24
                                        radius: 8
                                        color: heroTile.lit ? Theme.withAlpha(heroTile.accentTone, 0.25) : Theme.surfaceElevated
                                        border.width: 1
                                        border.color: heroTile.lit ? Theme.withAlpha(heroTile.accentTone, 0.55) : Theme.borderSubtle

                                        Behavior on color { ColorAnimation { duration: Animations.fast } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: heroTile.modelData.key
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontMicro
                                            font.weight: Font.Bold
                                            color: heroTile.lit ? heroTile.accentTone : Theme.textMuted
                                        }
                                    }

                                    // Huge Icon + Label + Subtitle
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: Theme.spaceMd
                                        spacing: 4

                                        Item { Layout.fillHeight: true }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: heroTile.modelData.icon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: Theme.fontSize(44)
                                            color: heroTile.lit ? heroTile.accentTone : Theme.textSecondary

                                            Behavior on color { ColorAnimation { duration: Animations.fast } }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: heroTile.isArmed ? "Confirm?" : heroTile.modelData.label
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontTitle + 1
                                            font.weight: Font.DemiBold
                                            color: heroTile.isArmed ? heroTile.accentTone : Theme.textPrimary
                                            elide: Text.ElideRight

                                            Behavior on color { ColorAnimation { duration: Animations.fast } }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignHCenter
                                            text: heroTile.isArmed ? "Click or press Enter" : heroTile.modelData.subtitle
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontCaption
                                            color: heroTile.lit ? Theme.textSecondary : Theme.textMuted
                                            elide: Text.ElideRight
                                        }

                                        Item { Layout.fillHeight: true }
                                    }

                                    MouseArea {
                                        id: tileMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: pmWin.focusedIndex = heroTile.index
                                        onClicked: pmWin.triggerAction(heroTile.modelData)
                                    }
                                }
                            }
                        }

                        // BOTTOM STATUS / CONFIRMATION / CANCEL PILL
                        GlassSurface {
                            Layout.alignment: Qt.AlignHCenter
                            tier: "panel"
                            radius: Theme.radiusFull
                            implicitWidth: footerRow.implicitWidth + Theme.spaceLg * 2
                            implicitHeight: 40
                            highlighted: pmWin.armedActionId.length > 0

                            RowLayout {
                                id: footerRow
                                anchors.centerIn: parent
                                spacing: Theme.spaceMd

                                Text {
                                    text: pmWin.armedActionId.length > 0
                                        ? "Click the highlighted tile again or press Enter to confirm"
                                        : "Press letter key or arrows + Enter  ·  Esc or click outside to cancel"
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontCaption
                                    font.weight: pmWin.armedActionId.length > 0 ? Font.DemiBold : Font.Medium
                                    color: pmWin.armedActionId.length > 0 ? Theme.accent : Theme.textSecondary
                                }

                                GlassButton {
                                    compact: true
                                    text: "Cancel"
                                    onClicked: ShellState.closePowerMenu()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
