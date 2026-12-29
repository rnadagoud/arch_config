import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: osdScope

    property bool visibleNow: false
    property string osdIcon: "󰕾"
    property string osdLabel: "Volume"
    property real osdFraction: 0.0
    property string osdValueText: "0%"
    property bool osdAlert: false
    property bool osdBoost: false

    // Suppress initial PipeWire hydration burst on shell startup
    property bool initialized: false
    Timer {
        interval: 900
        running: true
        repeat: false
        onTriggered: osdScope.initialized = true
    }

    Timer {
        id: hideTimer
        interval: Math.max(600, Config.osd.timeoutMs)
        repeat: false
        onTriggered: osdScope.visibleNow = false
    }

    function showOsd(icon: string, label: string, frac: real, valueText: string, alert: bool, boost: bool): void {
        if (!Config.osd.enabled)
            return;
        osdIcon = icon;
        osdLabel = label;
        osdFraction = Math.max(0, Math.min(1.0, frac));
        osdValueText = valueText;
        osdAlert = alert;
        osdBoost = boost;
        visibleNow = true;
        hideTimer.restart();
    }

    Connections {
        target: AudioService
        function onVolumePercentChanged(): void {
            if (!osdScope.initialized || !AudioService.ready)
                return;
            const pct = AudioService.volumePercent;
            osdScope.showOsd(
                AudioService.volumeGlyph,
                AudioService.muted ? "Muted" : "Volume",
                Math.min(1.0, pct / 100.0),
                AudioService.muted ? "MUTE" : `${pct}%`,
                AudioService.muted,
                pct > 100
            );
        }
        function onMutedChanged(): void {
            if (!osdScope.initialized || !AudioService.ready)
                return;
            const pct = AudioService.volumePercent;
            osdScope.showOsd(
                AudioService.volumeGlyph,
                AudioService.muted ? "Output Muted" : "Output Active",
                AudioService.muted ? 0 : Math.min(1.0, pct / 100.0),
                AudioService.muted ? "MUTE" : `${pct}%`,
                AudioService.muted,
                pct > 100
            );
        }
        function onMicMutedChanged(): void {
            if (!osdScope.initialized || !AudioService.micReady)
                return;
            osdScope.showOsd(
                AudioService.micMuted ? "󰍭" : "󰍬",
                AudioService.micMuted ? "Mic Muted" : "Mic Live",
                AudioService.micMuted ? 0.0 : Math.min(1.0, AudioService.micVolumePercent / 100.0),
                AudioService.micMuted ? "OFF" : `${AudioService.micVolumePercent}%`,
                AudioService.micMuted,
                false
            );
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: osdWin
            required property var modelData

            screen: modelData
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:osd"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property var focusedMon: HyprlandService.focusedMonitor
            readonly property bool isTarget: {
                if (focusedMon && modelData && focusedMon.name === modelData.name)
                    return true;
                return !focusedMon && Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData;
            }
            readonly property bool shown: isTarget && osdScope.visibleNow

            anchors {
                bottom: true
                left: true
                right: true
            }

            implicitHeight: 112
            exclusiveZone: -1

            // Always click-through
            Item { id: emptyMask; width: 0; height: 0 }
            mask: Region { item: emptyMask }

            Item {
                id: pillWrap
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 44
                width: 276
                height: 54

                visible: opacity > 0.01
                opacity: osdWin.shown ? 1.0 : 0.0

                transform: [
                    Translate {
                        y: osdWin.shown ? 0 : 18
                        Behavior on y {
                            NumberAnimation {
                                duration: Animations.normal
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }
                    },
                    Scale {
                        origin.x: pillWrap.width / 2
                        origin.y: pillWrap.height
                        xScale: osdWin.shown ? 1.0 : 0.93
                        yScale: osdWin.shown ? 1.0 : 0.93
                        Behavior on xScale {
                            NumberAnimation {
                                duration: Animations.normal
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }
                        Behavior on yScale {
                            NumberAnimation {
                                duration: Animations.normal
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }
                    }
                ]

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.fast
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }

                GlassSurface {
                    anchors.fill: parent
                    tier: "panel"
                    radius: Theme.radiusFull
                    border.color: osdScope.osdAlert ? Theme.withAlpha(Theme.statusDanger, 0.55) : Theme.borderStrong

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spaceLg
                        anchors.rightMargin: Theme.spaceLg
                        spacing: Theme.spaceMd

                        Text {
                            text: osdScope.osdIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 20
                            color: osdScope.osdAlert ? Theme.statusDanger
                                 : osdScope.osdBoost ? Theme.statusWarning
                                 : Theme.accent
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: osdScope.osdLabel
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontCaption
                                    font.weight: Font.DemiBold
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: osdScope.osdValueText
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontCaption
                                    font.weight: Font.Bold
                                    color: osdScope.osdAlert ? Theme.statusDanger
                                         : osdScope.osdBoost ? Theme.statusWarning
                                         : Theme.textSecondary
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                height: 6
                                radius: 3
                                color: Theme.surfaceHover

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    radius: 3
                                    width: Math.max(osdScope.osdFraction > 0 ? 6 : 0, parent.width * osdScope.osdFraction)
                                    color: osdScope.osdAlert ? Theme.statusDanger
                                         : osdScope.osdBoost ? Theme.statusWarning
                                         : Theme.accent

                                    Behavior on width {
                                        NumberAnimation {
                                            duration: Animations.instant
                                            easing.type: Animations.activeEasingType
                                            easing.bezierCurve: Animations.spatialCurve
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
