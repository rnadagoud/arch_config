import QtQuick
import "../theme"

Item {
    id: root

    property bool checked: false
    property bool enabled: true

    signal toggled(bool value)

    implicitWidth: 44
    implicitHeight: 24
    opacity: enabled ? 1.0 : 0.45

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.surfaceElevated
        border.width: Theme.borderWidth
        border.color: root.checked ? Theme.accent
                    : mouseArea.containsMouse ? Theme.borderStrong
                    : Theme.borderSubtle

        Behavior on color {
            ColorAnimation {
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }

        Rectangle {
            id: thumb
            readonly property real pad: 3
            readonly property real baseSize: track.height - pad * 2
            readonly property real stretchWidth: mouseArea.pressed ? baseSize + 5 : baseSize

            height: baseSize
            width: stretchWidth
            radius: height / 2
            y: pad
            x: root.checked ? (track.width - width - pad) : pad
            color: root.checked ? Theme.textOnAccent : Theme.textPrimary

            Behavior on x {
                NumberAnimation {
                    duration: Animations.normal
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.spatialCurve
                }
            }

            Behavior on width {
                NumberAnimation {
                    duration: Animations.instant
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.activeCurve
                }
            }

            Behavior on color {
                ColorAnimation {
                    duration: Animations.fast
                }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.checked = !root.checked;
            root.toggled(root.checked);
        }
    }
}
