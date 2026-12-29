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

            // Decode wallpapers at monitor resolution instead of native 4K RGBA bitmaps
            readonly property size targetSourceSize: screen
                ? Qt.size(Math.max(1, screen.width), Math.max(1, screen.height))
                : Qt.size(Math.max(1, width), Math.max(1, height))

            // Dual-buffer smooth GPU crossfade (clears inactive buffer after fade
            // to halve RAM usage AND prevent A -> B -> A crossfade stalls)
            property bool showBufferA: true
            property string sourceA: ""
            property string sourceB: ""

            function loadPath(p: string): void {
                if (!p || p.length === 0) {
                    sourceA = "";
                    sourceB = "";
                    return;
                }
                const url = WallpaperService.toFileUrl(p);
                if (showBufferA) {
                    if (sourceA === url)
                        return;
                    if (sourceB === url && imgB.status === Image.Ready) {
                        showBufferA = false;
                        return;
                    }
                    sourceB = url;
                } else {
                    if (sourceB === url)
                        return;
                    if (sourceA === url && imgA.status === Image.Ready) {
                        showBufferA = true;
                        return;
                    }
                    sourceA = url;
                }
            }

            function releaseInactiveBuffer(): void {
                if (showBufferA && imgB.opacity <= 0.001 && sourceB.length > 0)
                    sourceB = "";
                else if (!showBufferA && imgA.opacity <= 0.001 && sourceA.length > 0)
                    sourceA = "";
            }

            onShowBufferAChanged: Qt.callLater(releaseInactiveBuffer)

            Component.onCompleted: {
                const init = WallpaperService.currentPath;
                if (init && init.length > 0) {
                    sourceA = WallpaperService.toFileUrl(init);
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
                sourceSize: bgWin.targetSourceSize
                asynchronous: true
                cache: false
                smooth: true
                fillMode: Image.PreserveAspectCrop
                opacity: (bgWin.showBufferA && status === Image.Ready) ? 1.0 : 0.0

                onStatusChanged: {
                    if (status === Image.Ready && !bgWin.showBufferA && source.toString().length > 0)
                        bgWin.showBufferA = true;
                }

                onOpacityChanged: {
                    if (opacity <= 0.001 && !bgWin.showBufferA && bgWin.sourceA.length > 0)
                        bgWin.sourceA = "";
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
                sourceSize: bgWin.targetSourceSize
                asynchronous: true
                cache: false
                smooth: true
                fillMode: Image.PreserveAspectCrop
                opacity: (!bgWin.showBufferA && status === Image.Ready) ? 1.0 : 0.0

                onStatusChanged: {
                    if (status === Image.Ready && bgWin.showBufferA && source.toString().length > 0)
                        bgWin.showBufferA = false;
                }

                onOpacityChanged: {
                    if (opacity <= 0.001 && bgWin.showBufferA && bgWin.sourceB.length > 0)
                        bgWin.sourceB = "";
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
