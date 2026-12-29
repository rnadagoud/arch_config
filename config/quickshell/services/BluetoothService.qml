pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: bt

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: available && adapter.enabled
    readonly property bool scanning: available && adapter.discovering
    readonly property bool busy: available && (
        adapter.state === BluetoothAdapterState.Enabling
        || adapter.state === BluetoothAdapterState.Disabling
    )

    property string statusMessage: ""
    property string _pendingPairConnectMac: ""

    readonly property var devices: {
        const list = Bluetooth.devices.values;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const d = list[i];
            if (!d || !d.address)
                continue;
            let bat = "";
            if (d.batteryAvailable && !isNaN(d.battery)) {
                const pct = d.battery <= 1.0 ? Math.round(d.battery * 100) : Math.round(d.battery);
                bat = `${Math.max(0, Math.min(100, pct))}%`;
            }
            out.push({
                mac: String(d.address),
                name: String(d.name || d.deviceName || d.address),
                connected: !!d.connected,
                paired: !!d.paired,
                pairing: !!d.pairing,
                connecting: d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting,
                battery: bat,
                deviceObj: d
            });
        }
        out.sort(function(a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            return a.name.localeCompare(b.name);
        });
        return out;
    }

    readonly property int connectedCount: {
        const list = devices;
        let c = 0;
        for (let i = 0; i < list.length; i++) {
            if (list[i].connected)
                c++;
        }
        return c;
    }

    readonly property string connectedDeviceName: {
        const list = devices;
        for (let i = 0; i < list.length; i++) {
            if (list[i].connected)
                return list[i].name;
        }
        return "";
    }

    function _isValidMac(mac: string): bool {
        return /^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$/.test(String(mac || ""));
    }

    function _deviceByMac(mac: string): var {
        const target = String(mac || "").toUpperCase();
        const list = Bluetooth.devices.values;
        for (let i = 0; i < list.length; i++) {
            const d = list[i];
            if (d && String(d.address || "").toUpperCase() === target)
                return d;
        }
        return null;
    }

    function refresh(): void {
        // Native Quickshell.Bluetooth D-Bus bindings stay live without subprocess polling
        if (_pendingPairConnectMac.length > 0) {
            const d = _deviceByMac(_pendingPairConnectMac);
            if (d && d.paired && !d.connected) {
                _pendingPairConnectMac = "";
                d.connect();
            }
        }
    }

    function togglePower(): void {
        if (!adapter)
            return;
        statusMessage = adapter.enabled ? "Powering Bluetooth off..." : "Powering Bluetooth on...";
        adapter.enabled = !adapter.enabled;
        statusClearTimer.restart();
    }

    function toggleDevice(mac: string, isConnected: bool): void {
        if (!_isValidMac(mac)) {
            statusMessage = "Invalid device address";
            statusClearTimer.restart();
            return;
        }
        const dev = _deviceByMac(mac);
        if (!dev) {
            statusMessage = "Device unavailable";
            statusClearTimer.restart();
            return;
        }

        if (isConnected || dev.connected) {
            statusMessage = `Disconnecting ${dev.name || mac}...`;
            dev.disconnect();
        } else if (!dev.paired) {
            statusMessage = `Pairing ${dev.name || mac}...`;
            _pendingPairConnectMac = mac.toUpperCase();
            dev.trusted = true;
            dev.pair();
            pairConnectPoll.restart();
        } else {
            statusMessage = `Connecting ${dev.name || mac}...`;
            dev.trusted = true;
            dev.connect();
        }
        statusClearTimer.restart();
    }

    function startScan(): void {
        if (!adapter || !adapter.enabled)
            return;
        if (adapter.discovering) {
            stopScan();
            return;
        }
        statusMessage = "Scanning for devices (8s)...";
        adapter.discovering = true;
        scanStopTimer.restart();
    }

    function stopScan(): void {
        scanStopTimer.stop();
        if (adapter && adapter.discovering)
            adapter.discovering = false;
        if (statusMessage.startsWith("Scanning"))
            statusMessage = "";
    }

    Timer {
        id: scanStopTimer
        interval: 8000
        repeat: false
        onTriggered: bt.stopScan()
    }

    Timer {
        id: pairConnectPoll
        interval: 1200
        repeat: true
        property int attempts: 0
        onTriggered: {
            attempts++;
            if (!bt._pendingPairConnectMac || attempts > 12) {
                attempts = 0;
                bt._pendingPairConnectMac = "";
                stop();
                return;
            }
            const dev = bt._deviceByMac(bt._pendingPairConnectMac);
            if (!dev) {
                attempts = 0;
                bt._pendingPairConnectMac = "";
                stop();
                return;
            }
            if (dev.paired) {
                attempts = 0;
                bt._pendingPairConnectMac = "";
                stop();
                if (!dev.connected) {
                    bt.statusMessage = `Connecting ${dev.name || dev.address}...`;
                    dev.connect();
                    statusClearTimer.restart();
                }
            }
        }
    }

    Timer {
        id: statusClearTimer
        interval: 3500
        repeat: false
        onTriggered: {
            if (!bt.scanning)
                bt.statusMessage = "";
        }
    }
}
