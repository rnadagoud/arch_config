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

    RowLayout {
        anchors.fill: parent
        spacing: Theme.spaceMd

        // LEFT COLUMN: Quick Desktop Controls + Audio
        ColumnLayout {
            Layout.preferredWidth: 340
            Layout.fillHeight: true
            spacing: Theme.spaceMd

            // Audio Quick Mixer
            GlassSurface {
                Layout.fillWidth: true
                tier: "elevated"
                radius: Theme.radiusMd
                implicitHeight: audioCol.implicitHeight + Theme.spaceMd * 2

                ColumnLayout {
                    id: audioCol
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceSm

                    Text {
                        text: "AUDIO CONTROLS"
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontMicro
                        font.weight: Font.DemiBold
                        color: Theme.textMuted
                    }

                    GlassSlider {
                        Layout.fillWidth: true
                        wheelEnabled: true
                        label: "Master Output"
                        from: 0; to: 150; stepSize: 2; decimals: 0; suffix: "%"
                        value: AudioService.volumePercent
                        onMoved: function(v) { AudioService.setVolume(v / 100.0); }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceSm

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            danger: AudioService.muted
                            text: AudioService.muted ? "Unmute Output" : "Mute Output"
                            onClicked: AudioService.toggleMute()
                        }

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            danger: AudioService.micMuted
                            text: AudioService.micMuted ? "Unmute Mic" : "Mute Mic"
                            onClicked: AudioService.toggleMicMute()
                        }
                    }
                }
            }

            // Quick Toggles Grid
            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: 2
                rowSpacing: Theme.spaceSm
                columnSpacing: Theme.spaceSm

                GlassButton {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: Config.appearance.darkMode
                    text: Config.appearance.darkMode ? "Dark Glass" : "Light Frost"
                    onClicked: {
                        Config.appearance.darkMode = !Config.appearance.darkMode;
                        Config.save();
                    }
                }

                GlassButton {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: Config.animations.enabled
                    text: Config.animations.enabled ? "Animations On" : "Animations Off"
                    onClicked: {
                        Config.animations.enabled = !Config.animations.enabled;
                        Config.save();
                    }
                }

                GlassButton {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: ShellState.dnd
                    text: ShellState.dnd ? "DND Active" : "Do Not Disturb"
                    onClicked: ShellState.dnd = !ShellState.dnd
                }

                GlassButton {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: ShellState.gamingMode
                    text: ShellState.gamingMode ? "Gaming Mode" : "Normal Mode"
                    onClicked: ShellState.toggleGamingMode()
                }
            }

            // Session Quick Actions
            GlassSurface {
                Layout.fillWidth: true
                tier: "elevated"
                radius: Theme.radiusMd
                implicitHeight: 54

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spaceSm
                    spacing: Theme.spaceXs + 2

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        text: "Lock"
                        onClicked: {
                            ShellState.closeDashboard();
                            Quickshell.execDetached(["loginctl", "lock-session"]);
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        text: "Suspend"
                        onClicked: {
                            ShellState.closeDashboard();
                            Quickshell.execDetached(["systemctl", "suspend"]);
                        }
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        text: "Reload WM"
                        onClicked: Quickshell.execDetached(["hyprctl", "reload"])
                    }

                    GlassButton {
                        Layout.fillWidth: true
                        compact: true
                        danger: true
                        text: "Restart QS"
                        onClicked: Quickshell.execDetached(["systemctl", "--user", "restart", "quickshell.service"])
                    }
                }
            }
        }

        // RIGHT COLUMN: Persistent Live Scratchpad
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
                        text: "SCRATCHPAD"
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontMicro
                        font.weight: Font.DemiBold
                        color: Theme.textMuted
                    }

                    Text {
                        text: ShellState.dashboardPinned ? "· Auto-saved" : "· Click to edit"
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontMicro
                        color: ShellState.dashboardPinned ? Theme.accent : Theme.textMuted
                        Layout.fillWidth: true
                    }

                    GlassButton {
                        compact: true
                        text: "Clear"
                        danger: true
                        enabled: ScratchpadService.text.length > 0
                        onClicked: ScratchpadService.updateText("")
                    }
                }

                GlassSurface {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    tier: "solid"
                    radius: Theme.radiusSm
                    highlighted: noteInput.activeFocus

                    ScrollArea {
                        id: noteScroll
                        anchors.fill: parent
                        anchors.margins: Theme.spaceSm
                        contentWidth: width
                        contentHeight: Math.max(height, noteInput.implicitHeight + 16)

                        Text {
                            visible: noteInput.text.length === 0
                            text: "Jot quick commands, reminders, or snippets here...\n(Saved automatically to ~/.local/state/shell/scratchpad.txt)"
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontBody
                            color: Theme.textMuted
                            wrapMode: Text.WordWrap
                            width: noteScroll.width
                        }

                        TextEdit {
                            id: noteInput
                            width: noteScroll.width
                            height: Math.max(noteScroll.height, implicitHeight)
                            textFormat: TextEdit.PlainText
                            wrapMode: TextEdit.Wrap
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontBody
                            color: Theme.textPrimary
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.textOnAccent
                            selectByMouse: true

                            property bool _syncingFromService: false

                            Component.onCompleted: {
                                _syncingFromService = true;
                                text = ScratchpadService.text;
                                _syncingFromService = false;
                            }

                            Connections {
                                target: ScratchpadService
                                function onTextChanged(): void {
                                    if (noteInput.text !== ScratchpadService.text) {
                                        noteInput._syncingFromService = true;
                                        noteInput.text = ScratchpadService.text;
                                        noteInput._syncingFromService = false;
                                    }
                                }
                            }

                            onTextChanged: {
                                if (!_syncingFromService && text !== ScratchpadService.text)
                                    ScratchpadService.updateText(text);
                            }

                            MouseArea {
                                anchors.fill: parent
                                propagateComposedEvents: true
                                onPressed: function(mouse) {
                                    if (!ShellState.dashboardPinned)
                                        ShellState.dashboardPinned = true;
                                    mouse.accepted = false;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
