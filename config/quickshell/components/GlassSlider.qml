import QtQuick
import QtQuick.Layouts
import "../theme"

ColumnLayout {
    id: root

    property string label: ""
    property real from: 0.0
    property real to: 1.0
    property real stepSize: 0.01
    property real value: 0.5
    property string suffix: ""
    property int decimals: 2
    property bool showHeader: label.length > 0

    signal moved(real newValue)

    spacing: Theme.spaceXs + 2

    readonly property real norm: {
        const span = to - from;
        if (span <= 0)
            return 0;
        return Math.max(0, Math.min(1, (value - from) / span));
    }

    function applyRatio(ratio: real): void {
        const clamped = Math.max(0, Math.min(1, ratio));
        let raw = from + clamped * (to - from);
        if (stepSize > 0)
            raw = Math.round(raw / stepSize) * stepSize;
        raw = Math.max(from, Math.min(to, raw));
        // Avoid floating point noise
        const rounded = Number(raw.toFixed(Math.max(decimals, 3)));
        if (rounded !== value) {
            value = rounded;
            moved(rounded);
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.showHeader

        Text {
            text: root.label
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontBody
            font.weight: Font.Medium
            color: Theme.textPrimary
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            text: (root.decimals === 0 ? Math.round(root.value) : root.value.toFixed(root.decimals)) + root.suffix
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            color: mouseArea.pressed ? Theme.accent : Theme.textSecondary

            Behavior on color {
                ColorAnimation { duration: Animations.instant }
            }
        }
    }

    Item {
        id: sliderTrackWrap
        Layout.fillWidth: true
        implicitHeight: 24

        Rectangle {
            id: trackBg
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: mouseArea.containsMouse || mouseArea.pressed ? 8 : 6
            radius: height / 2
            color: Theme.surfaceElevated
            border.width: Theme.borderWidth
            border.color: Theme.borderSubtle

            Behavior on height {
                NumberAnimation {
                    duration: Animations.instant
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.activeCurve
                }
            }

            Rectangle {
                id: fillBar
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(height, parent.width * root.norm)
                radius: height / 2
                color: Theme.accent

                Behavior on width {
                    enabled: !mouseArea.pressed
                    NumberAnimation {
                        duration: Animations.fast
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.spatialCurve
                    }
                }
            }
        }

        Rectangle {
            id: handle
            readonly property real size: mouseArea.pressed ? 18 : (mouseArea.containsMouse ? 16 : 14)
            width: size
            height: size
            radius: size / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(sliderTrackWrap.width - width, sliderTrackWrap.width * root.norm - width / 2))
            color: Theme.textPrimary
            border.width: 2
            border.color: Theme.accent

            Behavior on width {
                NumberAnimation {
                    duration: Animations.instant
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.curveOvershoot
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Animations.instant
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.curveOvershoot
                }
            }
            Behavior on x {
                enabled: !mouseArea.pressed
                NumberAnimation {
                    duration: Animations.fast
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.spatialCurve
                }
            }
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: function(mouse) {
                root.applyRatio(mouse.x / width);
            }
            onPositionChanged: function(mouse) {
                if (pressed)
                    root.applyRatio(mouse.x / width);
            }
            onWheel: function(wheel) {
                const dir = wheel.angleDelta.y > 0 ? 1 : -1;
                const step = root.stepSize > 0 ? root.stepSize : (root.to - root.from) / 20;
                const next = Math.max(root.from, Math.min(root.to, root.value + dir * step));
                const rounded = Number(next.toFixed(Math.max(root.decimals, 3)));
                if (rounded !== root.value) {
                    root.value = rounded;
                    root.moved(rounded);
                }
            }
        }
    }
}
