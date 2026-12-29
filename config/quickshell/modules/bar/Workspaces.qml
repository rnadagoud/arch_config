import QtQuick
import "../../config"
import "../../theme"
import "../../services"

Item {
    id: root

    required property var barScreen

    readonly property int activeWsId: HyprlandService.activeWorkspaceIdFor(barScreen)
    readonly property string wsStyle: Config.bar.workspaceStyle
    readonly property int itemSpacing: wsStyle === "dots" ? 6 : 4
    readonly property int sidePad: 4

    // Updated only when the actual set of workspace IDs changes (prevents both
    // startup binding loops and needless Repeater delegate recreation on switch)
    property var workspaceIds: []

    function syncWorkspaceIds(): void {
        const next = HyprlandService.workspaceIdsForScreen(
            barScreen,
            Config.bar.workspaceCount,
            Config.bar.showEmptyWorkspaces
        );
        if (workspaceIds.length === next.length) {
            let same = true;
            for (let i = 0; i < next.length; i++) {
                if (workspaceIds[i] !== next[i]) {
                    same = false;
                    break;
                }
            }
            if (same)
                return;
        }
        workspaceIds = next;
    }

    Component.onCompleted: syncWorkspaceIds()
    onActiveWsIdChanged: Qt.callLater(syncWorkspaceIds)

    Connections {
        target: HyprlandService.workspaces
        function onValuesChanged(): void { Qt.callLater(root.syncWorkspaceIds); }
    }

    Connections {
        target: HyprlandService.monitors
        function onValuesChanged(): void { Qt.callLater(root.syncWorkspaceIds); }
    }

    Connections {
        target: HyprlandService.toplevels
        function onValuesChanged(): void { Qt.callLater(root.syncWorkspaceIds); }
    }

    Connections {
        target: Config.bar
        function onWorkspaceCountChanged(): void { root.syncWorkspaceIds(); }
        function onShowEmptyWorkspacesChanged(): void { root.syncWorkspaceIds(); }
    }

    readonly property var romanNumerals: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

    function labelFor(wsId: int): string {
        if (wsStyle === "roman")
            return (wsId >= 1 && wsId <= romanNumerals.length) ? romanNumerals[wsId - 1] : String(wsId);
        return String(wsId);
    }

    function targetWidthFor(wsId: int): int {
        const isActive = (wsId === activeWsId);
        const isOccupied = HyprlandService.isWorkspaceOccupied(wsId);
        const isOtherActive = !isActive && HyprlandService.isWorkspaceActiveOnOtherScreen(wsId, barScreen);
        if (wsStyle === "dots")
            return isActive ? 26 : ((isOccupied || isOtherActive) ? 10 : 7);

        const lbl = labelFor(wsId);
        const extra = lbl.length >= 4 ? 10 : (lbl.length >= 3 ? 6 : (lbl.length >= 2 ? 4 : 0));

        if (wsStyle === "pills")
            return (isActive ? 30 : ((isOccupied || isOtherActive) ? 22 : 18)) + extra;
        return (isActive ? 28 : 24) + extra;
    }

    // Deterministic target geometry — avoids frame-by-frame feedback loops
    // between delegate width animations and the gliding active pill.
    readonly property var layoutMetrics: {
        const _wsList = HyprlandService.workspaces.values;
        const _tls = HyprlandService.toplevels.values;
        const _mons = HyprlandService.monitors.values;
        const _ids = workspaceIds;
        const _active = activeWsId;
        const _style = wsStyle;

        let cursor = sidePad;
        let activeX = sidePad;
        let activeW = 24;
        let found = false;

        for (let i = 0; i < _ids.length; i++) {
            const id = _ids[i];
            const w = targetWidthFor(id);
            if (i > 0)
                cursor += itemSpacing;
            if (id === _active) {
                activeX = cursor;
                activeW = w;
                found = true;
            }
            cursor += w;
        }

        return {
            totalWidth: cursor + sidePad,
            activeX: activeX,
            activeW: activeW,
            found: found
        };
    }

    implicitWidth: layoutMetrics.totalWidth
    implicitHeight: Math.max(24, Config.bar.height - 10)

    // Expressive gliding background pill (single clean 75fps pass)
    Rectangle {
        id: glidingPill
        visible: root.layoutMetrics.found
        height: root.wsStyle === "dots" ? 10 : (root.height - 4)
        anchors.verticalCenter: parent.verticalCenter
        x: root.layoutMetrics.activeX
        width: root.layoutMetrics.activeW
        radius: root.wsStyle === "dots" || root.wsStyle === "pills" ? height / 2 : Theme.radiusSm
        color: Theme.accent
        opacity: 0.95

        Behavior on x {
            enabled: Config.animations.workspacePillGlide && Animations.enabled
            NumberAnimation {
                duration: Animations.normal
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.spatialCurve
            }
        }

        Behavior on width {
            enabled: Config.animations.workspacePillGlide && Animations.enabled
            NumberAnimation {
                duration: Animations.normal
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.spatialCurve
            }
        }

        Behavior on color {
            ColorAnimation { duration: Animations.fast }
        }
    }

    // Wheel anywhere on workspaces to switch prev/next on THIS monitor
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: function(wheel) {
            if (wheel.angleDelta.y === 0)
                return;
            HyprlandService.stepWorkspaceOnScreen(wheel.angleDelta.y > 0 ? -1 : 1, root.barScreen);
        }
    }

    Row {
        id: wsRow
        x: root.sidePad
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.itemSpacing

        Repeater {
            id: wsRepeater
            model: root.workspaceIds

            Item {
                id: wsDelegate
                required property int modelData

                readonly property int wsId: modelData
                readonly property bool isActive: wsId === root.activeWsId
                readonly property bool isOtherMonitorActive: !isActive && HyprlandService.isWorkspaceActiveOnOtherScreen(wsId, root.barScreen)
                readonly property bool isOccupied: HyprlandService.isWorkspaceOccupied(wsId)
                readonly property bool isUrgent: HyprlandService.isWorkspaceUrgent(wsId)

                height: root.height - 4
                width: root.targetWidthFor(wsId)

                Behavior on width {
                    enabled: Config.animations.workspacePillGlide && Animations.enabled
                    NumberAnimation {
                        duration: Animations.normal
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.spatialCurve
                    }
                }

                // Non-active visual pill/dot
                Rectangle {
                    anchors.centerIn: parent
                    visible: !wsDelegate.isActive
                    width: parent.width
                    height: root.wsStyle === "dots" ? ((wsDelegate.isOccupied || wsDelegate.isOtherMonitorActive) ? 8 : 6) : parent.height
                    radius: root.wsStyle === "dots" || root.wsStyle === "pills" ? height / 2 : Theme.radiusSm
                    color: {
                        if (wsDelegate.isUrgent)
                            return Theme.withAlpha(Theme.statusDanger, 0.45);
                        if (wsMouse.containsMouse)
                            return Theme.surfaceHover;
                        if (root.wsStyle === "dots")
                            return wsDelegate.isOtherMonitorActive ? Theme.withAlpha(Theme.accent, 0.45)
                                 : wsDelegate.isOccupied ? Theme.textSecondary : Theme.textMuted;
                        return wsDelegate.isOtherMonitorActive ? Theme.withAlpha(Theme.accent, 0.16)
                             : wsDelegate.isOccupied ? Theme.surfaceElevated : "transparent";
                    }
                    border.width: wsDelegate.isOtherMonitorActive ? 1 : 0
                    border.color: Theme.withAlpha(Theme.accent, 0.65)

                    Behavior on color {
                        ColorAnimation { duration: Animations.instant }
                    }
                }

                // Label (shown for pills, numbers, roman)
                Text {
                    visible: root.wsStyle !== "dots"
                    anchors.centerIn: parent
                    text: root.labelFor(wsDelegate.wsId)
                    textFormat: Text.PlainText
                    font.family: root.wsStyle === "roman" ? Theme.fontSans : Theme.fontMono
                    font.pixelSize: Theme.fontCaption
                    font.weight: wsDelegate.isActive ? Font.Bold : ((wsDelegate.isOccupied || wsDelegate.isOtherMonitorActive) ? Font.Medium : Font.Normal)
                    color: wsDelegate.isActive ? Theme.textOnAccent
                         : wsDelegate.isUrgent ? Theme.statusDanger
                         : (wsDelegate.isOccupied || wsDelegate.isOtherMonitorActive) ? Theme.textPrimary
                         : Theme.textMuted

                    Behavior on color {
                        ColorAnimation { duration: Animations.fast }
                    }
                }

                // Occupancy indicator dot for "numbers" / "roman" modes
                Rectangle {
                    visible: !wsDelegate.isActive && wsDelegate.isOccupied && (root.wsStyle === "numbers" || root.wsStyle === "roman")
                    width: 4
                    height: 4
                    radius: 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1
                    color: Theme.accent
                    opacity: 0.85
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: HyprlandService.switchWorkspaceOnScreen(wsDelegate.wsId, root.barScreen)
                }
            }
        }
    }
}
