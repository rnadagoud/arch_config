import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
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

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spaceMd

        // Player Switcher Strip (shown when 1+ players exist)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm
            visible: MediaService.players && MediaService.players.length > 0

            Text {
                text: "PLAYERS"
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontMicro
                font.weight: Font.DemiBold
                color: Theme.textMuted
            }

            Repeater {
                model: MediaService.players

                GlassButton {
                    required property var modelData
                    required property int index
                    compact: true
                    text: modelData ? (modelData.identity || `Player ${index + 1}`) : ""
                    active: MediaService.activePlayer === modelData
                    onClicked: {
                        if (modelData && modelData.dbusName)
                            MediaService.selectPlayerByDbusName(modelData.dbusName);
                        else
                            MediaService.selectPlayer(index);
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Main Media Hero Card
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceLg
                spacing: Theme.spaceLg

                // Large Album Art with subtle accent aura
                Rectangle {
                    Layout.preferredWidth: 204
                    Layout.preferredHeight: 204
                    Layout.alignment: Qt.AlignVCenter
                    radius: Theme.radiusLg
                    color: Theme.accentSoft
                    border.width: Theme.borderWidth
                    border.color: MediaService.isPlaying ? Theme.accentBorder : Theme.borderSubtle
                    clip: true

                    Image {
                        id: heroArt
                        anchors.fill: parent
                        source: MediaService.artUrl
                        asynchronous: true
                        sourceSize: Qt.size(408, 408)
                        visible: MediaService.artUrl.length > 0 && status === Image.Ready
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                    }

                    Column {
                        anchors.centerIn: parent
                        visible: heroArt.status !== Image.Ready || MediaService.artUrl.length === 0
                        spacing: 6

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: MediaService.isPlaying ? "♫" : "♪"
                            font.pixelSize: 52
                            color: Theme.accent
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: MediaService.hasPlayer ? MediaService.identity : "No Media"
                            textFormat: Text.PlainText
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textSecondary
                        }
                    }
                }

                // Track Info + Scrubber + Transport
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.spaceSm

                    Item { Layout.fillHeight: true }

                    Text {
                        text: MediaService.hasPlayer ? MediaService.title : "No Active Media Session"
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontTitleLg
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.WordWrap
                    }

                    Text {
                        text: MediaService.hasPlayer
                            ? (MediaService.artist.length > 0 ? MediaService.artist : MediaService.identity)
                            : "Play audio or video in any MPRIS-compatible app to control it here."
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontBody
                        color: Theme.accent
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: MediaService.album.length > 0
                        text: MediaService.album
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    // Scrub slider
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceSm
                        spacing: 2
                        visible: MediaService.hasPlayer && MediaService.length > 0

                        GlassSlider {
                            Layout.fillWidth: true
                            showHeader: false
                            enabled: MediaService.canSeek
                            opacity: MediaService.canSeek ? 1.0 : 0.6
                            from: 0
                            to: Math.max(1, MediaService.length)
                            stepSize: 1
                            decimals: 0
                            value: MediaService.position
                            onMoved: function(v) {
                                if (MediaService.canSeek)
                                    MediaService.seekTo(v);
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: MediaService.formatTime(MediaService.position)
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontMicro
                                color: Theme.textMuted
                            }
                            Item { Layout.fillWidth: true }
                            Text {
                                text: MediaService.formatTime(MediaService.length)
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontMicro
                                color: Theme.textMuted
                            }
                        }
                    }

                    // Transport Controls
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceSm
                        spacing: Theme.spaceSm

                        GlassButton {
                            compact: true
                            iconText: "⇄"
                            active: MediaService.shuffle
                            enabled: MediaService.shuffleSupported
                            onClicked: MediaService.toggleShuffle()
                        }

                        GlassButton {
                            iconText: "⏮"
                            enabled: MediaService.canGoPrevious
                            onClicked: MediaService.previous()
                        }

                        GlassButton {
                            primary: true
                            text: MediaService.isPlaying ? "Pause" : "Play"
                            iconText: MediaService.isPlaying ? "⏸" : "▶"
                            enabled: MediaService.canTogglePlaying
                            onClicked: MediaService.togglePlay()
                        }

                        GlassButton {
                            iconText: "⏭"
                            enabled: MediaService.canGoNext
                            onClicked: MediaService.next()
                        }

                        GlassButton {
                            compact: true
                            text: MediaService.loopState === MprisLoopState.Track ? "1" : "↻"
                            active: MediaService.loopState !== MprisLoopState.None
                            enabled: MediaService.loopSupported
                            onClicked: MediaService.cycleLoop()
                        }

                        Item { Layout.fillWidth: true }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Unified PipeWire Master Output Bar
        GlassSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            tier: "elevated"
            radius: Theme.radiusMd

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spaceMd
                anchors.rightMargin: Theme.spaceMd
                spacing: Theme.spaceMd

                GlassButton {
                    compact: true
                    danger: AudioService.muted
                    text: AudioService.muted ? "Muted" : "Output"
                    iconText: AudioService.volumeGlyph
                    onClicked: AudioService.toggleMute()
                }

                GlassSlider {
                    Layout.fillWidth: true
                    showHeader: false
                    wheelEnabled: true
                    from: 0
                    to: 1.5
                    stepSize: 0.02
                    decimals: 2
                    value: AudioService.volume
                    onMoved: function(v) { AudioService.setVolume(v); }
                }

                Text {
                    text: `${AudioService.volumePercent}%`
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontBody
                    font.weight: Font.DemiBold
                    color: AudioService.muted ? Theme.statusDanger : Theme.textPrimary
                    Layout.preferredWidth: 46
                    horizontalAlignment: Text.AlignRight
                }
            }
        }
    }
}
