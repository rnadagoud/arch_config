import QtQuick
import "../../config"
import "../../theme"
import "../../services"

Item {
    id: root

    readonly property string title: HyprlandService.activeWindowTitle
    readonly property bool hasTitle: title.length > 0

    // Measure un-elided text width cleanly via TextMetrics to eliminate width binding loops
    TextMetrics {
        id: titleMetrics
        font: titleText.font
        text: root.title
    }

    clip: true
    implicitHeight: Math.max(22, Config.bar.height - 12)
    implicitWidth: hasTitle ? Math.min(Config.bar.activeWindowMaxWidth, Math.ceil(titleMetrics.advanceWidth) + 14) : 0
    opacity: hasTitle ? 1.0 : 0.0

    Behavior on implicitWidth {
        enabled: Config.animations.layoutTransitions && Animations.enabled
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
    property string displayedTitle: ""

    Component.onCompleted: displayedTitle = title

    onTitleChanged: {
        if (!Animations.enabled || displayedTitle.length === 0 || title.length === 0) {
            swapAnim.stop();
            displayedTitle = title;
            titleText.opacity = 1.0;
            titleText.yOffset = 0;
            return;
        }
        swapAnim.restart();
    }

    Connections {
        target: Animations
        function onEnabledChanged(): void {
            if (!Animations.enabled) {
                swapAnim.stop();
                root.displayedTitle = root.title;
                titleText.opacity = 1.0;
                titleText.yOffset = 0;
            }
        }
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
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.fontSans
        font.pixelSize: Theme.fontBody
        font.weight: Font.Medium
        color: Theme.textSecondary
    }
}
