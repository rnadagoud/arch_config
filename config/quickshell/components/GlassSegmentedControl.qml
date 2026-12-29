import QtQuick
import "../theme"

GlassSurface {
    id: root

    // Array of { value: string, label: string }
    property var options: []
    property string currentValue: ""
    signal selected(string value)

    tier: "elevated"
    radius: Theme.radiusMd
    implicitHeight: 36
    implicitWidth: Math.max(200, options.length * 88)

    readonly property int currentIndex: {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === currentValue)
                return i;
        }
        return 0;
    }

    readonly property int pad: 3
    readonly property real itemWidth: options.length > 0 ? (width - pad * 2) / options.length : 0

    // Expressive gliding indicator pill
    Rectangle {
        id: activePill
        visible: root.options.length > 0
        y: root.pad
        height: root.height - root.pad * 2
        width: Math.max(0, root.itemWidth)
        x: root.pad + root.currentIndex * root.itemWidth
        radius: Theme.innerRadius(root.radius, root.pad)
        color: Theme.accent
        border.width: 0

        Behavior on x {
            NumberAnimation {
                duration: Animations.normal
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.spatialCurve
            }
        }

        Behavior on width {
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

    Row {
        anchors.fill: parent
        anchors.margins: root.pad

        Repeater {
            model: root.options

            Item {
                required property var modelData
                required property int index

                readonly property bool isSelected: index === root.currentIndex
                width: root.itemWidth
                height: parent.height

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: modelData.label
                    font.family: Theme.fontSans
                    font.pixelSize: Theme.fontCaption
                    font.weight: isSelected ? Font.DemiBold : Font.Medium
                    color: isSelected ? Theme.textOnAccent
                         : optMouse.containsMouse ? Theme.textPrimary
                         : Theme.textSecondary

                    Behavior on color {
                        ColorAnimation { duration: Animations.fast }
                    }
                }

                MouseArea {
                    id: optMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.currentValue !== modelData.value) {
                            root.currentValue = modelData.value;
                            root.selected(modelData.value);
                        }
                    }
                }
            }
        }
    }
}
