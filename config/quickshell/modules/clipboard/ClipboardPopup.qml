import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: clipScope

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: clipWin
            required property var modelData

            screen: modelData
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:panel"
            WlrLayershell.keyboardFocus: isActiveScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            readonly property var focusedMon: HyprlandService.focusedMonitor
            readonly property bool isActiveScreen: {
                if (!ShellState.clipboardOpen)
                    return false;
                if (ShellState.clipboardScreen)
                    return ShellState.clipboardScreen === modelData;
                if (focusedMon && modelData && focusedMon.name === modelData.name)
                    return true;
                return Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData;
            }

            property string filterText: ""
            property int selectedIndex: 0

            readonly property var filteredEntries: {
                const all = ClipboardService.entries;
                const q = filterText.trim().toLowerCase();
                if (!q)
                    return all;
                const out = [];
                for (let i = 0; i < all.length; i++) {
                    if (all[i].preview.toLowerCase().indexOf(q) >= 0)
                        out.push(all[i]);
                }
                return out;
            }

            onIsActiveScreenChanged: {
                if (isActiveScreen) {
                    filterText = "";
                    selectedIndex = 0;
                    searchField.text = "";
                    ClipboardService.refresh();
                    Qt.callLater(function() { searchField.forceActiveFocus(); });
                }
            }

            function pickSelected(): void {
                if (filteredEntries.length > 0 && selectedIndex >= 0 && selectedIndex < filteredEntries.length) {
                    const item = filteredEntries[selectedIndex];
                    ClipboardService.copyEntry(item.rawLine);
                    ShellState.closeClipboard();
                }
            }

            function removeSelected(): void {
                if (filteredEntries.length > 0 && selectedIndex >= 0 && selectedIndex < filteredEntries.length) {
                    ClipboardService.deleteEntry(filteredEntries[selectedIndex].rawLine);
                    if (selectedIndex >= filteredEntries.length - 1)
                        selectedIndex = Math.max(0, filteredEntries.length - 2);
                }
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: -1

            Item { id: emptyMask; width: 0; height: 0 }
            mask: Region {
                item: (clipWin.isActiveScreen || scrimLayer.opacity > 0.02) ? scrimLayer : emptyMask
            }

            Rectangle {
                id: scrimLayer
                anchors.fill: parent
                visible: opacity > 0.01
                opacity: clipWin.isActiveScreen ? 1.0 : 0.0
                color: Theme.withAlpha(Theme.isDark ? Qt.color("#05070B") : Qt.color("#0B0E16"), 0.25)

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.normal
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: clipWin.isActiveScreen
                    onClicked: ShellState.closeClipboard()
                }

                Item {
                    id: cardWrap
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 560)
                    height: Math.min(parent.height - 96, 500)

                    opacity: clipWin.isActiveScreen ? 1.0 : 0.0
                    transform: [
                        Translate {
                            y: clipWin.isActiveScreen ? 0 : 16
                            Behavior on y {
                                NumberAnimation {
                                    duration: Animations.expressive
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.activeCurve
                                }
                            }
                        },
                        Scale {
                            origin.x: cardWrap.width / 2
                            origin.y: cardWrap.height / 2
                            xScale: clipWin.isActiveScreen ? 1.0 : 0.94
                            yScale: clipWin.isActiveScreen ? 1.0 : 0.94
                            Behavior on xScale {
                                NumberAnimation {
                                    duration: Animations.expressive
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.activeCurve
                                }
                            }
                            Behavior on yScale {
                                NumberAnimation {
                                    duration: Animations.expressive
                                    easing.type: Animations.activeEasingType
                                    easing.bezierCurve: Animations.activeCurve
                                }
                            }
                        }
                    ]
                    Behavior on opacity {
                        NumberAnimation { duration: Animations.fast }
                    }

                    MouseArea { anchors.fill: parent }

                    GlassSurface {
                        anchors.fill: parent
                        tier: "panel"
                        radius: Theme.radiusLg
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spaceLg
                            spacing: Theme.spaceMd

                            // HEADER
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spaceSm

                                Text {
                                    text: "󰅌"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 20
                                    color: Theme.accent
                                }

                                Text {
                                    text: "Clipboard History"
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontTitle + 1
                                    font.weight: Font.Bold
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                }

                                GlassButton {
                                    compact: true
                                    danger: true
                                    text: "Wipe All"
                                    enabled: ClipboardService.entries.length > 0
                                    onClicked: ClipboardService.wipeAll()
                                }

                                GlassButton {
                                    compact: true
                                    iconText: "󰅖"
                                    onClicked: ShellState.closeClipboard()
                                }
                            }

                            // FILTER INPUT
                            GlassSurface {
                                Layout.fillWidth: true
                                implicitHeight: 40
                                tier: "elevated"
                                radius: Theme.radiusMd
                                highlighted: searchField.activeFocus

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spaceMd
                                    anchors.rightMargin: Theme.spaceMd
                                    spacing: Theme.spaceSm

                                    Text {
                                        text: "󰍉"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                        color: Theme.textMuted
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            visible: searchField.text.length === 0
                                            text: "Filter clipboard... (Enter copy · Del remove)"
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontBody
                                            color: Theme.textMuted
                                            elide: Text.ElideRight
                                        }

                                        TextInput {
                                            id: searchField
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            clip: true
                                            font.family: Theme.fontSans
                                            font.pixelSize: Theme.fontBody
                                            color: Theme.textPrimary
                                            selectionColor: Theme.accent
                                            selectedTextColor: Theme.textOnAccent

                                            onTextEdited: {
                                                clipWin.filterText = text;
                                                clipWin.selectedIndex = 0;
                                            }
                                            Keys.onEscapePressed: ShellState.closeClipboard()
                                            Keys.onDownPressed: {
                                                if (clipWin.filteredEntries.length > 0)
                                                    clipWin.selectedIndex = (clipWin.selectedIndex + 1) % clipWin.filteredEntries.length;
                                            }
                                            Keys.onUpPressed: {
                                                if (clipWin.filteredEntries.length > 0)
                                                    clipWin.selectedIndex = (clipWin.selectedIndex - 1 + clipWin.filteredEntries.length) % clipWin.filteredEntries.length;
                                            }
                                            Keys.onReturnPressed: clipWin.pickSelected()
                                            Keys.onEnterPressed: clipWin.pickSelected()
                                            Keys.onDeletePressed: clipWin.removeSelected()
                                        }
                                    }
                                }
                            }

                            // EMPTY STATE
                            ColumnLayout {
                                visible: clipWin.filteredEntries.length === 0
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 4

                                Item { Layout.fillHeight: true }
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: "󰅌"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 36
                                    color: Theme.textMuted
                                    opacity: 0.65
                                }
                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: clipWin.filterText.length > 0 ? "No matching clipboard entries" : "Clipboard history is empty"
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontBody
                                    color: Theme.textMuted
                                }
                                Item { Layout.fillHeight: true }
                            }

                            // CLIPBOARD ENTRIES LIST
                            ScrollArea {
                                id: clipScroll
                                visible: clipWin.filteredEntries.length > 0
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                contentWidth: width
                                contentHeight: clipCol.implicitHeight

                                ColumnLayout {
                                    id: clipCol
                                    width: clipScroll.width
                                    spacing: 4

                                    Repeater {
                                        model: clipWin.filteredEntries

                                        GlassSurface {
                                            id: entryRow
                                            required property var modelData
                                            required property int index
                                            readonly property bool isSel: index === clipWin.selectedIndex

                                            Layout.fillWidth: true
                                            implicitHeight: 44
                                            tier: "elevated"
                                            radius: Theme.radiusSm
                                            highlighted: isSel
                                            interactive: true
                                            hovered: rowMouse.containsMouse

                                            MouseArea {
                                                id: rowMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onEntered: clipWin.selectedIndex = entryRow.index
                                                onClicked: {
                                                    clipWin.selectedIndex = entryRow.index;
                                                    clipWin.pickSelected();
                                                }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Theme.spaceMd
                                                anchors.rightMargin: Theme.spaceSm
                                                spacing: Theme.spaceSm

                                                Text {
                                                    text: entryRow.modelData.isImage ? "󰋩" : "󰈙"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 15
                                                    color: entryRow.isSel ? Theme.accent : Theme.textMuted
                                                }

                                                Text {
                                                    text: entryRow.modelData.preview
                                                    font.family: entryRow.modelData.isImage ? Theme.fontMono : Theme.fontSans
                                                    font.pixelSize: Theme.fontBody
                                                    color: Theme.textPrimary
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: "󰅖"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 14
                                                    color: delMouse.containsMouse ? Theme.statusDanger : Theme.textMuted

                                                    MouseArea {
                                                        id: delMouse
                                                        anchors.fill: parent
                                                        anchors.margins: -4
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ClipboardService.deleteEntry(entryRow.modelData.rawLine)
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
        }
    }
}
