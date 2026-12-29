import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

// Minimal, strictly read-only system status cluster on the right side of the bar.
// Clicking anywhere opens the Right-Side Control Center sidebar for all interactions.
GlassPill {
    id: root

    required property var barScreen

    readonly property bool isDrawerHere: ShellState.controlCenterOpen
        && (ShellState.controlCenterScreen === barScreen || (!ShellState.controlCenterScreen && Quickshell.screens.length > 0 && Quickshell.screens[0] === barScreen))

    active: isDrawerHere
    horizontalPadding: Theme.spaceSm + 2
    pillRadius: Theme.radiusSm

    onClicked: ShellState.toggleControlCenter(barScreen)

    RowLayout {
        spacing: Theme.spaceSm + 1

        // Active contextual mode badges (only shown when active to keep bar ultra-minimal)
        Text {
            visible: ShellState.gamingMode
            text: "󰊗"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 1
            color: Theme.statusSuccess
        }

        Text {
            visible: NightLightService.active
            text: "󰖔"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 1
            color: Theme.statusWarning
        }

        Text {
            visible: ShellState.dnd
            text: "󰂛"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 1
            color: Theme.accent
        }

        // Network state (Ethernet / Wi-Fi / Offline)
        Text {
            text: {
                if (!NetworkService.connected)
                    return "󰤭";
                if (NetworkService.connectionType === "ethernet")
                    return "󰈀";
                return "󰤨";
            }
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 2
            color: NetworkService.connected ? Theme.textPrimary : Theme.textMuted

            Behavior on color { ColorAnimation { duration: Animations.fast } }
        }

        // Bluetooth state (Connected / On / Off)
        Text {
            visible: BluetoothService.available
            text: BluetoothService.connectedCount > 0 ? "󰂱"
                : BluetoothService.powered ? "󰂯"
                : "󰂲"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 2
            color: BluetoothService.connectedCount > 0 ? Theme.accent
                 : BluetoothService.powered ? Theme.textPrimary
                 : Theme.textMuted
            opacity: BluetoothService.powered ? 1.0 : 0.55

            Behavior on color { ColorAnimation { duration: Animations.fast } }
            Behavior on opacity { NumberAnimation { duration: Animations.fast } }
        }

        // Audio output state (Read-only icon)
        Text {
            visible: Config.bar.showAudio && AudioService.ready
            text: AudioService.volumeGlyph
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 2
            color: AudioService.muted ? Theme.statusDanger : Theme.textPrimary

            Behavior on color { ColorAnimation { duration: Animations.fast } }
        }

        // Microphone state (Read-only icon)
        Text {
            visible: Config.bar.showAudio && AudioService.micReady
            text: AudioService.micMuted ? "󰍭" : "󰍬"
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontBody + 1
            color: AudioService.micMuted ? Theme.statusDanger : Theme.textPrimary
            opacity: AudioService.micMuted ? 0.9 : 0.85

            Behavior on color { ColorAnimation { duration: Animations.fast } }
        }

        // Unread notification indicator dot (minimal)
        Rectangle {
            visible: NotifService.count > 0 && !ShellState.dnd
            width: 6
            height: 6
            radius: 3
            color: Theme.accent
        }
    }
}
