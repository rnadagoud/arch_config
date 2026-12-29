import QtQuick
import QtQuick.Layouts
import "../theme"

Item {
    id: root

    property string text: ""
    property string iconText: ""
    property bool primary: false
    property bool active: false
    property bool compact: false
    property bool danger: false

    signal clicked()

    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool pressed: mouseArea.pressed

    implicitWidth: contentRow.implicitWidth + (compact ? Theme.spaceMd * 1.4 : Theme.spaceLg * 1.5)
    implicitHeight: compact ? 28 : 34
    opacity: enabled ? 1.0 : 0.45

    scale: {
        if (!enabled)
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

    GlassSurface {
        anchors.fill: parent
        tier: root.primary ? "accent" : "elevated"
        interactive: root.enabled
        hovered: root.hovered
        pressed: root.pressed
        highlighted: root.active
        radius: root.compact ? Theme.radiusSm : Theme.radiusMd
        color: {
            if (root.danger) {
                if (root.pressed)
                    return Theme.withAlpha(Theme.statusDanger, 0.34);
                if (root.hovered)
                    return Theme.withAlpha(Theme.statusDanger, 0.22);
                return Theme.withAlpha(Theme.statusDanger, 0.14);
            }
            if (root.primary)
                return root.pressed ? Theme.mix(Theme.accent, Theme.textPrimary, 0.14)
                     : root.hovered ? Theme.mix(Theme.accent, Theme.textPrimary, 0.07)
                     : Theme.accent;
            if (root.pressed)
                return Theme.surfacePressed;
            if (root.active)
                return Theme.accentSoft;
            if (root.hovered)
                return Theme.surfaceHover;
            return Theme.surfaceElevated;
        }
        border.color: root.danger ? Theme.withAlpha(Theme.statusDanger, 0.45)
                    : root.primary ? Theme.accent
                    : root.active ? Theme.accentBorder
                    : root.hovered ? Theme.borderStrong
                    : Theme.borderSubtle
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: Theme.spaceXs + 2

        Text {
            visible: root.iconText.length > 0
            text: root.iconText
            font.family: Theme.fontIcon
            font.pixelSize: root.compact ? Theme.fontBody + 1 : Theme.fontTitle + 1
            font.weight: Font.Medium
            color: root.primary ? Theme.textOnAccent
                 : root.danger ? Theme.statusDanger
                 : root.active ? Theme.accent
                 : Theme.textPrimary
        }

        Text {
            visible: root.text.length > 0
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.fontSans
            font.pixelSize: root.compact ? Theme.fontCaption : Theme.fontBody
            font.weight: Font.Medium
            color: root.primary ? Theme.textOnAccent
                 : root.danger ? Theme.statusDanger
                 : root.active ? Theme.accent
                 : Theme.textPrimary
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
