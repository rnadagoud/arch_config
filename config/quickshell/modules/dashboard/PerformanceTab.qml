import QtQuick
import QtQuick.Layouts
import "../../theme"
import "../../services"
import "../../components"

Item {
    id: root
    property bool activeTab: false

    visible: opacity > 0.01
    opacity: activeTab ? 1.0 : 0.0

    transform: Translate {
        y: root.activeTab ? 0 : 8
        Behavior on y {
            NumberAnimation {
                duration: Animations.fast
                easing.type: Animations.activeEasingType
                easing.bezierCurve: Animations.activeCurve
            }
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Animations.fast
            easing.type: Animations.activeEasingType
            easing.bezierCurve: Animations.activeCurve
        }
    }

    GridLayout {
        anchors.fill: parent
        columns: 2
        rowSpacing: Theme.spaceMd
        columnSpacing: Theme.spaceMd

        // CARD 1: CPU + PER-CORE BARS
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "CPU"
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                    }

                    Text {
                        visible: SystemMonitorService.cpuTemp > 0
                        text: `${SystemMonitorService.cpuTemp}°C`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontCaption
                        color: SystemMonitorService.cpuTemp > 80 ? Theme.statusDanger : Theme.textSecondary
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: `${Math.round(SystemMonitorService.cpuPercent)}%`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.Bold
                        color: Theme.accent
                    }
                }

                SparklineChart {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: SystemMonitorService.cpuHistory
                    lineColor: Theme.accent
                }

                // Per-core mini bar equalizer (in-place ListModel stops delegate churn)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    spacing: 3
                    visible: SystemMonitorService.cpuCoreModel.count > 0

                    Repeater {
                        model: SystemMonitorService.cpuCoreModel

                        Item {
                            required property int usage
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.fill: parent
                                radius: 2
                                color: Theme.surfaceHover
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: Math.max(3, parent.height * (Math.min(100, Math.max(0, usage)) / 100.0))
                                radius: 2
                                color: usage > 85 ? Theme.statusDanger
                                     : usage > 60 ? Theme.statusWarning
                                     : Theme.accent

                                Behavior on height {
                                    NumberAnimation { duration: Animations.normal; easing.type: Animations.activeEasingType; easing.bezierCurve: Animations.activeCurve }
                                }
                            }
                        }
                    }
                }

                Text {
                    text: `Load avg: ${SystemMonitorService.loadAvg}`
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontMicro
                    color: Theme.textMuted
                }
            }
        }

        // CARD 2: GPU TELEMETRY (NVIDIA GTX 1660 Ti)
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: SystemMonitorService.hasGpu ? SystemMonitorService.gpuName : "GPU"
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: SystemMonitorService.hasGpu
                        text: `${SystemMonitorService.gpuTemp}°C`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontCaption
                        color: SystemMonitorService.gpuTemp > 80 ? Theme.statusDanger : Theme.textSecondary
                    }

                    Text {
                        text: SystemMonitorService.hasGpu ? `${Math.round(SystemMonitorService.gpuPercent)}%` : "N/A"
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.Bold
                        color: Theme.statusSuccess
                    }
                }

                SparklineChart {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: SystemMonitorService.gpuHistory
                    lineColor: Theme.statusSuccess
                }

                // VRAM Progress Bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3
                    visible: SystemMonitorService.hasGpu && SystemMonitorService.gpuVramTotalMb > 0

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: `VRAM ${SystemMonitorService.gpuVramUsedMb} / ${SystemMonitorService.gpuVramTotalMb} MB`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                        }
                        Text {
                            text: `${SystemMonitorService.gpuPowerW.toFixed(0)}W · ${SystemMonitorService.gpuClockMhz} MHz`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textMuted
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
                            width: Math.max(6, parent.width * Math.min(1, SystemMonitorService.gpuVramUsedMb / Math.max(1, SystemMonitorService.gpuVramTotalMb)))
                            color: Theme.statusSuccess

                            Behavior on width {
                                NumberAnimation { duration: Animations.normal; easing.type: Animations.activeEasingType; easing.bezierCurve: Animations.activeCurve }
                            }
                        }
                    }
                }
            }
        }

        // CARD 3: MEMORY, SWAP & ROOT DISK
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Memory"
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                    }

                    Text {
                        text: `${SystemMonitorService.memUsedGb.toFixed(1)} / ${SystemMonitorService.memTotalGb.toFixed(1)} GB`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: `${Math.round(SystemMonitorService.memPercent)}%`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.Bold
                        color: Theme.statusInfo
                    }
                }

                SparklineChart {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: SystemMonitorService.memHistory
                    lineColor: Theme.statusInfo
                }

                // Disk / bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: `Disk (/) ${SystemMonitorService.diskUsedGb.toFixed(0)} / ${SystemMonitorService.diskTotalGb.toFixed(0)} GB`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                        }
                        Text {
                            visible: SystemMonitorService.swapTotalGb > 0
                            text: `Swap ${SystemMonitorService.swapUsedGb.toFixed(1)}G`
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textMuted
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
                            width: Math.max(6, parent.width * Math.min(1, SystemMonitorService.diskPercent / 100.0))
                            color: SystemMonitorService.diskPercent > 88 ? Theme.statusDanger : Theme.statusInfo

                            Behavior on width {
                                NumberAnimation { duration: Animations.normal }
                            }
                        }
                    }
                }
            }
        }

        // CARD 4: NETWORK THROUGHPUT
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceSm

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Network"
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                    }

                    Text {
                        text: `↓ ${SystemMonitorService.formatRate(SystemMonitorService.netRxBps)}`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontCaption
                        font.weight: Font.DemiBold
                        color: Theme.statusWarning
                    }

                    Text {
                        text: `↑ ${SystemMonitorService.formatRate(SystemMonitorService.netTxBps)}`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                    }
                }

                SparklineChart {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: SystemMonitorService.netRxHistory
                    autoScale: true
                    lineColor: Theme.statusWarning
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: `Uptime: ${SystemMonitorService.uptimeText}`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontMicro
                        color: Theme.textMuted
                        Layout.fillWidth: true
                    }

                    GlassButton {
                        compact: true
                        text: "Poll Now"
                        onClicked: SystemMonitorService.pollNow()
                    }
                }
            }
        }
    }
}
