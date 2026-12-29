import QtQuick
import "../theme"

Flickable {
    id: root

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickDeceleration: 3500
    maximumFlickVelocity: 2400

    Rectangle {
        id: scrollbar
        visible: root.contentHeight > root.height
        anchors.right: parent.right
        anchors.rightMargin: 2
        width: 4
        radius: 2
        y: root.contentHeight > 0 ? (root.contentY / root.contentHeight) * root.height : 0
        height: root.contentHeight > 0 ? Math.max(28, (root.height / root.contentHeight) * root.height) : 0
        color: Theme.borderStrong
        opacity: root.moving ? 0.85 : 0.25

        Behavior on opacity {
            NumberAnimation { duration: Animations.fast }
        }
    }
}
