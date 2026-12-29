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

    function resolveNotifImage(notif: var): string {
        if (!notif)
            return "";
        const img = notif.image ? String(notif.image).trim() : "";
        if (img.length > 0) {
            if (img.startsWith("file://") || img.startsWith("image://") || img.startsWith("qrc:/")
                || img.startsWith("http://") || img.startsWith("https://")) {
                return img;
            }
            if (img.startsWith("/"))
                return "file://" + img.replace(/%/g, "%25").replace(/#/g, "%23").replace(/\?/g, "%3F");
            const resolvedImg = Quickshell.iconPath(img, true);
            if (resolvedImg)
                return resolvedImg;
        }
        const appIcon = notif.appIcon ? String(notif.appIcon).trim() : "";
        if (appIcon.length > 0)
            return Quickshell.iconPath(appIcon, true) || "";
        return "";
    }

    function visibleActions(notif: var): var {
        if (!notif || !notif.actions)
            return [];
        const out = [];
        for (let i = 0; i < notif.actions.length; i++) {
            const act = notif.actions[i];
            if (!act)
                continue;
            const txt = act.text ? String(act.text).trim() : "";
            if (txt.length > 0)
                out.push(act);
        }
        return out;
    }

    function invokeDefaultAction(notif: var): bool {
        if (!notif || !notif.actions)
            return false;
        for (let i = 0; i < notif.actions.length; i++) {
            const act = notif.actions[i];
            if (act && act.identifier === "default" && typeof act.invoke === "function") {
                act.invoke();
                return true;
            }
        }
        return false;
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: toastWin
            required property var modelData

            screen: modelData
            color: "transparent"
            visible: hasToasts

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:osd"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property var focusedMon: HyprlandService.focusedMonitor
            readonly property bool isTargetScreen: {
                const _mons = HyprlandService.monitors.values;
                if (focusedMon && modelData && focusedMon.name === modelData.name)
                    return true;
                if (!focusedMon && Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData)
                    return true;
                return false;
            }
            readonly property bool hasToasts: isTargetScreen && NotifService.activeToastCount > 0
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
                    model: toastWin.isTargetScreen ? NotifService.toastModel : null

                    Item {
                        id: toastSlot
                        required property int notifId
                        required property int timeoutMs
                        required property string timeStr

                        readonly property var notif: NotifService.notifForId(notifId)
                        readonly property bool isCritical: notif !== null && notif.urgency === NotificationUrgency.Critical
                        readonly property bool isHovered: slotHover.hovered
                        readonly property bool showBar: Config.notifications.showProgressBar && timeoutMs > 0
                        readonly property var actionButtons: toastScope.visibleActions(notif)

                        width: toastColumn.width
                        height: cardBody.implicitHeight

                        // HoverHandler on ancestor stays true across action & close buttons
                        HoverHandler {
                            id: slotHover
                        }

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

                        // Adaptive timeout: 40ms progress tick ONLY when progress bar is visible;
                        // single zero-wake Timer when progress bar is hidden.
                        property real remainingMs: timeoutMs
                        readonly property real remainingFrac: timeoutMs > 0 ? Math.max(0, Math.min(1, remainingMs / timeoutMs)) : 1.0
                        property double _expireStartedAt: 0

                        onIsHoveredChanged: {
                            if (timeoutMs <= 0 || showBar)
                                return;
                            if (isHovered) {
                                if (singleExpireTimer.running) {
                                    const elapsed = Date.now() - _expireStartedAt;
                                    remainingMs = Math.max(50, remainingMs - elapsed);
                                    singleExpireTimer.stop();
                                }
                            } else if (remainingMs > 0) {
                                _expireStartedAt = Date.now();
                                singleExpireTimer.interval = Math.max(50, Math.round(remainingMs));
                                singleExpireTimer.restart();
                            }
                        }

                        onShowBarChanged: {
                            if (timeoutMs <= 0)
                                return;
                            if (!showBar && !isHovered && remainingMs > 0) {
                                _expireStartedAt = Date.now();
                                singleExpireTimer.interval = Math.max(50, Math.round(remainingMs));
                                singleExpireTimer.restart();
                            } else if (showBar && singleExpireTimer.running) {
                                const elapsed = Date.now() - _expireStartedAt;
                                remainingMs = Math.max(50, remainingMs - elapsed);
                                singleExpireTimer.stop();
                            }
                        }

                        Timer {
                            id: tickTimer
                            interval: 40
                            repeat: true
                            running: toastSlot.timeoutMs > 0 && toastSlot.showBar && !toastSlot.isHovered
                            onTriggered: {
                                toastSlot.remainingMs = Math.max(0, toastSlot.remainingMs - 40);
                                if (toastSlot.remainingMs <= 0) {
                                    running = false;
                                    NotifService.hideToast(toastSlot.notifId);
                                }
                            }
                        }

                        Timer {
                            id: singleExpireTimer
                            interval: Math.max(50, toastSlot.timeoutMs)
                            repeat: false
                            running: toastSlot.timeoutMs > 0 && !toastSlot.showBar && !toastSlot.isHovered
                            onRunningChanged: {
                                if (running)
                                    toastSlot._expireStartedAt = Date.now();
                            }
                            onTriggered: NotifService.hideToast(toastSlot.notifId)
                        }

                        GlassSurface {
                            id: cardBody
                            width: parent.width
                            implicitHeight: innerCol.implicitHeight + Theme.spaceMd * 2 + (toastSlot.showBar ? 4 : 0)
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

                            // Left-click invokes default action (if any) & hides toast; right-click dismisses permanently
                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        NotifService.dismiss(toastSlot.notif);
                                    } else {
                                        const invoked = toastScope.invokeDefaultAction(toastSlot.notif);
                                        if (!invoked || !(toastSlot.notif && toastSlot.notif.resident))
                                            NotifService.hideToast(toastSlot.notifId);
                                    }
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

                                        readonly property string imgSrc: toastScope.resolveNotifImage(toastSlot.notif)

                                        Image {
                                            id: avatarImg
                                            anchors.fill: parent
                                            anchors.margins: 4
                                            source: parent.imgSrc
                                            asynchronous: true
                                            sourceSize: Qt.size(76, 76)
                                            visible: parent.imgSrc.length > 0 && status === Image.Ready
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: avatarImg.status !== Image.Ready || parent.imgSrc.length === 0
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
                                                textFormat: Text.PlainText
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontMicro
                                                font.weight: Font.DemiBold
                                                color: toastSlot.isCritical ? Theme.statusDanger : Theme.accent
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: toastSlot.timeStr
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
                                            text: (toastSlot.notif && toastSlot.notif.body) ? toastSlot.notif.body : ""
                                            textFormat: Text.PlainText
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

                                // Optional Notification Action Buttons (excludes blank default actions)
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceXs + 2
                                    visible: toastSlot.actionButtons.length > 0

                                    Repeater {
                                        model: toastSlot.actionButtons

                                        GlassButton {
                                            required property var modelData
                                            compact: true
                                            text: modelData ? modelData.text : ""
                                            onClicked: {
                                                if (modelData && typeof modelData.invoke === "function")
                                                    modelData.invoke();
                                                if (!(toastSlot.notif && toastSlot.notif.resident))
                                                    NotifService.hideToast(toastSlot.notifId);
                                            }
                                        }
                                    }
                                }
                            }

                            // Slim bottom timeout progress bar (pauses cleanly on hover)
                            Rectangle {
                                visible: toastSlot.showBar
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
