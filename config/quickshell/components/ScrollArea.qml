import QtQuick
import "../theme"

Flickable {
    id: root

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickDeceleration: 3500
    maximumFlickVelocity: 2400

    function ensureVisible(itemY: real, itemHeight: real): void {
        if (contentHeight <= height)
            return;
        const maxY = Math.max(0, contentHeight - height);
        if (itemY < contentY)
            contentY = Math.max(0, itemY);
        else if (itemY + itemHeight > contentY + height)
            contentY = Math.min(maxY, itemY + itemHeight - height);
    }

    Rectangle {
        id: scrollbar
        z: 999
        visible: root.contentHeight > root.height + 1
        x: root.contentX + Math.max(0, root.width - width - 2)
        width: 4
        radius: 2
        readonly property real maxScroll: Math.max(1, root.contentHeight - root.height)
        readonly property real scrollFrac: Math.max(0, Math.min(1, root.contentY / maxScroll))
        height: root.contentHeight > 0
            ? Math.min(root.height, Math.max(28, (root.height / root.contentHeight) * root.height))
            : 0
        y: root.contentY + scrollFrac * Math.max(0, root.height - height)
        color: Theme.borderStrong
        opacity: root.moving ? 0.85 : 0.28

        Behavior on opacity {
            NumberAnimation { duration: Animations.fast }
        }
    }
}
