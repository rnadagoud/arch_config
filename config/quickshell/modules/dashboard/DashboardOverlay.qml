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

        PanelWindow {
            id: dashWin
            required property var modelData

            screen: modelData
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell:panel"
            WlrLayershell.keyboardFocus: (isActiveScreen && ShellState.dashboardPinned)
                ? WlrKeyboardFocus.OnDemand
                : WlrKeyboardFocus.None

            readonly property var targetScreen: ShellState.dashboardScreen || (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
            readonly property bool isActiveScreen: ShellState.dashboardOpen && targetScreen === modelData
            readonly property bool isDockedBar: Config.bar.style === "docked"
            readonly property int barBottomY: (isDockedBar ? 0 : Config.bar.marginTop) + Config.bar.height
            readonly property int dropGap: Config.dashboard.attachedStyle ? (isDockedBar ? 0 : Math.min(6, Config.dashboard.topGap)) : Config.dashboard.topGap
            readonly property int cardTopY: barBottomY + dropGap
            readonly property int cardWidth: Math.min(screen ? (screen.width - 40) : 840, Config.dashboard.width)
            readonly property int cardHeight: Config.dashboard.height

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

            // Input mask only active while open or animating out; passes clicks through when closed
            mask: Region {
                item: (dashWin.isActiveScreen || cardContainer.opacity > 0.02) ? interactiveRegion : emptyMask
            }

            // Interactive ancestor covering BOTH the bar->card hover bridge AND cardContainer
            // so HoverHandler stays true across all descendant buttons, sliders, and text fields.
            Item {
                id: interactiveRegion
                anchors.horizontalCenter: parent.horizontalCenter
                y: dashWin.barBottomY - 4
                width: dashWin.cardWidth
                height: dashWin.dropGap + dashWin.cardHeight + 8

                HoverHandler {
                    id: panelHover
                    onHoveredChanged: {
                        if (dashWin.isActiveScreen || hovered)
                            ShellState.setDashboardHover(hovered);
                    }
                }

                // GPU-composited dropdown card (unfolds seamlessly beneath the clock)
                Item {
                    id: cardContainer
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: dashWin.dropGap + 4
                    width: dashWin.cardWidth
                    height: dashWin.cardHeight

                visible: opacity > 0.01
                opacity: dashWin.isActiveScreen ? 1.0 : 0.0

                transform: [
                    Translate {
                        y: dashWin.isActiveScreen ? 0 : -26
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
                        xScale: dashWin.isActiveScreen ? 1.0 : 0.96
                        yScale: dashWin.isActiveScreen ? 1.0 : 0.90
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

                // Keyboard Escape closes when pinned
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
                                onClicked: ShellState.toggleDashboardPin(dashWin.modelData)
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
