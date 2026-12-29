import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

GlassSurface {
    id: root

    required property var barScreen
    required property bool liveActive

    signal closeRequested()

    tier: "panel"
    radius: Theme.radiusLg
    clip: false

    readonly property int cols: Math.max(2, Math.min(6, Config.overview.columns))
    readonly property int rows: Math.max(1, Math.min(3, Config.overview.rows))
    readonly property int totalWs: cols * rows
    readonly property int activeWsId: HyprlandService.activeWorkspaceIdFor(barScreen)

    readonly property int pad: Theme.spaceMd
    readonly property int cellGap: Theme.spaceSm
    readonly property real tileWidth: Math.max(140, Math.floor((width - pad * 2 - cellGap * (cols - 1)) / cols))
    readonly property real tileHeight: Math.round(tileWidth * 9.0 / 16.0)

    implicitHeight: pad * 2 + rows * tileHeight + (rows - 1) * cellGap

    // Drag-and-drop state across workspace tiles
    property string draggingAddress: ""
    property string draggingTitle: ""
    property int dragHoverWsId: -1

    // Hovered window tooltip state (floating cleanly above the grid)
    property string tooltipTitle: ""
    property string tooltipClass: ""
    property real tooltipX: 0
    property real tooltipY: 0
    property bool tooltipVisible: false

    function wsIdAtGridPoint(px: real, py: real): int {
        const localX = px - pad;
        const localY = py - pad;
        if (localX < 0 || localY < 0)
            return -1;
        const col = Math.floor(localX / (tileWidth + cellGap));
        const row = Math.floor(localY / (tileHeight + cellGap));
        if (col < 0 || col >= cols || row < 0 || row >= rows)
            return -1;
        return row * cols + col + 1;
    }

    Item {
        id: gridCanvas
        anchors.fill: parent
        anchors.margins: root.pad

        Repeater {
            model: root.totalWs

            Item {
                id: wsTile
                required property int index

                readonly property int wsId: index + 1
                readonly property int col: index % root.cols
                readonly property int row: Math.floor(index / root.cols)
                readonly property bool isActive: wsId === root.activeWsId
                readonly property bool isDropTarget: root.draggingAddress.length > 0 && root.dragHoverWsId === wsId
                readonly property var wsClients: {
                    // Explicit dependency on clientGeometry so tiles update live
                    const _all = HyprlandService.clientGeometry;
                    return HyprlandService.clientsOnWorkspace(wsId);
                }

                x: col * (root.tileWidth + root.cellGap)
                y: row * (root.tileHeight + root.cellGap)
                width: root.tileWidth
                height: root.tileHeight

                // Workspace tile background
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.radiusMd
                    color: wsTile.isDropTarget ? Theme.accentSoft
                         : wsTile.isActive ? Theme.withAlpha(Theme.accent, Theme.isDark ? 0.10 : 0.12)
                         : tileMouse.containsMouse ? Theme.surfaceHover
                         : Theme.surfaceElevated
                    border.width: (wsTile.isActive || wsTile.isDropTarget) ? 2 : Theme.borderWidth
                    border.color: wsTile.isDropTarget ? Theme.accent
                                : wsTile.isActive ? Theme.accentBorder
                                : tileMouse.containsMouse ? Theme.borderStrong
                                : Theme.borderSubtle
                    clip: true

                    Behavior on color { ColorAnimation { duration: Animations.fast } }
                    Behavior on border.color { ColorAnimation { duration: Animations.fast } }

                    // Subtle centered workspace watermark number (end-4 style)
                    Text {
                        anchors.centerIn: parent
                        text: String(wsTile.wsId)
                        font.family: Theme.fontMono
                        font.pixelSize: Math.round(wsTile.height * 0.24)
                        font.weight: Font.Bold
                        color: wsTile.isActive ? Theme.accent : Theme.textMuted
                        opacity: wsTile.wsClients.length > 0 ? 0.22 : (wsTile.isActive ? 0.65 : 0.38)
                    }

                    // Click empty workspace area to switch directly
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HyprlandService.switchWorkspace(wsTile.wsId);
                            root.closeRequested();
                        }
                    }

                    // Live Window Previews positioned at exact proportional Hyprland geometry
                    Repeater {
                        model: wsTile.wsClients

                        Item {
                            id: winThumb
                            required property var modelData

                            readonly property real baseX: Math.round(modelData.normX * wsTile.width) + 2
                            readonly property real baseY: Math.round(modelData.normY * wsTile.height) + 2
                            readonly property real baseW: Math.max(24, Math.round(modelData.normW * wsTile.width) - 4)
                            readonly property real baseH: Math.max(20, Math.round(modelData.normH * wsTile.height) - 4)
                            readonly property bool isDraggingThis: root.draggingAddress === modelData.address

                            x: baseX
                            y: baseY
                            width: baseW
                            height: baseH
                            z: isDraggingThis ? 100 : (winMouse.containsMouse ? 20 : (modelData.floating ? 10 : 1))
                            opacity: isDraggingThis ? 0.55 : 1.0

                            scale: winMouse.containsMouse && !isDraggingThis && Animations.hoverScaleEnabled ? 1.02 : 1.0
                            Behavior on scale {
                                NumberAnimation {
                                    duration: Animations.instant
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.curveOvershoot
                                }
                            }

                            Item {
                                id: thumbFrame
                                anchors.fill: parent
                                readonly property int cornerRadius: Math.max(6, Theme.radiusSm)

                                // Rounded corner mask so ScreencopyView is cleanly clipped inside the border
                                Rectangle {
                                    id: thumbMask
                                    anchors.fill: parent
                                    radius: thumbFrame.cornerRadius
                                    visible: false
                                    layer.enabled: true
                                }

                                Item {
                                    anchors.fill: parent
                                    layer.enabled: true
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: thumbMask
                                        maskThresholdMin: 0.5
                                        maskSpreadAtMin: 1.0
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: Theme.surfaceSolid
                                    }

                                    // Real live Wayland window capture clipped strictly to rounded mask
                                    ScreencopyView {
                                        id: liveCapture
                                        anchors.fill: parent
                                        readonly property var resolvedToplevel: {
                                            const _tls = HyprlandService.toplevels.values;
                                            return HyprlandService.waylandToplevelForAddress(winThumb.modelData.address);
                                        }
                                        captureSource: (root.liveActive && resolvedToplevel)
                                            ? resolvedToplevel
                                            : null
                                        live: root.liveActive && Config.overview.livePreview
                                        paintCursor: false

                                        function triggerSnapshot(): void {
                                            if (captureSource && !live)
                                                captureFrame();
                                        }

                                        onCaptureSourceChanged: Qt.callLater(triggerSnapshot)
                                        onLiveChanged: Qt.callLater(triggerSnapshot)
                                        Component.onCompleted: Qt.callLater(triggerSnapshot)
                                    }

                                    // Subtle dark scrim so centered app icon pops cleanly (end-4 look)
                                    Rectangle {
                                        anchors.fill: parent
                                        color: Theme.isDark ? Qt.rgba(0, 0, 0, winMouse.containsMouse ? 0.14 : 0.24)
                                                            : Qt.rgba(0, 0, 0, winMouse.containsMouse ? 0.08 : 0.14)
                                        Behavior on color { ColorAnimation { duration: Animations.instant } }
                                    }
                                }

                                // Centered App Icon overlay
                                Item {
                                    visible: Config.overview.showAppIcons
                                    anchors.centerIn: parent
                                    z: 2
                                    readonly property int iconSz: Math.max(18, Math.min(44, Math.round(Math.min(winThumb.width, winThumb.height) * 0.42)))
                                    width: iconSz
                                    height: iconSz

                                    Image {
                                        id: thumbAppIcon
                                        anchors.fill: parent
                                        source: winThumb.modelData.iconPath
                                        asynchronous: true
                                        sourceSize: Qt.size(88, 88)
                                        visible: winThumb.modelData.iconPath.length > 0 && status === Image.Ready
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: true
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        visible: thumbAppIcon.status !== Image.Ready || winThumb.modelData.iconPath.length === 0
                                        color: Theme.accentSoft
                                        border.width: 1
                                        border.color: Theme.accentBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰣆"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: Math.round(parent.width * 0.55)
                                            color: Theme.accent
                                        }
                                    }
                                }

                                // Crisp rounded border painted cleanly ON TOP of the masked preview
                                Rectangle {
                                    anchors.fill: parent
                                    z: 5
                                    radius: thumbFrame.cornerRadius
                                    color: "transparent"
                                    border.width: winMouse.containsMouse ? 2 : 1
                                    border.color: winMouse.containsMouse ? Theme.accent : Theme.borderStrong
                                    Behavior on border.color { ColorAnimation { duration: Animations.instant } }
                                }
                            }

                            MouseArea {
                                id: winMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                                property real pressX: 0
                                property real pressY: 0
                                property bool movedEnough: false

                                onEntered: {
                                    const pt = winThumb.mapToItem(root, winThumb.width / 2, 0);
                                    root.tooltipTitle = winThumb.modelData.title;
                                    root.tooltipClass = winThumb.modelData.winClass;
                                    root.tooltipX = pt.x;
                                    root.tooltipY = pt.y;
                                    root.tooltipVisible = true;
                                }

                                onExited: {
                                    if (root.tooltipTitle === winThumb.modelData.title)
                                        root.tooltipVisible = false;
                                }

                                onPressed: function(mouse) {
                                    if (mouse.button === Qt.LeftButton) {
                                        pressX = mouse.x;
                                        pressY = mouse.y;
                                        movedEnough = false;
                                    }
                                }

                                onPositionChanged: function(mouse) {
                                    if (pressed && (mouse.buttons & Qt.LeftButton)) {
                                        if (!movedEnough) {
                                            const dist = Math.hypot(mouse.x - pressX, mouse.y - pressY);
                                            if (dist > 10) {
                                                movedEnough = true;
                                                root.draggingAddress = winThumb.modelData.address;
                                                root.draggingTitle = winThumb.modelData.title;
                                                root.tooltipVisible = false;
                                            }
                                        }
                                        if (movedEnough) {
                                            const pt = winThumb.mapToItem(root, mouse.x, mouse.y);
                                            root.dragHoverWsId = root.wsIdAtGridPoint(pt.x, pt.y);
                                        }
                                    }
                                }

                                onCanceled: {
                                    movedEnough = false;
                                    if (root.draggingAddress === winThumb.modelData.address) {
                                        root.draggingAddress = "";
                                        root.draggingTitle = "";
                                        root.dragHoverWsId = -1;
                                    }
                                }

                                onReleased: function(mouse) {
                                    if (mouse.button === Qt.LeftButton && movedEnough) {
                                        const targetWs = root.dragHoverWsId;
                                        const addr = root.draggingAddress;
                                        movedEnough = false;
                                        root.draggingAddress = "";
                                        root.draggingTitle = "";
                                        root.dragHoverWsId = -1;
                                        if (targetWs > 0 && targetWs !== wsTile.wsId)
                                            HyprlandService.moveWindowToWorkspace(addr, targetWs);
                                    }
                                }

                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.MiddleButton) {
                                        root.tooltipVisible = false;
                                        HyprlandService.closeWindow(winThumb.modelData.address);
                                    } else if (mouse.button === Qt.LeftButton && !movedEnough) {
                                        HyprlandService.focusWindow(winThumb.modelData.address, wsTile.wsId);
                                        root.closeRequested();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Floating Hover Window Tooltip Pill (just like end-4: "Title [class]")
    GlassSurface {
        id: winTooltip
        visible: opacity > 0.01
        opacity: (root.tooltipVisible && root.draggingAddress.length === 0) ? 1.0 : 0.0
        tier: "solid"
        radius: Theme.radiusSm
        border.color: Theme.borderStrong
        z: 200

        width: Math.min(300, ttCol.implicitWidth + Theme.spaceMd * 2)
        height: ttCol.implicitHeight + Theme.spaceSm * 2
        x: Math.max(8, Math.min(root.width - width - 8, root.tooltipX - width / 2))
        y: Math.max(8, root.tooltipY - height - 8)

        Behavior on opacity { NumberAnimation { duration: Animations.instant } }

        ColumnLayout {
            id: ttCol
            anchors.centerIn: parent
            width: Math.min(276, implicitWidth)
            spacing: 1

            Text {
                text: root.tooltipTitle
                textFormat: Text.PlainText
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontCaption
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Text {
                visible: root.tooltipClass.length > 0
                text: `[${root.tooltipClass}]`
                textFormat: Text.PlainText
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontMicro
                color: Theme.textMuted
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }
    }
}
