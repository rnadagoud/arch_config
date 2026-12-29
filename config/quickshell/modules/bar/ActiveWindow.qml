import QtQuick
import "../../config"
import "../../theme"
import "../../services"

Item {
    id: root

    readonly property string title: HyprlandService.activeWindowTitle
    readonly property bool hasTitle: title.length > 0

    clip: true
    implicitHeight: Math.max(22, Config.bar.height - 12)
    implicitWidth: hasTitle ? Math.min(Config.bar.activeWindowMaxWidth, titleText.implicitWidth + 12) : 0
    opacity: hasTitle ? 1.0 : 0.0

    Behavior on implicitWidth {
        enabled: Config.animations.layoutTransitions
        NumberAnimation {
            duration: Animations.normal
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.spatialCurve
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Animations.fast
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.activeCurve
        }
    }

    // Subtle slide + fade whenever the active window changes
    property string displayedTitle: title
    onTitleChanged: {
        if (!Animations.enabled) {
            displayedTitle = title;
            return;
        }
        swapAnim.restart();
    }

    SequentialAnimation {
        id: swapAnim
        ParallelAnimation {
            NumberAnimation {
                target: titleText
                property: "opacity"
                to: 0.0
                duration: Math.max(16, Math.round(Animations.instant * 0.65))
            }
            NumberAnimation {
                target: titleText
                property: "yOffset"
                to: -4
                duration: Math.max(16, Math.round(Animations.instant * 0.65))
            }
        }
        ScriptAction {
            script: {
                root.displayedTitle = root.title;
                titleText.yOffset = 5;
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: titleText
                property: "opacity"
                to: 1.0
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
            NumberAnimation {
                target: titleText
                property: "yOffset"
                to: 0
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }
    }

    Text {
        id: titleText
        property real yOffset: 0

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 4
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: yOffset

        text: root.displayedTitle
        elide: Text.ElideRight
        font.family: Theme.fontSans
        font.pixelSize: Theme.fontBody
        font.weight: Font.Medium
        color: Theme.textSecondary
    }
}
