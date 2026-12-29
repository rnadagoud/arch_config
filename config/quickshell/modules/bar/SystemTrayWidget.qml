import QtQuick
import Quickshell.Services.SystemTray
import "../../config"
import "../../theme"

Row {
    id: root

    required property var panelWindow

    visible: Config.bar.showTray && SystemTray.items.values.length > 0
    spacing: 4

    Repeater {
        model: SystemTray.items

        Item {
            id: traySlot
            required property SystemTrayItem modelData

            width: Config.bar.trayIconSize + 10
            height: Math.max(24, Config.bar.height - 10)

            scale: trayMouse.pressed ? Animations.pressScale
                 : trayMouse.containsMouse ? Animations.hoverScale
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
                radius: Theme.radiusSm
                color: trayMouse.containsMouse ? Theme.surfaceHover : "transparent"
                Behavior on color { ColorAnimation { duration: Animations.instant } }
            }

            Image {
                anchors.centerIn: parent
                width: Config.bar.trayIconSize
                height: Config.bar.trayIconSize
                source: modelData.icon
                asynchronous: true
                sourceSize: Qt.size(Config.bar.trayIconSize * 2, Config.bar.trayIconSize * 2)
                smooth: true
                mipmap: true
                fillMode: Image.PreserveAspectFit
            }

            MouseArea {
                id: trayMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: function(mouse) {
                    if (mouse.button === Qt.LeftButton) {
                        if (modelData.onlyMenu && modelData.hasMenu && root.panelWindow) {
                            const pos = traySlot.mapToItem(null, mouse.x, traySlot.height + 4);
                            modelData.display(root.panelWindow, pos.x, pos.y);
                        } else {
                            modelData.activate();
                        }
                    } else if (mouse.button === Qt.MiddleButton) {
                        modelData.secondaryActivate();
                    } else if (mouse.button === Qt.RightButton) {
                        if (modelData.hasMenu && root.panelWindow) {
                            const pos = traySlot.mapToItem(null, mouse.x, traySlot.height + 4);
                            modelData.display(root.panelWindow, pos.x, pos.y);
                        }
                    }
                }
                onWheel: function(wheel) {
                    modelData.scroll(wheel.angleDelta.y, false);
                }
            }
        }
    }
}
