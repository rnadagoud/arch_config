import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Scope {
    id: barScope

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWin
            required property var modelData

            screen: modelData
            color: "transparent"
            visible: ShellState.barVisible || barFrame.opacity > 0.01

            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "shell:bar"

            readonly property bool isDocked: Config.bar.style === "docked"
            readonly property bool isIslands: Config.bar.style === "islands"
            readonly property int topGap: isDocked ? 0 : Config.bar.marginTop
            readonly property int sideGap: isDocked ? 0 : Config.bar.marginHorizontal
            readonly property int barH: Config.bar.height
            readonly property int sideMaxWidth: Math.max(
                140,
                Math.floor((barFrame.width - (Config.bar.showClock ? centerIsland.width : 0)) / 2) - 12
            )

            anchors {
                top: true
                left: true
                right: true
            }

            // Keep layer surface height constant so Wayland/NVIDIA never reallocates
            // buffers or re-tiles windows every frame during bar hide/show animation.
            implicitHeight: barH + topGap
            exclusiveZone: ShellState.barVisible ? (barH + topGap) : 0

            Item {
                id: emptyMaskItem
                width: 0
                height: 0
            }

            mask: Region {
                item: ShellState.barVisible ? barFrame : emptyMaskItem
            }

            // GPU-composited slide + fade when toggling bar visibility
            Item {
                id: barFrame
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: barWin.sideGap
                anchors.rightMargin: barWin.sideGap
                y: barWin.topGap
                height: barWin.barH
                opacity: ShellState.barVisible ? 1.0 : 0.0

                transform: Translate {
                    y: ShellState.barVisible ? 0 : -(barWin.barH + barWin.topGap + 8)
                    Behavior on y {
                        NumberAnimation {
                            duration: Animations.expressive
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.activeCurve
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Animations.normal
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }

                // Unified backdrop (visible in "floating" and "docked" modes)
                GlassSurface {
                    id: unifiedBg
                    anchors.fill: parent
                    tier: "bar"
                    visible: opacity > 0.01
                    opacity: barWin.isIslands ? 0.0 : 1.0
                    radius: barWin.isDocked ? 0 : Theme.radiusMd
                    border.width: barWin.isDocked ? 0 : Theme.borderWidth

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.activeCurve
                        }
                    }

                    // Bottom hairline for docked mode
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Theme.borderWidth
                        color: Theme.borderSubtle
                        visible: barWin.isDocked
                    }
                }

                // LEFT ISLAND / SECTION
                GlassSurface {
                    id: leftIsland
                    readonly property bool hasLeftContent: Config.bar.showWorkspaces
                        || (Config.bar.showActiveWindow && HyprlandService.activeWindowTitle.length > 0)
                    visible: hasLeftContent
                    clip: true
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    width: Math.min(barWin.sideMaxWidth, leftRow.implicitWidth + Config.bar.paddingHorizontal * 2)
                    tier: "bar"
                    radius: barWin.isIslands ? Theme.radiusMd : 0
                    color: barWin.isIslands ? Theme.surfaceBar : "transparent"
                    border.width: barWin.isIslands ? Theme.borderWidth : 0

                    Behavior on width {
                        enabled: Config.animations.layoutTransitions
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.spatialCurve
                        }
                    }

                    RowLayout {
                        id: leftRow
                        anchors.left: parent.left
                        anchors.leftMargin: Config.bar.paddingHorizontal
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.max(0, parent.width - Config.bar.paddingHorizontal * 2))
                        height: parent.height - 6
                        spacing: Config.bar.islandSpacing

                        Workspaces {
                            visible: Config.bar.showWorkspaces
                            barScreen: barWin.modelData
                            Layout.alignment: Qt.AlignVCenter
                        }

                        // Subtle divider when both workspaces & window title are visible
                        Rectangle {
                            visible: Config.bar.showWorkspaces
                                     && Config.bar.showActiveWindow
                                     && HyprlandService.activeWindowTitle.length > 0
                            width: 1
                            height: 14
                            radius: 1
                            color: Theme.borderSubtle
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ActiveWindow {
                            visible: Config.bar.showActiveWindow && (hasTitle || opacity > 0.01)
                            Layout.alignment: Qt.AlignVCenter
                            Layout.fillWidth: true
                            Layout.maximumWidth: Config.bar.activeWindowMaxWidth
                        }
                    }
                }

                // CENTER ISLAND / CLOCK
                GlassSurface {
                    id: centerIsland
                    visible: Config.bar.showClock
                    anchors.centerIn: parent
                    height: parent.height
                    width: clockWidget.implicitWidth + Config.bar.paddingHorizontal * 2
                    tier: "bar"
                    radius: barWin.isIslands ? Theme.radiusMd : 0
                    color: barWin.isIslands ? Theme.surfaceBar : "transparent"
                    border.width: barWin.isIslands ? Theme.borderWidth : 0

                    Behavior on width {
                        enabled: Config.animations.layoutTransitions
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.spatialCurve
                        }
                    }

                    ClockWidget {
                        id: clockWidget
                        anchors.centerIn: parent
                        barScreen: barWin.modelData
                    }
                }

                // RIGHT ISLAND / SECTION
                GlassSurface {
                    id: rightIsland
                    clip: true
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    width: Math.min(barWin.sideMaxWidth, rightRow.implicitWidth + Config.bar.paddingHorizontal * 2)
                    tier: "bar"
                    radius: barWin.isIslands ? Theme.radiusMd : 0
                    color: barWin.isIslands ? Theme.surfaceBar : "transparent"
                    border.width: barWin.isIslands ? Theme.borderWidth : 0

                    Behavior on width {
                        enabled: Config.animations.layoutTransitions
                        NumberAnimation {
                            duration: Animations.normal
                            easing.type: Animations.activeEasingType
                            easing.bezierCurve: Animations.spatialCurve
                        }
                    }

                    RowLayout {
                        id: rightRow
                        anchors.right: parent.right
                        anchors.rightMargin: Config.bar.paddingHorizontal
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.max(0, parent.width - Config.bar.paddingHorizontal * 2))
                        height: parent.height - 6
                        spacing: Config.bar.islandSpacing

                        MediaPill {
                            Layout.alignment: Qt.AlignVCenter
                        }

                        SystemTrayWidget {
                            panelWindow: barWin
                            Layout.alignment: Qt.AlignVCenter
                        }

                        StatusCluster {
                            barScreen: barWin.modelData
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }
                }
            }
        }
    }
}
