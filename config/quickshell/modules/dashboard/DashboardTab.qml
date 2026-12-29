import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../config"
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

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        enabled: ShellState.dashboardOpen && root.activeTab
    }

    // Explicit 3-column bento proportions computed from actual container width
    // so columns NEVER squeeze, collide, or push the calendar off-screen.
    readonly property real gap: Theme.spaceMd
    readonly property real availW: Math.max(0, width - gap * 2)
    readonly property int leftColW: Math.max(195, Math.round(availW * 0.27))
    readonly property int rightColW: Math.max(228, Math.round(availW * 0.32))
    readonly property int centerColW: Math.max(200, Math.round(availW - leftColW - rightColW))

    Row {
        anchors.fill: parent
        spacing: root.gap

        // =================================================================
        // LEFT COLUMN: Clock/Date Hero + Weather Snapshot
        // =================================================================
        ColumnLayout {
            width: root.leftColW
            height: parent.height
            spacing: root.gap

            // Date & Clock Hero Card
            GlassSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(parent.height * 0.44)
                tier: "elevated"
                radius: Theme.radiusMd
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: 2

                    Text {
                        text: Qt.formatDateTime(clock.date, Config.bar.clock24h ? "HH:mm" : "h:mm AP")
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize(30)
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "dddd")
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitle
                        font.weight: Font.DemiBold
                        color: Theme.accent
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        text: Qt.formatDateTime(clock.date, "MMMM d, yyyy")
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.statusSuccess
                        }

                        Text {
                            text: "Up " + SystemMonitorService.uptimeText
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textMuted
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            // Weather Snapshot Card (click -> Weather tab)
            GlassSurface {
                Layout.fillWidth: true
                Layout.fillHeight: true
                tier: "elevated"
                radius: Theme.radiusMd
                interactive: true
                hovered: weatherCardMouse.containsMouse
                clip: true

                MouseArea {
                    id: weatherCardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.dashboardTab = 3
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceSm

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: WeatherService.locationName
                            textFormat: Text.PlainText
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontCaption
                            font.weight: Font.Medium
                            color: Theme.textSecondary
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        Text {
                            text: WeatherService.loading ? "…" : "→"
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontCaption
                            color: Theme.accent
                        }
                    }

                    Item { Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceSm

                        Text {
                            text: WeatherService.conditionIcon
                            font.pixelSize: Theme.fontSize(28)
                            color: Theme.accent
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 1

                            Text {
                                text: WeatherService.ready ? WeatherService.formatTemp(WeatherService.temperature) : "—"
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize(22)
                                font.weight: Font.Bold
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: WeatherService.ready ? WeatherService.conditionText : (WeatherService.errorText || "Loading...")
                                textFormat: Text.PlainText
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        visible: WeatherService.ready
                        text: `Feels ${WeatherService.formatTemp(WeatherService.feelsLike)}  ·  Hum ${WeatherService.humidity}%`
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontMicro
                        color: Theme.textMuted
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // =================================================================
        // CENTER COLUMN: Now Playing + Live Resources Gauges
        // =================================================================
        ColumnLayout {
            width: root.centerColW
            height: parent.height
            spacing: root.gap

            // Now Playing Card
            GlassSurface {
                Layout.fillWidth: true
                Layout.fillHeight: true
                tier: "elevated"
                radius: Theme.radiusMd
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceSm

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs

                        Text {
                            text: MediaService.hasPlayer ? ("NOW PLAYING · " + MediaService.identity.toUpperCase()) : "NOW PLAYING"
                            textFormat: Text.PlainText
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            font.weight: Font.DemiBold
                            color: Theme.textMuted
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        GlassButton {
                            compact: true
                            text: "Studio"
                            onClicked: ShellState.dashboardTab = 1
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spaceMd

                        // Album art / disc placeholder
                        Rectangle {
                            Layout.preferredWidth: 72
                            Layout.preferredHeight: 72
                            Layout.alignment: Qt.AlignVCenter
                            radius: Theme.radiusMd
                            color: Theme.accentSoft
                            border.width: Theme.borderWidth
                            border.color: Theme.accentBorder
                            clip: true

                            Image {
                                id: dashAlbumArt
                                anchors.fill: parent
                                source: MediaService.artUrl
                                asynchronous: true
                                sourceSize: Qt.size(144, 144)
                                visible: MediaService.artUrl.length > 0 && status === Image.Ready
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: dashAlbumArt.status !== Image.Ready || MediaService.artUrl.length === 0
                                text: MediaService.isPlaying ? "♫" : "♪"
                                font.pixelSize: 24
                                color: Theme.accent
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.fillHeight: true
                            spacing: 3

                            Item { Layout.fillHeight: true }

                            Text {
                                text: MediaService.hasPlayer ? MediaService.title : "Nothing Playing"
                                textFormat: Text.PlainText
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontTitle
                                font.weight: Font.DemiBold
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                elide: Text.ElideRight
                            }

                            Text {
                                text: MediaService.hasPlayer
                                    ? (MediaService.artist.length > 0 ? MediaService.artist : MediaService.identity)
                                    : "Start media in Firefox, Spotify, or mpv"
                                textFormat: Text.PlainText
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                Layout.topMargin: 4
                                spacing: 6

                                GlassButton {
                                    compact: true
                                    iconText: "⏮"
                                    enabled: MediaService.canGoPrevious
                                    onClicked: MediaService.previous()
                                }

                                GlassButton {
                                    compact: true
                                    primary: MediaService.isPlaying
                                    iconText: MediaService.isPlaying ? "⏸" : "▶"
                                    text: MediaService.isPlaying ? "Pause" : "Play"
                                    enabled: MediaService.canTogglePlaying
                                    onClicked: MediaService.togglePlay()
                                }

                                GlassButton {
                                    compact: true
                                    iconText: "⏭"
                                    enabled: MediaService.canGoNext
                                    onClicked: MediaService.next()
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }

                    // Slim progress bar
                    Rectangle {
                        Layout.fillWidth: true
                        height: 4
                        radius: 2
                        color: Theme.surfaceHover
                        visible: MediaService.hasPlayer && MediaService.length > 0

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            radius: 2
                            width: MediaService.length > 0
                                ? Math.max(4, parent.width * Math.min(1, MediaService.position / MediaService.length))
                                : 0
                            color: Theme.accent

                            Behavior on width {
                                NumberAnimation { duration: Animations.fast }
                            }
                        }
                    }
                }
            }

            // Resources Snapshot Card (click -> Performance tab)
            GlassSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(parent.height * 0.44)
                tier: "elevated"
                radius: Theme.radiusMd
                interactive: true
                hovered: perfCardMouse.containsMouse
                clip: true

                MouseArea {
                    id: perfCardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.dashboardTab = 2
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceXs

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "RESOURCES"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            font.weight: Font.DemiBold
                            color: Theme.textMuted
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "Details →"
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontMicro
                            color: Theme.accent
                        }
                    }

                    Item {
                        id: gaugeHost
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        readonly property int gaugeCount: SystemMonitorService.hasGpu ? 3 : 2
                        readonly property int adaptiveRing: Math.max(54, Math.min(70, Math.floor(Math.min(height - 22, (width - (gaugeCount - 1) * 10) / gaugeCount))))

                        Row {
                            anchors.centerIn: parent
                            spacing: Math.max(10, Math.floor((gaugeHost.width - gaugeHost.gaugeCount * gaugeHost.adaptiveRing) / (gaugeHost.gaugeCount + 1)))

                            RadialGauge {
                                ringSize: gaugeHost.adaptiveRing
                                value: SystemMonitorService.cpuPercent
                                label: "CPU"
                                sublabel: SystemMonitorService.cpuTemp > 0 ? `${SystemMonitorService.cpuTemp}°C` : ""
                                ringColor: Theme.accent
                            }

                            RadialGauge {
                                ringSize: gaugeHost.adaptiveRing
                                value: SystemMonitorService.memPercent
                                label: "RAM"
                                sublabel: `${SystemMonitorService.memUsedGb.toFixed(1)}G`
                                ringColor: Theme.statusInfo
                            }

                            RadialGauge {
                                visible: SystemMonitorService.hasGpu
                                ringSize: gaugeHost.adaptiveRing
                                value: SystemMonitorService.gpuPercent
                                label: "GPU"
                                sublabel: `${SystemMonitorService.gpuTemp}°C`
                                ringColor: Theme.statusSuccess
                            }
                        }
                    }
                }
            }
        }

        // =================================================================
        // RIGHT COLUMN: Exact-Grid Mini Calendar
        // =================================================================
        MiniCalendar {
            width: root.rightColW
            height: parent.height
        }
    }
}
