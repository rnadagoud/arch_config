pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: net

    property bool connected: false
    // "ethernet" | "wifi" | "none"
    property string connectionType: "none"
    property string activeName: "Offline"
    property string activeDevice: ""
    property string activeIp: ""
    property int wifiSignal: 0

    property bool wifiEnabled: false
    property bool hasWifiDevice: false
    property bool scanning: false
    property bool busy: false
    property string statusMessage: ""

    // Array of { ssid, signal, security, inUse }
    property var wifiNetworks: []

    function parseStatus(raw: string): void {
        const lines = raw.split("\n");
        let foundActive = false;
        let wifiRadio = false;
        let hasWifi = false;
        let activeType = "none";
        let activeNm = "Offline";
        let activeDev = "";
        let ipAddr = "";

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            if (line.startsWith("RADIO ")) {
                wifiRadio = line.substring(6).trim().toLowerCase() === "enabled";
            } else if (line.startsWith("DEV ")) {
                const cols = line.substring(4).split(":");
                const dev = cols[0] || "";
                const type = cols[1] || "";
                const st = cols[2] || "";
                const conn = cols.slice(3).join(":") || "";
                if (type === "wifi")
                    hasWifi = true;
                if (st === "connected" && (type === "ethernet" || type === "wifi")) {
                    // Prefer ethernet if both connected, otherwise first active
                    if (!foundActive || type === "ethernet") {
                        foundActive = true;
                        activeType = type;
                        activeNm = conn || dev;
                        activeDev = dev;
                    }
                }
            } else if (line.startsWith("IP ")) {
                const val = line.substring(3).trim();
                if (val && !ipAddr)
                    ipAddr = val.split("/")[0];
            }
        }

        wifiEnabled = wifiRadio;
        hasWifiDevice = hasWifi;
        connected = foundActive;
        connectionType = activeType;
        activeName = activeNm;
        activeDevice = activeDev;
        activeIp = ipAddr;
    }

    function parseWifiList(raw: string): void {
        scanning = false;
        const lines = raw.split("\n");
        const bySsid = {};
        let activeSig = 0;

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            if (!line.trim())
                continue;
            // Format: IN-USE:SIGNAL:SECURITY:SSID (escaped colons possible in nmcli -t)
            const parts = line.split(":");
            if (parts.length < 4)
                continue;
            const inUse = parts[0].trim() === "*";
            const signal = Math.max(0, Math.min(100, parseInt(parts[1], 10) || 0));
            const security = parts[2].trim();
            const ssid = parts.slice(3).join(":").replace(/\\:/g, ":").trim();
            if (!ssid)
                continue;
            if (inUse)
                activeSig = signal;

            const existing = bySsid[ssid];
            if (!existing || inUse || (!existing.inUse && signal > existing.signal)) {
                bySsid[ssid] = {
                    ssid: ssid,
                    signal: signal,
                    security: security,
                    secured: security.length > 0 && security !== "--",
                    inUse: inUse
                };
            }
        }

        const list = Object.values(bySsid);
        list.sort(function(a, b) {
            if (a.inUse !== b.inUse)
                return a.inUse ? -1 : 1;
            return b.signal - a.signal;
        });

        wifiNetworks = list;
        if (activeSig > 0)
            wifiSignal = activeSig;
    }

    function refreshStatus(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function scanWifi(rescan: bool): void {
        if (scanProc.running)
            return;
        scanning = true;
        const rescanFlag = rescan ? "--rescan yes" : "--rescan auto";
        scanProc.command = [
            "bash", "-c",
            `nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list ${rescanFlag} 2>/dev/null`
        ];
        scanProc.running = true;
    }

    function toggleWifi(): void {
        if (actionProc.running)
            return;
        busy = true;
        const next = wifiEnabled ? "off" : "on";
        statusMessage = wifiEnabled ? "Turning Wi-Fi off..." : "Turning Wi-Fi on...";
        actionProc.command = ["nmcli", "radio", "wifi", next];
        actionProc.running = true;
    }

    function connectWifi(ssid: string, password: string): void {
        if (actionProc.running || !ssid)
            return;
        busy = true;
        statusMessage = `Connecting to ${ssid}...`;
        if (password && password.length > 0)
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid, "password", password];
        else
            actionProc.command = ["nmcli", "device", "wifi", "connect", ssid];
        actionProc.running = true;
    }

    function disconnectActive(): void {
        if (actionProc.running || !activeDevice)
            return;
        busy = true;
        statusMessage = `Disconnecting ${activeName}...`;
        actionProc.command = ["nmcli", "device", "disconnect", activeDevice];
        actionProc.running = true;
    }

    Process {
        id: statusProc
        command: [
            "bash", "-c",
            "echo \"RADIO $(nmcli radio wifi 2>/dev/null)\"; "
            + "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null | sed 's/^/DEV /'; "
            + "nmcli -t -f IP4.ADDRESS device show 2>/dev/null | awk -F: 'NF>1 && $2!=\"\" && $2 !~ /^127\\./{print \"IP\", $2; exit}'"
        ]
        stdout: StdioCollector {
            onStreamFinished: net.parseStatus(this.text)
        }
    }

    Process {
        id: scanProc
        stdout: StdioCollector {
            onStreamFinished: net.parseWifiList(this.text)
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: function(code) {
            net.busy = false;
            if (code !== 0) {
                const err = (stderr.text || stdout.text || "").trim();
                net.statusMessage = err.length > 0 ? err.split("\n")[0] : "Connection failed";
            } else {
                net.statusMessage = "";
            }
            net.refreshStatus();
            if (net.hasWifiDevice)
                net.scanWifi(false);
        }
    }

    Timer {
        interval: 10000
        repeat: true
        running: true
        onTriggered: net.refreshStatus()
    }

    Component.onCompleted: refreshStatus()
}
