pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: net

    readonly property bool hasBackend: Networking.backend !== NetworkBackendType.None

    readonly property var wiredDevice: {
        const list = Networking.devices.values;
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            const d = list[i];
            if (d && d.type === DeviceType.Wired) {
                if (d.connected)
                    return d;
                if (!fallback)
                    fallback = d;
            }
        }
        return fallback;
    }

    readonly property var wifiDevice: {
        const list = Networking.devices.values;
        let fallback = null;
        for (let i = 0; i < list.length; i++) {
            const d = list[i];
            if (d && d.type === DeviceType.Wifi) {
                if (d.connected)
                    return d;
                if (!fallback)
                    fallback = d;
            }
        }
        return fallback;
    }

    // Prefer connected Ethernet, else connected Wi-Fi
    readonly property var activeDeviceObj: {
        if (wiredDevice && wiredDevice.connected)
            return wiredDevice;
        if (wifiDevice && wifiDevice.connected)
            return wifiDevice;
        return null;
    }

    readonly property bool connected: activeDeviceObj !== null
    // "ethernet" | "wifi" | "none"
    readonly property string connectionType: {
        if (!activeDeviceObj)
            return "none";
        return activeDeviceObj.type === DeviceType.Wired ? "ethernet" : "wifi";
    }
    readonly property string activeDevice: activeDeviceObj ? String(activeDeviceObj.name || "") : ""
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool hasWifiDevice: wifiDevice !== null
    readonly property bool scanning: wifiDevice !== null && !!wifiDevice.scannerEnabled
    readonly property bool busy: activeDeviceObj !== null && (
        activeDeviceObj.state === ConnectionState.Connecting
        || activeDeviceObj.state === ConnectionState.Disconnecting
    )

    property string activeIp: ""
    property string statusMessage: ""
    property var _watchedNetwork: null

    readonly property var wifiNetworks: {
        if (!wifiDevice || !wifiDevice.networks)
            return [];
        const raw = wifiDevice.networks.values;
        const bySsid = {};
        for (let i = 0; i < raw.length; i++) {
            const nw = raw[i];
            if (!nw || !nw.name)
                continue;
            const ssid = String(nw.name).trim();
            if (!ssid)
                continue;
            const sigFrac = typeof nw.signalStrength === "number" ? nw.signalStrength : 0;
            const sigPct = sigFrac <= 1.0
                ? Math.max(0, Math.min(100, Math.round(sigFrac * 100)))
                : Math.max(0, Math.min(100, Math.round(sigFrac)));
            const secEnum = nw.security;
            const secured = (secEnum !== WifiSecurityType.Open && secEnum !== WifiSecurityType.Owe);
            const inUse = !!nw.connected;
            const existing = bySsid[ssid];
            if (!existing || inUse || (!existing.inUse && sigPct > existing.signal)) {
                bySsid[ssid] = {
                    ssid: ssid,
                    signal: sigPct,
                    security: WifiSecurityType.toString(secEnum),
                    secured: secured,
                    known: !!nw.known,
                    inUse: inUse,
                    networkObj: nw
                };
            }
        }
        const list = Object.values(bySsid);
        list.sort(function(a, b) {
            if (a.inUse !== b.inUse)
                return a.inUse ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return b.signal - a.signal;
        });
        return list;
    }

    readonly property string activeName: {
        if (!activeDeviceObj)
            return "Offline";
        if (activeDeviceObj.type === DeviceType.Wifi) {
            const nets = wifiNetworks;
            for (let i = 0; i < nets.length; i++) {
                if (nets[i].inUse)
                    return nets[i].ssid;
            }
            return activeDevice || "Wi-Fi";
        }
        if (activeDeviceObj.network && activeDeviceObj.network.name)
            return String(activeDeviceObj.network.name);
        return activeDevice || "Ethernet";
    }

    readonly property int wifiSignal: {
        const nets = wifiNetworks;
        for (let i = 0; i < nets.length; i++) {
            if (nets[i].inUse)
                return nets[i].signal;
        }
        return 0;
    }

    onActiveDeviceChanged: refreshIp()

    function refreshStatus(): void {
        refreshIp();
    }

    function refreshIp(): void {
        const dev = activeDevice;
        if (!dev || !/^[A-Za-z0-9_.-]{1,64}$/.test(dev)) {
            activeIp = "";
            return;
        }
        if (ipProc.running)
            return;
        // Direct argv without bash -c, strictly scoped to activeDevice
        ipProc.command = ["ip", "-4", "-o", "addr", "show", "dev", dev];
        ipProc.running = true;
    }

    function scanWifi(rescan: bool): void {
        if (!wifiDevice || !wifiEnabled)
            return;
        if (rescan && wifiDevice.scannerEnabled) {
            wifiDevice.scannerEnabled = false;
        }
        wifiDevice.scannerEnabled = true;
        scanStopTimer.restart();
    }

    function stopScan(): void {
        scanStopTimer.stop();
        if (wifiDevice && wifiDevice.scannerEnabled)
            wifiDevice.scannerEnabled = false;
    }

    function toggleWifi(): void {
        if (!hasWifiDevice)
            return;
        statusMessage = wifiEnabled ? "Turning Wi-Fi off..." : "Turning Wi-Fi on...";
        Networking.wifiEnabled = !wifiEnabled;
        statusClearTimer.restart();
    }

    function _findWifiNetwork(ssid: string): var {
        if (!wifiDevice || !wifiDevice.networks)
            return null;
        const raw = wifiDevice.networks.values;
        for (let i = 0; i < raw.length; i++) {
            const nw = raw[i];
            if (nw && String(nw.name || "").trim() === ssid)
                return nw;
        }
        return null;
    }

    function connectWifi(ssid: string, password: string): void {
        if (!ssid || !wifiDevice)
            return;
        const nw = _findWifiNetwork(ssid);
        if (!nw) {
            statusMessage = `Network "${ssid}" no longer in range`;
            statusClearTimer.restart();
            return;
        }
        _watchedNetwork = nw;
        statusMessage = `Connecting to ${ssid}...`;
        if (password && password.length > 0) {
            // Native D-Bus PSK handoff — never passes Wi-Fi passphrase via CLI argv
            nw.connectWithPsk(password);
        } else {
            nw.connect();
        }
        statusClearTimer.restart();
    }

    function disconnectActive(): void {
        if (!activeDeviceObj)
            return;
        statusMessage = `Disconnecting ${activeName}...`;
        activeDeviceObj.disconnect();
        statusClearTimer.restart();
    }

    Connections {
        target: net._watchedNetwork
        function onConnectionFailed(reason: int): void {
            const label = ConnectionFailReason.toString(reason);
            net.statusMessage = label ? `Connection failed (${label})` : "Connection failed";
            statusClearTimer.restart();
        }
        function onConnectedChanged(): void {
            if (net._watchedNetwork && net._watchedNetwork.connected) {
                net.statusMessage = "";
                net.refreshIp();
            }
        }
    }

    Process {
        id: ipProc
        stdout: StdioCollector {
            onStreamFinished: {
                const m = this.text.match(/\binet\s+([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)/);
                net.activeIp = m ? m[1] : "";
            }
        }
    }

    Timer {
        id: scanStopTimer
        interval: 8000
        repeat: false
        onTriggered: net.stopScan()
    }

    Timer {
        id: statusClearTimer
        interval: 4000
        repeat: false
        onTriggered: net.statusMessage = ""
    }

    Component.onCompleted: refreshIp()
}
