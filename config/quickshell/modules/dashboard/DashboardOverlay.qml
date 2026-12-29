import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: dashboardScope

    Variants {
        model: Quickshell.screens

        Scope {
            id: dashLoader
            required property var modelData

            readonly property bool wantOpen: ShellState.dashboardOpen && ShellState.dashboardScreen === modelData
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
                    if (!dashLoader.wantOpen)
                        dashLoader.keepAlive = false;
                }
            }

            LazyLoader {
                active: dashLoader.wantOpen || dashLoader.keepAlive

                component: PanelWindow {
                id: dashWin
                screen: dashLoader.modelData
                color: "transparent"

                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "shell:panel"
                // OnDemand never steals focus during hover-peek, yet allows clicking
                // inputs (Weather city / Scratchpad) even before pinning.
                WlrLayershell.keyboardFocus: dashLoader.wantOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

                property bool revealed: false

                readonly property bool isDockedBar: Config.bar.style === "docked"
                readonly property int barBottomY: (isDockedBar ? 0 : Config.bar.marginTop) + Config.bar.height
                readonly property int dropGap: Config.dashboard.attachedStyle
                    ? (isDockedBar ? 0 : Math.min(6, Config.dashboard.topGap))
                    : Config.dashboard.topGap
                readonly property int cardTopY: barBottomY + dropGap
                readonly property int cardWidth: Math.min(screen ? (screen.width - 40) : 840, Config.dashboard.width)
                readonly property int cardHeight: Config.dashboard.height

                Component.onCompleted: {
                    Qt.callLater(function() {
                        if (dashLoader.wantOpen) {
                            dashWin.revealed = true;
                            if (ShellState.dashboardPinned)
                                cardContainer.forceActiveFocus();
                        } else {
                            dashLoader.keepAlive = false;
                        }
                    });
                }

                Connections {
                    target: dashLoader
                    function onWantOpenChanged(): void {
                        dashWin.revealed = dashLoader.wantOpen;
                        if (dashLoader.wantOpen && ShellState.dashboardPinned)
                            Qt.callLater(function() { cardContainer.forceActiveFocus(); });
                    }
                }

                Connections {
                    target: ShellState
                    function onDashboardPinnedChanged(): void {
                        if (dashLoader.wantOpen && ShellState.dashboardPinned)
                            Qt.callLater(function() { cardContainer.forceActiveFocus(); });
                    }
                }

                Shortcut {
                    sequence: "Escape"
                    context: Qt.WindowShortcut
                    enabled: dashLoader.wantOpen
                    onActivated: ShellState.closeDashboard()
                }

                anchors {
                    top: true
                    left: true
                    right: true
                }

                // Constant height — never resize Wayland wl_surface mid-animation
                implicitHeight: cardTopY + cardHeight + 20
                exclusiveZone: -1

                Item {
                    id: emptyMask
                    width: 0
                    height: 0
                }

                mask: Region {
                    item: (dashLoader.wantOpen || cardContainer.opacity > 0.02) ? interactiveRegion : emptyMask
                }

                // Interactive ancestor starting cleanly at barBottomY (never overlaps TopBar)
                Item {
                    id: interactiveRegion
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dashWin.barBottomY
                    width: dashWin.cardWidth
                    height: dashWin.dropGap + dashWin.cardHeight + 4

                    HoverHandler {
                        id: panelHover
                        onHoveredChanged: {
                            if (dashLoader.wantOpen)
                                ShellState.setDashboardHover(hovered);
                        }
                    }

                    // GPU-composited dropdown card (unfolds seamlessly beneath the clock)
                    Item {
                        id: cardContainer
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: dashWin.dropGap
                        width: dashWin.cardWidth
                        height: dashWin.cardHeight
                        focus: dashLoader.wantOpen

                        opacity: dashWin.revealed ? 1.0 : 0.0

                        onOpacityChanged: {
                            if (!dashWin.revealed && opacity <= 0.01)
                                Qt.callLater(function() {
                                    if (!dashLoader.wantOpen)
                                        dashLoader.keepAlive = false;
                                });
                        }

                        transform: [
                            Translate {
                                y: dashWin.revealed ? 0 : -26
                                Behavior on y {
                                    NumberAnimation {
                                        duration: Animations.expressive
                                        easing.type: Animations.activeEasingType
                                        easing.bezierCurve: Animations.activeCurve
                                    }
                                }
                            },
                            Scale {
                                origin.x: cardContainer.width / 2
                                origin.y: 0
                                xScale: dashWin.revealed ? 1.0 : 0.96
                                yScale: dashWin.revealed ? 1.0 : 0.90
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
                                duration: Animations.normal
                                easing.type: Animations.activeEasingType
                                easing.bezierCurve: Animations.activeCurve
                            }
                        }

                        Keys.onEscapePressed: ShellState.closeDashboard()

                        GlassSurface {
                            anchors.fill: parent
                            tier: "panel"
                            radius: Theme.radiusLg

                            // Top subtle luminous connector lip when attached to bar
                            Rectangle {
                                visible: Config.dashboard.attachedStyle
                                anchors.top: parent.top
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 72
                                height: 3
                                radius: 2
                                color: Theme.accent
                                opacity: 0.75
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.spaceMd + 2
                                spacing: Theme.spaceMd

                                // HEADER: Expressive gliding tab switcher + Pin / Settings / Close
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spaceSm

                                    GlassSegmentedControl {
                                        Layout.fillWidth: true
                                        currentValue: String(ShellState.dashboardTab)
                                        options: [
                                            { value: "0", label: "Dashboard" },
                                            { value: "1", label: "Media" },
                                            { value: "2", label: "Performance" },
                                            { value: "3", label: "Weather" },
                                            { value: "4", label: "Quick Hub" }
                                        ]
                                        onSelected: function(v) {
                                            ShellState.dashboardTab = parseInt(v, 10);
                                        }
                                    }

                                    GlassButton {
                                        compact: true
                                        active: ShellState.dashboardPinned
                                        text: ShellState.dashboardPinned ? "Pinned" : "Pin"
                                        onClicked: ShellState.toggleDashboardPin(dashLoader.modelData)
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "⚙"
                                        onClicked: {
                                            ShellState.closeDashboard();
                                            ShellState.openSettings(4);
                                        }
                                    }

                                    GlassButton {
                                        compact: true
                                        iconText: "✕"
                                        onClicked: ShellState.closeDashboard()
                                    }
                                }

                                // TAB CONTENT STACK (smooth fade + subtle lift per tab)
                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true

                                    DashboardTab {
                                        anchors.fill: parent
                                        activeTab: ShellState.dashboardTab === 0
                                    }

                                    MediaTab {
                                        anchors.fill: parent
                                        activeTab: ShellState.dashboardTab === 1
                                    }

                                    PerformanceTab {
                                        anchors.fill: parent
                                        activeTab: ShellState.dashboardTab === 2
                                    }

                                    WeatherTab {
                                        anchors.fill: parent
                                        activeTab: ShellState.dashboardTab === 3
                                    }

                                    QuickHubTab {
                                        anchors.fill: parent
                                        activeTab: ShellState.dashboardTab === 4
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
