import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../config"
import "../../theme"
import "../../services"
import "../../components"

Item {
    id: root

    property string page: ""
    signal backRequested()

    // Inline Wi-Fi password prompt state
    property string pendingSsid: ""

    onPageChanged: {
        pendingSsid = "";
        if (page === "network") {
            NetworkService.refreshStatus();
            if (NetworkService.hasWifiDevice && NetworkService.wifiEnabled)
                NetworkService.scanWifi(false);
        } else {
            NetworkService.stopScan();
        }
        if (page === "bluetooth") {
            BluetoothService.refresh();
        } else {
            BluetoothService.stopScan();
        }
    }

    readonly property string pageTitle: {
        if (page === "network") return "Network & Wi-Fi";
        if (page === "bluetooth") return "Bluetooth";
        if (page === "audioOut") return "Audio Output";
        if (page === "audioIn") return "Microphone Input";
        if (page === "nightlight") return "Night Light";
        if (page === "utilities") return "Quick Utilities";
        return "";
    }

    function runUtility(cmd: string): void {
        Quickshell.execDetached(["bash", "-c", cmd]);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spaceMd

        // PICKER TOP BAR (Back + Title + Contextual Action)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spaceSm

            GlassButton {
                compact: true
                iconText: "󰅁"
                text: "Back"
                onClicked: root.backRequested()
            }

            Text {
                text: root.pageTitle
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            // Contextual right action button per picker
            GlassButton {
                visible: root.page === "network" && NetworkService.hasWifiDevice
                compact: true
                active: NetworkService.scanning
                text: NetworkService.scanning ? "Scanning" : "Scan"
                onClicked: NetworkService.scanWifi(true)
            }

            GlassButton {
                visible: root.page === "bluetooth" && BluetoothService.available
                compact: true
                active: BluetoothService.scanning
                enabled: BluetoothService.powered
                text: BluetoothService.scanning ? "Scanning" : "Scan"
                onClicked: BluetoothService.startScan()
            }
        }

        // =====================================================================
        // PICKER 1: NETWORK & WI-FI
        // =====================================================================
        ColumnLayout {
            visible: root.page === "network"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceSm

            // Active Connection Card
            GlassSurface {
                Layout.fillWidth: true
                tier: "elevated"
                radius: Theme.radiusMd
                implicitHeight: netStatusRow.implicitHeight + Theme.spaceMd * 2

                RowLayout {
                    id: netStatusRow
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceMd

                    Text {
                        text: NetworkService.connectionType === "ethernet" ? "󰈀"
                            : NetworkService.connected ? "󰤨" : "󰤭"
                        font.family: Theme.fontIcon
                        font.pixelSize: 22
                        color: NetworkService.connected ? Theme.accent : Theme.textMuted
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2

                        Text {
                            text: NetworkService.connected ? NetworkService.activeName : "Disconnected"
                            textFormat: Text.PlainText
                            font.family: Theme.fontSans
                            font.pixelSize: Theme.fontBody
                            font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        Text {
                            text: NetworkService.connected
                                ? `${NetworkService.connectionType.toUpperCase()}${NetworkService.activeIp ? " · " + NetworkService.activeIp : ""}`
                                : "No active network interface"
                            textFormat: Text.PlainText
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontMicro
                            color: Theme.textMuted
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    GlassButton {
                        visible: NetworkService.connected
                        compact: true
                        danger: true
                        text: "Drop"
                        onClicked: NetworkService.disconnectActive()
                    }
                }
            }

            // Wi-Fi Radio Power Row (Icon button, no toggle switch)
            RowLayout {
                Layout.fillWidth: true
                visible: NetworkService.hasWifiDevice
                spacing: Theme.spaceSm

                GlassButton {
                    Layout.fillWidth: true
                    compact: true
                    active: NetworkService.wifiEnabled
                    iconText: NetworkService.wifiEnabled ? "󰤨" : "󰤭"
                    text: NetworkService.wifiEnabled ? "Wi-Fi Enabled" : "Enable Wi-Fi"
                    onClicked: NetworkService.toggleWifi()
                }
            }

            // Status / Feedback banner
            Text {
                visible: NetworkService.statusMessage.length > 0
                text: NetworkService.statusMessage
                textFormat: Text.PlainText
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontCaption
                color: Theme.accent
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            // Inline Password Drawer when connecting to an unsaved secured Wi-Fi
            GlassSurface {
                visible: root.pendingSsid.length > 0
                Layout.fillWidth: true
                tier: "elevated"
                highlighted: true
                radius: Theme.radiusMd
                implicitHeight: pwCol.implicitHeight + Theme.spaceMd * 2

                ColumnLayout {
                    id: pwCol
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceSm

                    Text {
                        text: `Password for "${root.pendingSsid}"`
                        textFormat: Text.PlainText
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    GlassTextField {
                        id: wifiPassInput
                        Layout.fillWidth: true
                        passwordMode: true
                        placeholder: "Enter Wi-Fi passphrase..."
                        onSubmitted: function(v) {
                            NetworkService.connectWifi(root.pendingSsid, v);
                            root.pendingSsid = "";
                            wifiPassInput.clear();
                        }
                        onEscapePressed: {
                            root.pendingSsid = "";
                            wifiPassInput.clear();
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceSm

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            text: "Cancel"
                            onClicked: {
                                root.pendingSsid = "";
                                wifiPassInput.clear();
                            }
                        }

                        GlassButton {
                            Layout.fillWidth: true
                            compact: true
                            primary: true
                            text: "Connect"
                            onClicked: {
                                NetworkService.connectWifi(root.pendingSsid, wifiPassInput.currentText);
                                root.pendingSsid = "";
                                wifiPassInput.clear();
                            }
                        }
                    }
                }
            }

            // Wi-Fi Network Picker List
            ScrollArea {
                id: wifiScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: wifiListCol.implicitHeight

                ColumnLayout {
                    id: wifiListCol
                    width: wifiScroll.width
                    spacing: 4

                    Repeater {
                        model: NetworkService.wifiNetworks

                        GlassSurface {
                            id: wifiRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 46
                            tier: "elevated"
                            radius: Theme.radiusSm
                            highlighted: modelData.inUse
                            interactive: true
                            hovered: wifiRowMouse.containsMouse

                            MouseArea {
                                id: wifiRowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (wifiRow.modelData.inUse) {
                                        NetworkService.disconnectActive();
                                    } else if (wifiRow.modelData.secured && !wifiRow.modelData.known) {
                                        root.pendingSsid = wifiRow.modelData.ssid;
                                        wifiPassInput.clear();
                                        Qt.callLater(function() { wifiPassInput.focusInput(); });
                                    } else {
                                        NetworkService.connectWifi(wifiRow.modelData.ssid, "");
                                    }
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spaceMd
                                anchors.rightMargin: Theme.spaceMd
                                spacing: Theme.spaceSm

                                Text {
                                    text: wifiRow.modelData.signal >= 75 ? "󰤨"
                                        : wifiRow.modelData.signal >= 50 ? "󰤥"
                                        : wifiRow.modelData.signal >= 25 ? "󰤢" : "󰤟"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 16
                                    color: wifiRow.modelData.inUse ? Theme.accent : Theme.textSecondary
                                }

                                Text {
                                    text: wifiRow.modelData.ssid
                                    textFormat: Text.PlainText
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontBody
                                    font.weight: wifiRow.modelData.inUse ? Font.DemiBold : Font.Medium
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: wifiRow.modelData.secured
                                    text: "󰌾"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 12
                                    color: Theme.textMuted
                                }

                                Text {
                                    text: wifiRow.modelData.inUse ? "Connected" : `${wifiRow.modelData.signal}%`
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontMicro
                                    color: wifiRow.modelData.inUse ? Theme.accent : Theme.textMuted
                                }
                            }
                        }
                    }

                    Text {
                        visible: !NetworkService.hasWifiDevice
                        text: "Ethernet desktop detected — no Wi-Fi adapter found."
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textMuted
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceMd
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Text {
                        visible: NetworkService.hasWifiDevice && NetworkService.wifiNetworks.length === 0
                        text: NetworkService.wifiEnabled ? "No networks found yet — tap Scan." : "Wi-Fi is turned off."
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textMuted
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceMd
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }

        // =====================================================================
        // PICKER 2: BLUETOOTH DEVICES
        // =====================================================================
        ColumnLayout {
            visible: root.page === "bluetooth"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceSm

            GlassButton {
                Layout.fillWidth: true
                compact: true
                active: BluetoothService.powered
                enabled: BluetoothService.available
                iconText: BluetoothService.powered ? "󰂯" : "󰂲"
                text: !BluetoothService.available ? "No Bluetooth Adapter"
                    : BluetoothService.powered ? "Bluetooth Powered On" : "Power On Bluetooth"
                onClicked: BluetoothService.togglePower()
            }

            Text {
                visible: BluetoothService.statusMessage.length > 0
                text: BluetoothService.statusMessage
                textFormat: Text.PlainText
                font.family: Theme.fontSans
                font.pixelSize: Theme.fontCaption
                color: Theme.accent
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            ScrollArea {
                id: btScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: btListCol.implicitHeight

                ColumnLayout {
                    id: btListCol
                    width: btScroll.width
                    spacing: 4

                    Repeater {
                        model: BluetoothService.devices

                        GlassSurface {
                            id: btRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 50
                            tier: "elevated"
                            radius: Theme.radiusSm
                            highlighted: modelData.connected
                            interactive: true
                            hovered: btRowMouse.containsMouse

                            MouseArea {
                                id: btRowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: BluetoothService.toggleDevice(btRow.modelData.mac, btRow.modelData.connected)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spaceMd
                                anchors.rightMargin: Theme.spaceMd
                                spacing: Theme.spaceSm

                                Text {
                                    text: btRow.modelData.connected ? "󰂱" : "󰂯"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: btRow.modelData.connected ? Theme.accent : Theme.textSecondary
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    spacing: 1

                                    Text {
                                        text: btRow.modelData.name
                                        textFormat: Text.PlainText
                                        font.family: Theme.fontSans
                                        font.pixelSize: Theme.fontBody
                                        font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Medium
                                        color: Theme.textPrimary
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: {
                                            let st = btRow.modelData.connected ? "Connected"
                                                : btRow.modelData.pairing ? "Pairing..."
                                                : (btRow.modelData.paired ? "Paired" : "Available");
                                            if (btRow.modelData.battery && btRow.modelData.battery.length > 0)
                                                st += " · " + btRow.modelData.battery;
                                            return st;
                                        }
                                        textFormat: Text.PlainText
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontMicro
                                        color: btRow.modelData.connected ? Theme.accent : Theme.textMuted
                                    }
                                }

                                Text {
                                    text: btRow.modelData.connected ? "Disconnect"
                                        : btRow.modelData.pairing ? "Pairing…"
                                        : btRow.modelData.paired ? "Connect"
                                        : "Pair"
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontCaption
                                    color: btRow.modelData.connected ? Theme.statusDanger : Theme.accent
                                }
                            }
                        }
                    }

                    Text {
                        visible: BluetoothService.devices.length === 0
                        text: BluetoothService.powered ? "No devices found — tap Scan." : "Turn on Bluetooth to see devices."
                        font.family: Theme.fontSans
                        font.pixelSize: Theme.fontCaption
                        color: Theme.textMuted
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.spaceMd
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }

        // =====================================================================
        // PICKER 3: AUDIO OUTPUT SINKS (PIPEWIRE)
        // =====================================================================
        ColumnLayout {
            visible: root.page === "audioOut"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceSm

            ScrollArea {
                id: sinkScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: sinkListCol.implicitHeight

                ColumnLayout {
                    id: sinkListCol
                    width: sinkScroll.width
                    spacing: 5

                    Repeater {
                        model: AudioService.sinks

                        GlassSurface {
                            id: sinkRow
                            required property var modelData
                            readonly property bool isDefault: AudioService.sink && modelData && AudioService.sink.id === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 50
                            tier: "elevated"
                            radius: Theme.radiusSm
                            highlighted: isDefault
                            interactive: true
                            hovered: sinkMouse.containsMouse

                            MouseArea {
                                id: sinkMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AudioService.setDefaultSink(sinkRow.modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spaceMd
                                anchors.rightMargin: Theme.spaceMd
                                spacing: Theme.spaceSm

                                Text {
                                    text: sinkRow.isDefault ? "󰕾" : "󰖀"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: sinkRow.isDefault ? Theme.accent : Theme.textSecondary
                                }

                                Text {
                                    text: AudioService.friendlyName(sinkRow.modelData, "Output Device")
                                    textFormat: Text.PlainText
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontBody
                                    font.weight: sinkRow.isDefault ? Font.DemiBold : Font.Medium
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: sinkRow.isDefault
                                    text: "󰄬"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 16
                                    color: Theme.accent
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // PICKER 4: MICROPHONE INPUT SOURCES (PIPEWIRE)
        // =====================================================================
        ColumnLayout {
            visible: root.page === "audioIn"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceSm

            ScrollArea {
                id: srcScroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: srcListCol.implicitHeight

                ColumnLayout {
                    id: srcListCol
                    width: srcScroll.width
                    spacing: 5

                    Repeater {
                        model: AudioService.sources

                        GlassSurface {
                            id: srcRow
                            required property var modelData
                            readonly property bool isDefault: AudioService.source && modelData && AudioService.source.id === modelData.id

                            Layout.fillWidth: true
                            implicitHeight: 50
                            tier: "elevated"
                            radius: Theme.radiusSm
                            highlighted: isDefault
                            interactive: true
                            hovered: srcMouse.containsMouse

                            MouseArea {
                                id: srcMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AudioService.setDefaultSource(srcRow.modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theme.spaceMd
                                anchors.rightMargin: Theme.spaceMd
                                spacing: Theme.spaceSm

                                Text {
                                    text: srcRow.isDefault ? "󰍬" : "󰍮"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: srcRow.isDefault ? Theme.accent : Theme.textSecondary
                                }

                                Text {
                                    text: AudioService.friendlyName(srcRow.modelData, "Input Device")
                                    textFormat: Text.PlainText
                                    font.family: Theme.fontSans
                                    font.pixelSize: Theme.fontBody
                                    font.weight: srcRow.isDefault ? Font.DemiBold : Font.Medium
                                    color: Theme.textPrimary
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: srcRow.isDefault
                                    text: "󰄬"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 16
                                    color: Theme.accent
                                }
                            }
                        }
                    }
                }
            }
        }

        // =====================================================================
        // PICKER 5: NIGHT LIGHT (HYPRSUNSET)
        // =====================================================================
        ColumnLayout {
            visible: root.page === "nightlight"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceMd

            GlassButton {
                Layout.fillWidth: true
                active: NightLightService.active
                iconText: NightLightService.active ? "󰖔" : "󰖨"
                text: NightLightService.active ? `Night Light Active (${NightLightService.temperature}K)` : "Enable Night Light"
                onClicked: NightLightService.toggle()
            }

            GlassSurface {
                Layout.fillWidth: true
                tier: "elevated"
                radius: Theme.radiusMd
                implicitHeight: nlCol.implicitHeight + Theme.spaceMd * 2

                ColumnLayout {
                    id: nlCol
                    anchors.fill: parent
                    anchors.margins: Theme.spaceMd
                    spacing: Theme.spaceMd

                    GlassSlider {
                        Layout.fillWidth: true
                        wheelEnabled: true
                        label: "Color Temperature"
                        from: 2200; to: 6500; stepSize: 100; decimals: 0; suffix: "K"
                        value: NightLightService.temperature
                        onMoved: function(v) { NightLightService.setTemperature(Math.round(v)); }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spaceXs + 2

                        Repeater {
                            model: [
                                { k: 4800, label: "Subtle" },
                                { k: 3800, label: "Warm" },
                                { k: 3100, label: "Sunset" },
                                { k: 2500, label: "Candle" }
                            ]

                            GlassButton {
                                required property var modelData
                                Layout.fillWidth: true
                                compact: true
                                active: NightLightService.active && Math.abs(NightLightService.temperature - modelData.k) <= 150
                                text: modelData.label
                                onClicked: NightLightService.enable(modelData.k)
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }

        // =====================================================================
        // PICKER 6: QUICK UTILITIES (CAPTURE & WM ACTIONS)
        // =====================================================================
        ColumnLayout {
            visible: root.page === "utilities"
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.spaceSm

            Repeater {
                model: [
                    { icon: "󰸉", label: "Wallpaper & Theme Studio", sub: "Pick wallpaper + sync matugen colors", cmd: "qs ipc call shell toggleWallpaperPicker" },
                    { icon: "󰄀", label: "Region Screenshot", sub: "Select area → annotate or copy", cmd: "sleep 0.25 && geom=$(slurp) || exit 0; [ -n \"$geom\" ] || exit 0; grim -g \"$geom\" - | (command -v satty >/dev/null && satty -f - || wl-copy)" },
                    { icon: "󰹑", label: "Fullscreen Screenshot", sub: "Copy full desktop to clipboard", cmd: "sleep 0.25 && grim - | wl-copy" },
                    { icon: "󰈋", label: "Color Picker", sub: "Pick hex color to clipboard (hyprpicker)", cmd: "sleep 0.25 && hyprpicker -a" },
                    { icon: "󰑐", label: "Reload Hyprland", sub: "Apply Lua config changes immediately", cmd: "hyprctl reload" }
                ]

                GlassSurface {
                    id: utilRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 54
                    tier: "elevated"
                    radius: Theme.radiusSm
                    interactive: true
                    hovered: utilMouse.containsMouse

                    MouseArea {
                        id: utilMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.closeControlCenter();
                            root.runUtility(utilRow.modelData.cmd);
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spaceMd
                        anchors.rightMargin: Theme.spaceMd
                        spacing: Theme.spaceMd

                        Text {
                            text: utilRow.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 20
                            color: Theme.accent
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            spacing: 1

                            Text {
                                text: utilRow.modelData.label
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontBody
                                font.weight: Font.DemiBold
                                color: Theme.textPrimary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: utilRow.modelData.sub
                                font.family: Theme.fontSans
                                font.pixelSize: Theme.fontMicro
                                color: Theme.textMuted
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }
    }
}
