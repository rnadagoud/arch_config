import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: root

    property string label: ""
    property string iconText: ""
    property bool active: false

    signal clicked()

    implicitHeight: 38

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSm
        color: root.active ? Theme.accentSoft
             : mouseArea.pressed ? Theme.surfacePressed
             : mouseArea.containsMouse ? Theme.surfaceHover
             : "transparent"
        border.width: root.active ? Theme.borderWidth : 0
        border.color: root.active ? Theme.accentBorder : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }
    }

    // Left accent indicator pill
    Rectangle {
        width: 3
        height: root.active ? 18 : 0
        radius: 2
        anchors.left: parent.left
        anchors.leftMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.accent
        opacity: root.active ? 1.0 : 0.0

        Behavior on height {
            NumberAnimation {
                duration: Animations.normal
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.curveOvershoot
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: Animations.fast }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spaceMd + 2
        anchors.rightMargin: Theme.spaceMd
        spacing: Theme.spaceSm + 2

        Text {
            visible: root.iconText.length > 0
            text: root.iconText
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontBody
            color: root.active ? Theme.accent : Theme.textSecondary
        }

        Text {
            text: root.label
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontBody
            font.weight: root.active ? Font.DemiBold : Font.Medium
            color: root.active ? Theme.textPrimary : Theme.textSecondary
            Layout.fillWidth: true
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
