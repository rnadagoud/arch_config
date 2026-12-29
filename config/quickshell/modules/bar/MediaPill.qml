import QtQuick
import QtQuick.Layouts
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Item {
    id: root

    readonly property bool shown: Config.bar.showMedia && MediaService.hasPlayer

    clip: true
    visible: shown || opacity > 0.01
    implicitHeight: Math.max(24, Config.bar.height - 10)
    implicitWidth: shown ? Math.min(Config.bar.mediaMaxWidth, mediaPill.implicitWidth) : 0
    opacity: shown ? 1.0 : 0.0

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

    GlassPill {
        id: mediaPill
        anchors.verticalCenter: parent.verticalCenter
        height: parent.height
        clickable: root.shown
        enabled: root.shown
        active: MediaService.isPlaying
        horizontalPadding: Theme.spaceSm
        onClicked: MediaService.togglePlay()
        onMiddleClicked: MediaService.next()
        onWheelDelta: function(delta) {
            if (delta > 0)
                MediaService.previous();
            else
                MediaService.next();
        }

        RowLayout {
            spacing: Theme.spaceXs + 2

            Rectangle {
                width: 7
                height: 7
                radius: 4
                color: MediaService.isPlaying ? Theme.accent : Theme.textMuted

                Behavior on color {
                    ColorAnimation { duration: Animations.fast }
                }
            }

            Text {
                text: MediaService.summary
                textFormat: Text.PlainText
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontCaption
                font.weight: Font.Medium
                color: Theme.textPrimary
                elide: Text.ElideRight
                Layout.maximumWidth: Math.max(80, Config.bar.mediaMaxWidth - 36)
            }
        }
    }
}
