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

        Scope {
            id: clipLoader
            required property var modelData

            readonly property bool wantOpen: ShellState.clipboardOpen && ShellState.clipboardScreen === modelData
            property bool keepAlive: false

            onWantOpenChanged: {
                if (wantOpen) {
                    exitGuard.stop();
                    keepAlive = true;
                } else if (keepAlive) {
                    exitGuard.restart();
                }
            }

            Timer {
                id: exitGuard
                interval: Animations.enabled ? (Animations.expressive + 120) : 32
                repeat: false
                onTriggered: {
                    if (!clipLoader.wantOpen)
                        clipLoader.keepAlive = false;
                }
            }

            LazyLoader {
                active: clipLoader.wantOpen || clipLoader.keepAlive

                component: PanelWindow {
                id: clipWin
                screen: clipLoader.modelData
                color: "transparent"

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "shell:panel"
                WlrLayershell.keyboardFocus: clipLoader.wantOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                property bool revealed: false
                property string filterText: ""
                property int selectedIndex: 0
                property bool confirmWipe: false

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

                onFilteredEntriesChanged: {
                    if (filteredEntries.length === 0)
                        selectedIndex = 0;
                    else if (selectedIndex >= filteredEntries.length)
                        selectedIndex = filteredEntries.length - 1;
                }

                function scrollSelectedIntoView(): void {
                    if (selectedIndex < 0 || selectedIndex >= clipRepeater.count)
                        return;
                    const item = clipRepeater.itemAt(selectedIndex);
                    if (item)
                        clipScroll.ensureVisible(item.y, item.height);
                }

                onSelectedIndexChanged: Qt.callLater(scrollSelectedIntoView)

                Timer {
                    id: wipeConfirmTimer
                    interval: 4000
                    repeat: false
                    onTriggered: clipWin.confirmWipe = false
                }

                Component.onCompleted: {
                    ClipboardService.refresh();
                    Qt.callLater(function() {
                        if (clipLoader.wantOpen) {
                            clipWin.revealed = true;
                            searchField.forceActiveFocus();
                        } else {
                            clipLoader.keepAlive = false;
                        }
                    });
                }

                Connections {
                    target: clipLoader
                    function onWantOpenChanged(): void {
                        clipWin.revealed = clipLoader.wantOpen;
                        if (clipLoader.wantOpen) {
                            clipWin.filterText = "";
                            clipWin.selectedIndex = 0;
                            clipWin.confirmWipe = false;
                            searchField.text = "";
                            ClipboardService.refresh();
                            Qt.callLater(function() { searchField.forceActiveFocus(); });
                        }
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

                Rectangle {
                    id: scrimLayer
                    anchors.fill: parent
                    opacity: clipWin.revealed ? 1.0 : 0.0
                    color: Theme.withAlpha(Theme.isDark ? Qt.color("#05070B") : Qt.color("#0B0E16"), 0.25)

                    onOpacityChanged: {
                        if (!clipWin.revealed && opacity <= 0.01)
                            Qt.callLater(function() {
                                if (!clipLoader.wantOpen)
                                    clipLoader.keepAlive = false;
                            });
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.activeCurve
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: clipLoader.wantOpen
                        onClicked: ShellState.closeClipboard()
                    }

                    Item {
                        id: cardWrap
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 48, 560)
                        height: Math.min(parent.height - 96, 500)

                        opacity: clipWin.revealed ? 1.0 : 0.0
                        transform: [
                            Translate {
                                y: clipWin.revealed ? 0 : 16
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
                                xScale: clipWin.revealed ? 1.0 : 0.94
                                yScale: clipWin.revealed ? 1.0 : 0.94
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
                                        active: clipWin.confirmWipe
                                        text: clipWin.confirmWipe ? "Confirm Wipe?" : "Wipe All"
                                        enabled: ClipboardService.entries.length > 0
                                        onClicked: {
                                            if (!clipWin.confirmWipe) {
                                                clipWin.confirmWipe = true;
                                                wipeConfirmTimer.restart();
                                            } else {
                                                wipeConfirmTimer.stop();
                                                clipWin.confirmWipe = false;
                                                ClipboardService.wipeAll();
                                            }
                                        }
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
                                                text: "Filter clipboard... (Enter copy · Shift+Del / Ctrl+D remove)"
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
                                                    clipScroll.contentY = 0;
                                                }
                                                Keys.onEscapePressed: {
                                                    if (clipWin.confirmWipe)
                                                        clipWin.confirmWipe = false;
                                                    else
                                                        ShellState.closeClipboard();
                                                }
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
                                                // Never hijack plain Delete (used for text editing); use Shift+Del or Ctrl+D
                                                Keys.onPressed: function(event) {
                                                    if ((event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier))
                                                        || (event.key === Qt.Key_D && (event.modifiers & Qt.ControlModifier))) {
                                                        clipWin.removeSelected();
                                                        event.accepted = true;
                                                    }
                                                }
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
                                            id: clipRepeater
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
                                                        textFormat: Text.PlainText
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
    }
}
