import QtQuick
import "../theme"

Item {
    id: root

    default property alias content: container.data
    property bool active: false
    property bool clickable: true
    property int horizontalPadding: Theme.spaceSm + 2
    property int pillRadius: Theme.radiusSm

    signal clicked()
    signal middleClicked()
    signal rightClicked(real mouseX, real mouseY)
    signal wheelDelta(int delta)

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    implicitWidth: container.implicitWidth + horizontalPadding * 2
    implicitHeight: Math.max(24, container.implicitHeight)

    scale: {
        if (!clickable)
            return 1.0;
        if (pressed)
            return Animations.pressScale;
        if (hovered)
            return Animations.hoverScale;
        return 1.0;
    }

    Behavior on scale {
        NumberAnimation {
            duration: Animations.instant
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.curveOvershoot
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.pillRadius
        color: {
            if (!root.clickable)
                return "transparent";
            if (root.pressed)
                return Theme.surfacePressed;
            if (root.active)
                return Theme.accentSoft;
            if (root.hovered)
                return Theme.surfaceHover;
            return "transparent";
        }
        border.width: (root.active || (root.hovered && root.clickable)) ? Theme.borderWidth : 0
        border.color: root.active ? Theme.accentBorder : Theme.borderSubtle

        Behavior on color {
            ColorAnimation {
                duration: Animations.instant
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Animations.instant
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }
    }

    Item {
        id: container
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.horizontalPadding
        anchors.rightMargin: root.horizontalPadding
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton)
                root.clicked();
            else if (mouse.button === Qt.MiddleButton)
                root.middleClicked();
            else if (mouse.button === Qt.RightButton)
                root.rightClicked(mouse.x, mouse.y);
        }
        onWheel: function(wheel) {
            if (wheel.angleDelta.y !== 0)
                root.wheelDelta(wheel.angleDelta.y);
        }
    }
}
