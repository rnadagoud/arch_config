import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../theme"
import "../../services"

Scope {
    id: wpLayerScope

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bgWin
            required property var modelData

            screen: modelData
            color: "#0b0d13"

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "shell:wallpaper"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusiveZone: -1

            // Dual-buffer smooth GPU crossfade (eliminates black flash between wallpapers)
            property bool showBufferA: true
            property string sourceA: ""
            property string sourceB: ""

            function loadPath(p: string): void {
                if (!p || p.length === 0) {
                    sourceA = "";
                    sourceB = "";
                    return;
                }
                const url = p.startsWith("file://") ? p : ("file://" + p);
                if (showBufferA) {
                    if (sourceA === url)
                        return;
                    sourceB = url;
                } else {
                    if (sourceB === url)
                        return;
                    sourceA = url;
                }
            }

            Component.onCompleted: {
                const init = WallpaperService.currentPath;
                if (init && init.length > 0) {
                    sourceA = init.startsWith("file://") ? init : ("file://" + init);
                    showBufferA = true;
                }
            }

            Connections {
                target: WallpaperService
                function onCurrentPathChanged(): void {
                    bgWin.loadPath(WallpaperService.currentPath);
                }
            }

            // Elegant fallback backdrop when no wallpaper is selected yet
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.mix(Theme.surfaceSolid, Theme.accent, 0.14) }
                    GradientStop { position: 1.0; color: Theme.isDark ? Qt.color("#090b10") : Qt.color("#e4e9f2") }
                }
            }

            Image {
                id: imgA
                anchors.fill: parent
                source: bgWin.sourceA
                asynchronous: true
                cache: false
                smooth: true
                fillMode: Image.PreserveAspectCrop
                opacity: (bgWin.showBufferA && status === Image.Ready) ? 1.0 : 0.0

                onStatusChanged: {
                    if (status === Image.Ready && !bgWin.showBufferA && source.toString().length > 0)
                        bgWin.showBufferA = true;
                }

                Behavior on opacity {
                    enabled: Config.wallpaper.crossfade && Animations.enabled
                    NumberAnimation {
                        duration: Animations.slow
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }
            }

            Image {
                id: imgB
                anchors.fill: parent
                source: bgWin.sourceB
                asynchronous: true
                cache: false
                smooth: true
                fillMode: Image.PreserveAspectCrop
                opacity: (!bgWin.showBufferA && status === Image.Ready) ? 1.0 : 0.0

                onStatusChanged: {
                    if (status === Image.Ready && bgWin.showBufferA && source.toString().length > 0)
                        bgWin.showBufferA = false;
                }

                Behavior on opacity {
                    enabled: Config.wallpaper.crossfade && Animations.enabled
                    NumberAnimation {
                        duration: Animations.slow
                        easing.type: Animations.activeEasingType
                        easing.bezierCurve: Animations.activeCurve
                    }
                }
            }
        }
    }
}
