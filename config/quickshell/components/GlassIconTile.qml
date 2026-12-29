import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: root

    property string iconText: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool alertState: false
    property bool hasPicker: false
    property bool clickOpensPicker: false

    signal clicked()
    signal pickerRequested()

    readonly property bool bodyHovered: tileHover.hovered
    readonly property bool bodyPressed: bodyMouse.pressed

    HoverHandler {
        id: tileHover
    }

    implicitWidth: 76
    implicitHeight: 84

    scale: bodyPressed ? Animations.pressScale
         : bodyHovered ? Animations.hoverScale
         : 1.0

    Behavior on scale {
        NumberAnimation {
            duration: Animations.instant
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.curveOvershoot
        }
    }

    GlassSurface {
        anchors.fill: parent
        tier: "elevated"
        radius: Theme.radiusMd
        color: {
            if (root.alertState) {
                return root.bodyPressed ? Theme.withAlpha(Theme.statusDanger, 0.30)
                     : root.bodyHovered ? Theme.withAlpha(Theme.statusDanger, 0.22)
                     : Theme.withAlpha(Theme.statusDanger, 0.14);
            }
            if (root.active) {
                return root.bodyPressed ? Theme.withAlpha(Theme.accent, 0.34)
                     : root.bodyHovered ? Theme.withAlpha(Theme.accent, 0.27)
                     : Theme.accentSoft;
            }
            if (root.bodyPressed)
                return Theme.surfacePressed;
            if (root.bodyHovered)
                return Theme.surfaceHover;
            return Theme.surfaceElevated;
        }
        border.color: {
            if (root.alertState)
                return Theme.withAlpha(Theme.statusDanger, 0.50);
            if (root.active)
                return Theme.accentBorder;
            if (root.bodyHovered)
                return Theme.borderStrong;
            return Theme.borderSubtle;
        }
    }

    // Main tile click area (left click toggles or opens picker; right click opens picker if available)
    MouseArea {
        id: bodyMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton && root.hasPicker) {
                root.pickerRequested();
            } else if (root.clickOpensPicker && root.hasPicker) {
                root.pickerRequested();
            } else {
                root.clicked();
            }
        }
    }

    // Centered Large Icon + Compact Label + Subtitle (zero switches)
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spaceSm + 1
        spacing: 2

        Item { Layout.fillHeight: true }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: root.iconText
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize(24)
            color: root.alertState ? Theme.statusDanger
                 : root.active ? Theme.accent
                 : Theme.textMuted

            Behavior on color {
                ColorAnimation { duration: Animations.fast }
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.title
            textFormat: Text.PlainText
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontCaption
            font.weight: root.active ? Font.DemiBold : Font.Medium
            color: root.alertState ? Theme.statusDanger
                 : root.active ? Theme.textPrimary
                 : Theme.textSecondary
            elide: Text.ElideRight

            Behavior on color {
                ColorAnimation { duration: Animations.fast }
            }
        }

        Text {
            visible: root.subtitle.length > 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.subtitle
            textFormat: Text.PlainText
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontMicro
            renderType: Text.NativeRendering
            color: root.active ? Theme.textSecondary : Theme.textMuted
            elide: Text.ElideRight
        }

        Item { Layout.fillHeight: true }
    }

    // Expandable Picker Chevron Button (top-right corner)
    Rectangle {
        id: pickerBtn
        visible: root.hasPicker
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 5
        width: 22
        height: 22
        radius: 11
        color: pickerMouse.pressed ? Theme.surfacePressed
             : pickerMouse.containsMouse ? Theme.surfaceHover
             : "transparent"

        Behavior on color {
            ColorAnimation { duration: Animations.instant }
        }

        Text {
            anchors.centerIn: parent
            text: "󰅂"
            font.family: Theme.fontIcon
            font.pixelSize: 13
            color: pickerMouse.containsMouse ? Theme.textPrimary
                 : root.active ? Theme.accent
                 : Theme.textMuted
            Behavior on color { ColorAnimation { duration: Animations.instant } }
        }

        MouseArea {
            id: pickerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pickerRequested()
        }
    }
}
