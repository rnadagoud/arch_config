import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: overviewScope

    Variants {
        model: Quickshell.screens

        Scope {
            id: ovLoader
            required property var modelData

            readonly property bool wantOpen: ShellState.overviewOpen && ShellState.overviewScreen === modelData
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
                    if (!ovLoader.wantOpen)
                        ovLoader.keepAlive = false;
                }
            }

            LazyLoader {
                active: ovLoader.wantOpen || ovLoader.keepAlive

                component: PanelWindow {
                id: ovWin
                screen: ovLoader.modelData
                color: "transparent"

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "shell:panel"
                WlrLayershell.keyboardFocus: ovLoader.wantOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                property bool revealed: false

                readonly property bool isDockedBar: Config.bar.style === "docked"
                readonly property int barBottomY: (isDockedBar ? 0 : Config.bar.marginTop) + Config.bar.height
                readonly property int topStartY: barBottomY + Config.overview.topGap
                readonly property int gridMaxWidth: Math.min(screen ? Math.round(screen.width * Config.overview.widthFraction) : 1480, screen ? (screen.width - 48) : 1480)
                readonly property int searchPillWidth: Math.min(screen ? (screen.width - 48) : 520, Config.overview.searchWidth)

                property string query: ""
                property var searchResults: []
                property int selectedIndex: 0
                readonly property bool isSearching: query.trim().length > 0

                Component.onCompleted: {
                    Qt.callLater(function() {
                        if (ovLoader.wantOpen) {
                            ovWin.revealed = true;
                            searchInput.forceActiveFocus();
                        } else {
                            ovLoader.keepAlive = false;
                        }
                    });
                }

                Component.onDestruction: {
                    if (!ShellState.overviewOpen)
                        HyprlandService.clearOverviewGeometry();
                }

                Connections {
                    target: ovLoader
                    function onWantOpenChanged(): void {
                        ovWin.revealed = ovLoader.wantOpen;
                        if (ovLoader.wantOpen) {
                            ovWin.query = "";
                            ovWin.searchResults = [];
                            ovWin.selectedIndex = 0;
                            searchInput.text = "";
                            Qt.callLater(function() { searchInput.forceActiveFocus(); });
                        }
                    }
                }

                function scrollSelectedIntoView(): void {
                    if (selectedIndex < 0 || selectedIndex >= resultsRepeater.count)
                        return;
                    const item = resultsRepeater.itemAt(selectedIndex);
                    if (item)
                        resScroll.ensureVisible(item.y, item.height);
                }

                onSelectedIndexChanged: Qt.callLater(scrollSelectedIntoView)

                function updateSearch(newText: string): void {
                    query = newText;
                    searchResults = LauncherService.search(newText);
                    selectedIndex = 0;
                    resScroll.contentY = 0;
                }

                function executeSelected(): void {
                    if (searchResults.length > 0 && selectedIndex >= 0 && selectedIndex < searchResults.length) {
                        const item = searchResults[selectedIndex];
                        ShellState.closeOverview();
                        LauncherService.execute(item);
                    }
                }

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                exclusiveZone: -1

                // Full-screen subtle backdrop scrim (click outside to dismiss)
                Rectangle {
                    id: scrimLayer
                    anchors.fill: parent
                    opacity: ovWin.revealed ? 1.0 : 0.0
                    color: Theme.withAlpha(Theme.isDark ? Qt.color("#05070B") : Qt.color("#0B0E16"), Config.overview.scrimOpacity)

                    onOpacityChanged: {
                        if (!ovWin.revealed && opacity <= 0.01)
                            Qt.callLater(function() {
                                if (!ovLoader.wantOpen)
                                    ovLoader.keepAlive = false;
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
                        enabled: ovLoader.wantOpen
                        onClicked: ShellState.closeOverview()
                    }

                    // =============================================================
                    // FLOATING TOP SEARCH / CALCULATE / RUN PILL (end-4 Signature)
                    // =============================================================
                    Item {
                        id: searchPillWrap
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: ovWin.topStartY
                        width: ovWin.searchPillWidth
                        height: 48

                        opacity: ovWin.revealed ? 1.0 : 0.0
                        transform: [
                            Translate {
                                y: ovWin.revealed ? 0 : -20
                                Behavior on y {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            },
                            Scale {
                                origin.x: searchPillWrap.width / 2
                                origin.y: 0
                                xScale: ovWin.revealed ? 1.0 : 0.94
                                yScale: ovWin.revealed ? 1.0 : 0.94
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
                            NumberAnimation {
                                duration: Animations.fast
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }

                        // Absorb click so backdrop doesn't close
                        MouseArea { anchors.fill: parent }

                        GlassSurface {
                            anchors.fill: parent
                            tier: "panel"
                            radius: Theme.radiusFull
                            highlighted: searchInput.activeFocus && ovWin.isSearching
                            border.color: searchInput.activeFocus ? Theme.accentBorder : Theme.borderStrong

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spaceLg
                                anchors.rightMargin: Theme.spaceMd
                                spacing: Theme.spaceSm + 2

                                // Leading dynamic mode icon (Search / Calc / Run)
                                Text {
                                    text: {
                                        if (ovWin.query.trim().startsWith(">"))
                                            return "󰆍";
                                        if (ovWin.searchResults.length > 0 && ovWin.searchResults[0].kind === "calc")
                                            return "󰪚";
                                        return "󰍉";
                                    }
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: ovWin.isSearching ? Theme.accent : Theme.textSecondary
                                    Behavior on color { ColorAnimation { duration: Animations.fast } }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        visible: searchInput.text.length === 0
                                        text: "Search, calculate or run"
                                        font.family: Theme.fontSans
                                        font.pixelSize: Theme.fontTitle
                                        color: Theme.textMuted
                                        elide: Text.ElideRight
                                    }

                                    TextInput {
                                        id: searchInput
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        clip: true
                                        font.family: Theme.fontSans
                                        font.pixelSize: Theme.fontTitle
                                        color: Theme.textPrimary
                                        selectionColor: Theme.accent
                                        selectedTextColor: Theme.textOnAccent

                                        onTextEdited: ovWin.updateSearch(text)

                                        Keys.onEscapePressed: {
                                            if (text.length > 0) {
                                                text = "";
                                                ovWin.updateSearch("");
                                            } else {
                                                ShellState.closeOverview();
                                            }
                                        }

                                        Keys.onDownPressed: {
                                            if (ovWin.searchResults.length > 0)
                                                ovWin.selectedIndex = (ovWin.selectedIndex + 1) % ovWin.searchResults.length;
                                        }

                                        Keys.onUpPressed: {
                                            if (ovWin.searchResults.length > 0)
                                                ovWin.selectedIndex = (ovWin.selectedIndex - 1 + ovWin.searchResults.length) % ovWin.searchResults.length;
                                        }

                                        Keys.onTabPressed: {
                                            if (ovWin.searchResults.length > 0)
                                                ovWin.selectedIndex = (ovWin.selectedIndex + 1) % ovWin.searchResults.length;
                                        }

                                        Keys.onBacktabPressed: {
                                            if (ovWin.searchResults.length > 0)
                                                ovWin.selectedIndex = (ovWin.selectedIndex - 1 + ovWin.searchResults.length) % ovWin.searchResults.length;
                                        }

                                        Keys.onReturnPressed: ovWin.executeSelected()
                                        Keys.onEnterPressed: ovWin.executeSelected()
                                    }
                                }

                                // Subtle mode hint chips when empty, or Clear button when typing
                                RowLayout {
                                    visible: !ovWin.isSearching
                                    spacing: 4

                                    Rectangle {
                                        width: hintLbl.implicitWidth + 10
                                        height: 22
                                        radius: 11
                                        color: Theme.surfaceElevated
                                        Text {
                                            id: hintLbl
                                            anchors.centerIn: parent
                                            text: "= calc  ·  > run"
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontMicro
                                            color: Theme.textMuted
                                        }
                                    }
                                }

                                GlassButton {
                                    visible: ovWin.isSearching
                                    compact: true
                                    iconText: "󰅖"
                                    onClicked: {
                                        searchInput.text = "";
                                        ovWin.updateSearch("");
                                        searchInput.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }

                    // =============================================================
                    // STAGE 1: LARGE LIVE WORKSPACE OVERVIEW GRID (Empty Query)
                    // =============================================================
                    Item {
                        id: gridStage
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: searchPillWrap.y + searchPillWrap.height + Theme.spaceMd + 2
                        width: ovWin.gridMaxWidth
                        height: wsGrid.implicitHeight

                        readonly property bool shown: ovWin.revealed && !ovWin.isSearching
                        visible: opacity > 0.01
                        enabled: shown
                        opacity: shown ? 1.0 : 0.0

                        transform: [
                            Translate {
                                y: gridStage.shown ? 0 : -18
                                Behavior on y {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            },
                            Scale {
                                origin.x: gridStage.width / 2
                                origin.y: 0
                                xScale: gridStage.shown ? 1.0 : 0.96
                                yScale: gridStage.shown ? 1.0 : 0.94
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
                            NumberAnimation {
                                duration: Animations.fast
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }

                        // Absorb clicks inside the grid card
                        MouseArea { anchors.fill: parent }

                        WorkspaceGrid {
                            id: wsGrid
                            width: parent.width
                            barScreen: ovLoader.modelData
                            liveActive: gridStage.shown
                            onCloseRequested: ShellState.closeOverview()
                        }
                    }

                    // =============================================================
                    // STAGE 2: SEARCH / CALCULATOR / RUN RESULTS PANEL (Typing)
                    // =============================================================
                    Item {
                        id: resultsStage
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: searchPillWrap.y + searchPillWrap.height + Theme.spaceSm + 4
                        width: ovWin.searchPillWidth
                        height: ovWin.searchResults.length > 0
                            ? Math.min(460, resultsCol.implicitHeight + Theme.spaceMd * 2)
                            : 72

                        readonly property bool shown: ovWin.revealed && ovWin.isSearching
                        visible: opacity > 0.01
                        enabled: shown
                        opacity: shown ? 1.0 : 0.0

                        transform: Translate {
                            y: resultsStage.shown ? 0 : -12
                            Behavior on y {
                                NumberAnimation {
                                    duration: Animations.normal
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

                        Behavior on height {
                            NumberAnimation {
                                duration: Animations.fast
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.spatialCurve
                            }
                        }

                        MouseArea { anchors.fill: parent }

                        GlassSurface {
                            anchors.fill: parent
                            tier: "panel"
                            radius: Theme.radiusLg
                            clip: true

                            Text {
                                anchors.centerIn: parent
                                visible: ovWin.searchResults.length === 0
                                text: "No matching apps — prefix > to run a shell command"
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textMuted
                            }

                            ScrollArea {
                                id: resScroll
                                visible: ovWin.searchResults.length > 0
                                anchors.fill: parent
                                anchors.margins: Theme.spaceMd
                                contentWidth: width
                                contentHeight: resultsCol.implicitHeight

                                ColumnLayout {
                                    id: resultsCol
                                    width: resScroll.width
                                    spacing: 4

                                    Repeater {
                                        id: resultsRepeater
                                        model: ovWin.searchResults

                                        GlassSurface {
                                            id: resRow
                                            required property var modelData
                                            required property int index

                                            readonly property bool isSelected: index === ovWin.selectedIndex
                                            readonly property bool isCalc: modelData.kind === "calc"

                                            Layout.fillWidth: true
                                            implicitHeight: isCalc ? 60 : 52
                                            tier: "elevated"
                                            radius: Theme.radiusMd
                                            highlighted: isSelected
                                            interactive: true
                                            hovered: resMouse.containsMouse

                                            MouseArea {
                                                id: resMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onEntered: ovWin.selectedIndex = resRow.index
                                                onClicked: {
                                                    ovWin.selectedIndex = resRow.index;
                                                    ovWin.executeSelected();
                                                }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Theme.spaceMd
                                                anchors.rightMargin: Theme.spaceMd
                                                spacing: Theme.spaceMd

                                                // App icon or semantic glyph badge
                                                Rectangle {
                                                    Layout.preferredWidth: 34
                                                    Layout.preferredHeight: 34
                                                    radius: Theme.radiusSm
                                                    color: resRow.isCalc ? Theme.accentSoft : Theme.surfaceElevated
                                                    border.width: resRow.isCalc ? 1 : 0
                                                    border.color: Theme.accentBorder
                                                    clip: true

                                                    Image {
                                                        id: resIconImg
                                                        anchors.fill: parent
                                                        anchors.margins: 3
                                                        source: resRow.modelData.iconPath || ""
                                                        asynchronous: true
                                                        sourceSize: Qt.size(64, 64)
                                                        visible: (resRow.modelData.iconPath || "").length > 0 && status === Image.Ready
                                                        fillMode: Image.PreserveAspectFit
                                                        smooth: true
                                                        mipmap: true
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        visible: resIconImg.status !== Image.Ready || (resRow.modelData.iconPath || "").length === 0
                                                        text: resRow.modelData.iconGlyph || "󰣆"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 18
                                                        color: resRow.isSelected || resRow.isCalc ? Theme.accent : Theme.textSecondary
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    spacing: 1

                                                    Text {
                                                        text: resRow.modelData.title || ""
                                                        textFormat: Text.PlainText
                                                        font.family: resRow.isCalc ? Theme.fontMono : Theme.fontSans
                                                        font.pixelSize: resRow.isCalc ? Theme.fontTitleLg : Theme.fontBody
                                                        font.weight: resRow.isSelected || resRow.isCalc ? Font.Bold : Font.Medium
                                                        color: resRow.isCalc ? Theme.accent : Theme.textPrimary
                                                        Layout.fillWidth: true
                                                        Layout.minimumWidth: 0
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        text: resRow.modelData.subtitle || ""
                                                        textFormat: Text.PlainText
                                                        font.family: Theme.fontSans
                                                        font.pixelSize: Theme.fontMicro
                                                        color: Theme.textSecondary
                                                        Layout.fillWidth: true
                                                        Layout.minimumWidth: 0
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                // Kind pill badge
                                                Rectangle {
                                                    width: kindLbl.implicitWidth + 12
                                                    height: 20
                                                    radius: 10
                                                    color: resRow.isSelected ? Theme.accent : Theme.surfaceHover

                                                    Text {
                                                        id: kindLbl
                                                        anchors.centerIn: parent
                                                        text: resRow.modelData.kind === "calc" ? "CALC"
                                                            : resRow.modelData.kind === "run" ? "RUN"
                                                            : resRow.modelData.kind === "action" ? "SHELL"
                                                            : "APP"
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: Theme.fontMicro - 1
                                                        font.weight: Font.Bold
                                                        color: resRow.isSelected ? Theme.textOnAccent : Theme.textMuted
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
