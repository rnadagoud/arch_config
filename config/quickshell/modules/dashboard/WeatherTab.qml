import QtQuick
import QtQuick.Layouts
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

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spaceMd

        // HERO CURRENT CONDITIONS + INLINE CITY SWITCHER
        GlassSurface {
            Layout.fillWidth: true
            Layout.preferredHeight: 112
            tier: "elevated"
            radius: Theme.radiusMd

            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceLg

                Text {
                    text: WeatherService.conditionIcon
                    font.pixelSize: 48
                    color: Theme.accent
                }

                ColumnLayout {
                    spacing: 2

                    RowLayout {
                        spacing: Theme.spaceSm
                        Text {
                            text: WeatherService.ready ? WeatherService.formatTemp(WeatherService.temperature) : "—"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize(32)
                            font.weight: Font.Bold
                            color: Theme.textPrimary
                        }
                        Text {
                            text: WeatherService.conditionText
                            textFormat: Text.PlainText
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontTitle
                            font.weight: Font.Medium
                            color: Theme.textSecondary
                        }
                    }

                    Text {
                        text: WeatherService.ready
                            ? `${WeatherService.locationName}  ·  Feels ${WeatherService.formatTemp(WeatherService.feelsLike)}  ·  Humidity ${WeatherService.humidity}%  ·  Wind ${Math.round(WeatherService.windSpeed)} km/h`
                            : (WeatherService.errorText || "Fetching Open-Meteo forecast...")
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textSecondary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                }

                Item { Layout.fillWidth: true }

                ColumnLayout {
                    spacing: Theme.spaceXs
                    Layout.preferredWidth: 210

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs

                        GlassTextField {
                            id: cityField
                            Layout.fillWidth: true
                            text: Config.dashboard.weatherLocation
                            placeholder: "City (empty = auto)"
                            onEdited: {
                                if (!ShellState.dashboardPinned)
                                    ShellState.dashboardPinned = true;
                            }
                            onSubmitted: function(val) {
                                Config.dashboard.weatherLocation = val.trim();
                                Config.save();
                            }
                            onEditingFinished: function(val) {
                                const clean = val.trim();
                                if (clean !== Config.dashboard.weatherLocation) {
                                    Config.dashboard.weatherLocation = clean;
                                    Config.save();
                                }
                            }
                            onCleared: {
                                Config.dashboard.weatherLocation = "";
                                Config.save();
                            }
                            onEscapePressed: ShellState.closeDashboard()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs

                        GlassButton {
                            compact: true
                            text: Config.dashboard.weatherUnit === "C" ? "°C" : "°F"
                            active: true
                            onClicked: {
                                Config.dashboard.weatherUnit = (Config.dashboard.weatherUnit === "C") ? "F" : "C";
                                Config.save();
                            }
                        }

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            text: WeatherService.loading ? "Refreshing..." : "Refresh"
                            onClicked: WeatherService.refresh()
                        }
                    }
                }
            }
        }

        // NEXT 6 HOURS STRIP
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 88
            spacing: Theme.spaceSm

            Repeater {
                model: WeatherService.hourly

                GlassSurface {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    tier: "elevated"
                    radius: Theme.radiusMd

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.time
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textMuted
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon
                            font.pixelSize: 18
                            color: Theme.accent
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: WeatherService.formatTemp(modelData.temp)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontBody
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.rain > 0 ? `${modelData.rain}% rain` : "dry"
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro - 1
                            color: modelData.rain >= 40 ? Theme.statusInfo : Theme.textMuted
                        }
                    }
                }
            }
        }

        // 5-DAY FORECAST
        GlassSurface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            tier: "elevated"
            radius: Theme.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spaceMd
                spacing: Theme.spaceXs + 2

                Text {
                    text: "5-DAY FORECAST"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontMicro
                    font.weight: Font.DemiBold
                    color: Theme.textMuted
                }

                Repeater {
                    model: WeatherService.daily

                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spaceMd

                        Text {
                            Layout.preferredWidth: 56
                            text: modelData.day
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontBody
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                        }

                        Text {
                            Layout.preferredWidth: 26
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.icon
                            font.pixelSize: 16
                            color: Theme.accent
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.text
                            textFormat: Text.PlainText
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textSecondary
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.preferredWidth: 54
                            horizontalAlignment: Text.AlignRight
                            text: modelData.rain > 0 ? `☂ ${modelData.rain}%` : ""
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.statusInfo
                        }

                        Text {
                            Layout.preferredWidth: 42
                            horizontalAlignment: Text.AlignRight
                            text: WeatherService.formatTemp(modelData.low)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontCaption
                            color: Theme.textMuted
                        }

                        Rectangle {
                            Layout.preferredWidth: 92
                            height: 5
                            radius: 3
                            color: Theme.surfaceHover

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width * (modelData.barStart !== undefined ? modelData.barStart : 0.15)
                                width: Math.max(8, parent.width * (modelData.barWidth !== undefined ? modelData.barWidth : 0.7))
                                height: parent.height
                                radius: 3
                                color: Theme.accent
                                opacity: 0.85
                            }
                        }

                        Text {
                            Layout.preferredWidth: 42
                            horizontalAlignment: Text.AlignRight
                            text: WeatherService.formatTemp(modelData.high)
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontCaption
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                        }
                    }
                }
            }
        }
    }
}
