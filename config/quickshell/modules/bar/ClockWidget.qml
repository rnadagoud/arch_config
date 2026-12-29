import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

GlassPill {
    id: root

    required property var barScreen

    horizontalPadding: Theme.spaceSm + 2
    pillRadius: Theme.radiusSm

    readonly property bool isHubHere: ShellState.dashboardOpen
        && (ShellState.dashboardScreen === barScreen || (!ShellState.dashboardScreen && Quickshell.screens.length > 0 && Quickshell.screens[0] === barScreen))

    active: isHubHere

    onHoveredChanged: ShellState.setClockHover(hovered, barScreen)
    onClicked: ShellState.toggleDashboardPin(barScreen)

    SystemClock {
        id: sysClock
        precision: Config.bar.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property string timeFormat: {
        if (Config.bar.clock24h)
            return Config.bar.clockShowSeconds ? "HH:mm:ss" : "HH:mm";
        return Config.bar.clockShowSeconds ? "h:mm:ss AP" : "h:mm AP";
    }

    readonly property string dateStr: Qt.formatDateTime(sysClock.date, "ddd, MMM d")
    readonly property string timeStr: Qt.formatDateTime(sysClock.date, timeFormat)

    RowLayout {
        spacing: Theme.spaceSm

        Text {
            visible: Config.bar.clockShowDate
            text: root.dateStr
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontCaption
            font.weight: Font.Medium
            color: Theme.textSecondary
        }

        Rectangle {
            visible: Config.bar.clockShowDate
            width: 3
            height: 3
            radius: 2
            color: Theme.accent
            opacity: 0.85
        }

        Text {
            text: root.timeStr
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontBody
            font.weight: Font.DemiBold
            color: Theme.textPrimary
        }

        Text {
            visible: Config.dashboard.enabled
            text: "▾"
            font.family: Theme.fontSans
            font.pixelSize: Theme.fontMicro
            color: root.isHubHere ? Theme.accent : Theme.textMuted
            rotation: root.isHubHere ? 180 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: Animations.normal
                    easing.type: Animations.activeEasingType
                    easing.bezierCurve: Animations.curveOvershoot
                }
            }
            Behavior on color {
                ColorAnimation { duration: Animations.fast }
            }
        }
    }
}
