import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: toastScope

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: toastWin
            required property var modelData

            screen: modelData
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:osd"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property var focusedMon: HyprlandService.focusedMonitor
            readonly property bool isTargetScreen: {
                if (focusedMon && modelData && focusedMon.name === modelData.name)
                    return true;
                if (!focusedMon && Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData)
                    return true;
                return false;
            }
            readonly property bool hasToasts: isTargetScreen && NotifService.activeToasts.length > 0
            readonly property bool isDockedBar: Config.bar.style === "docked"
            readonly property int barBottomY: (isDockedBar ? 0 : Config.bar.marginTop) + Config.bar.height
            readonly property int sideMargin: isDockedBar ? 12 : Math.max(10, Config.bar.marginHorizontal)
            readonly property int topY: barBottomY + Config.notifications.topGap

            anchors {
                top: true
                right: true
                bottom: true
            }

            implicitWidth: Config.notifications.toastWidth + sideMargin + 16
            exclusiveZone: -1

            Item {
                id: emptyMask
                width: 0
                height: 0
            }

            mask: Region {
                item: toastWin.hasToasts ? toastColumn : emptyMask
            }

            Column {
                id: toastColumn
                anchors.right: parent.right
                anchors.rightMargin: toastWin.sideMargin
                y: toastWin.topY
                width: Config.notifications.toastWidth
                spacing: Theme.spaceSm

                move: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: Animations.normal
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.spatialCurve
                    }
                }

                Repeater {
                    model: toastWin.isTargetScreen ? NotifService.activeToasts : []

                    Item {
                        id: toastSlot
                        required property var modelData

                        readonly property var notif: modelData.notif
                        readonly property int timeoutMs: modelData.timeoutMs
                        readonly property bool isCritical: notif && notif.urgency === NotificationUrgency.Critical
                        readonly property bool isHovered: cardMouse.containsMouse

                        width: toastColumn.width
                        height: cardBody.implicitHeight

                        // Expressive slide-in entrance on creation
                        property bool entered: false
                        Component.onCompleted: entered = true

                        opacity: entered ? 1.0 : 0.0
                        transform: Translate {
                            x: toastSlot.entered ? 0 : 48
                            Behavior on x {
                                NumberAnimation {
                                    duration: Animations.expressive
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.activeCurve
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

                        // Pause-on-hover remaining progress bar & timeout
                        property real remainingFrac: 1.0

                        Timer {
                            id: tickTimer
                            interval: 40
                            repeat: true
                            running: toastSlot.timeoutMs > 0 && !toastSlot.isHovered
                            onTriggered: {
                                const step = 40.0 / Math.max(1, toastSlot.timeoutMs);
                                toastSlot.remainingFrac = Math.max(0, toastSlot.remainingFrac - step);
                                if (toastSlot.remainingFrac <= 0) {
                                    running = false;
                                    NotifService.hideToast(toastSlot.modelData.id);
                                }
                            }
                        }

                        GlassSurface {
                            id: cardBody
                            width: parent.width
                            implicitHeight: innerCol.implicitHeight + Theme.spaceMd * 2 + (Config.notifications.showProgressBar && toastSlot.timeoutMs > 0 ? 4 : 0)
                            tier: "panel"
                            radius: Theme.radiusMd
                            clip: true
                            border.color: toastSlot.isCritical ? Theme.withAlpha(Theme.statusDanger, 0.65)
                                        : toastSlot.isHovered ? Theme.accentBorder
                                        : Theme.borderStrong

                            // Left urgency accent bar
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 3
                                color: toastSlot.isCritical ? Theme.statusDanger : Theme.accent
                            }

                            // Click toast to hide (kept in Control Center); right-click to dismiss permanently
                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton)
                                        NotifService.dismiss(toastSlot.notif);
                                    else
                                        NotifService.hideToast(toastSlot.modelData.id);
                                }
                            }

                            ColumnLayout {
                                id: innerCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.leftMargin: Theme.spaceMd + 4
                                anchors.rightMargin: Theme.spaceMd
                                anchors.topMargin: Theme.spaceMd
                                spacing: Theme.spaceSm

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceMd

                                    // App Icon / Notification Image Avatar
                                    Rectangle {
                                        Layout.preferredWidth: 38
                                        Layout.preferredHeight: 38
                                        Layout.alignment: Qt.AlignTop
                                        radius: Theme.radiusSm
                                        color: toastSlot.isCritical
                                            ? Theme.withAlpha(Theme.statusDanger, 0.20)
                                            : Theme.accentSoft
                                        border.width: Theme.borderWidth
                                        border.color: toastSlot.isCritical
                                            ? Theme.withAlpha(Theme.statusDanger, 0.45)
                                            : Theme.accentBorder
                                        clip: true

                                        readonly property string imgSrc: {
                                            if (!toastSlot.notif)
                                                return "";
                                            if (toastSlot.notif.image && toastSlot.notif.image.length > 0)
                                                return toastSlot.notif.image;
                                            if (toastSlot.notif.appIcon && toastSlot.notif.appIcon.length > 0)
                                                return Quickshell.iconPath(toastSlot.notif.appIcon, true) || "";
                                            return "";
                                        }

                                        Image {
                                            anchors.fill: parent
                                            anchors.margins: 4
                                            source: parent.imgSrc
                                            visible: parent.imgSrc.length > 0 && status === Image.Ready
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: parent.imgSrc.length === 0
                                            text: toastSlot.isCritical ? "󰀦" : "󰂚"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 18
                                            color: toastSlot.isCritical ? Theme.statusDanger : Theme.accent
                                        }
                                    }

                                    // Content column
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumWidth: 0
                                        spacing: 2

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.spaceXs

                                            Text {
                                                text: (toastSlot.notif && toastSlot.notif.appName) ? toastSlot.notif.appName : "Notification"
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: toastSlot.isCritical ? Theme.statusDanger : Theme.accent
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: toastSlot.modelData.timeStr
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                color: Theme.textMuted
                                            }

                                            Text {
                                                text: "󰅖"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: closeMouse.containsMouse ? Theme.statusDanger : Theme.textMuted

                                                MouseArea {
                                                    id: closeMouse
                                                    anchors.fill: parent
                                                    anchors.margins: -4
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: NotifService.dismiss(toastSlot.notif)
                                                }
                                            }
                                        }

                                        Text {
                                            text: (toastSlot.notif && toastSlot.notif.summary) ? toastSlot.notif.summary : ""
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
                                            text: (toastSlot.notif && toastSlot.notif.body) ? toastSlot.notif.body : ""
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontCaption
                                            color: Theme.textSecondary
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 4
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                // Optional Notification Action Buttons
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceXs + 2
                                    visible: toastSlot.notif && toastSlot.notif.actions && toastSlot.notif.actions.length > 0

                                    Repeater {
                                        model: (toastSlot.notif && toastSlot.notif.actions) ? toastSlot.notif.actions : []

                                        GlassButton {
                                            required property var modelData
                                            compact: true
                                            text: modelData ? modelData.text : ""
                                            onClicked: {
                                                if (modelData && typeof modelData.invoke === "function")
                                                    modelData.invoke();
                                                NotifService.hideToast(toastSlot.modelData.id);
                                            }
                                        }
                                    }
                                }
                            }

                            // Slim bottom timeout progress bar (pauses cleanly on hover)
                            Rectangle {
                                visible: Config.notifications.showProgressBar && toastSlot.timeoutMs > 0
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                height: 2
                                width: parent.width * toastSlot.remainingFrac
                                color: toastSlot.isHovered ? Theme.textMuted : Theme.accent
                                opacity: 0.8
                            }
                        }
                    }
                }
            }
        }
    }
}
