pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: bt

    property bool available: false
    property bool powered: false
    property bool scanning: false
    property bool busy: false
    property int connectedCount: 0
    property string connectedDeviceName: ""
    property string statusMessage: ""

    // Array of { mac, name, connected, paired, battery }
    property var devices: []

    function parseState(raw: string): void {
        const lines = raw.split("\n");
        let hasCtrl = false;
        let isPow = false;
        let devs = [];
        let connCount = 0;
        let firstConnName = "";

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;
            if (line === "CTRL_OK") {
                hasCtrl = true;
            } else if (line.startsWith("POWER ")) {
                isPow = line.substring(6).trim().toLowerCase() === "yes";
            } else if (line.startsWith("DEV ")) {
                const parts = line.substring(4).split("|");
                if (parts.length >= 4) {
                    const mac = parts[0].trim();
                    const connected = parts[1].trim() === "yes";
                    const paired = parts[2].trim() === "yes";
                    const battery = parts[3].trim();
                    const name = parts.slice(4).join("|").trim() || mac;
                    if (connected) {
                        connCount++;
                        if (!firstConnName)
                            firstConnName = name;
                    }
                    devs.push({
                        mac: mac,
                        name: name,
                        connected: connected,
                        paired: paired,
                        battery: battery
                    });
                }
            }
        }

        devs.sort(function(a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            return a.name.localeCompare(b.name);
        });

        available = hasCtrl;
        powered = hasCtrl && isPow;
        connectedCount = connCount;
        connectedDeviceName = firstConnName;
        devices = devs;
    }

    function refresh(): void {
        if (!refreshProc.running)
            refreshProc.running = true;
    }

    function togglePower(): void {
        if (actionProc.running || !available)
            return;
        busy = true;
        const next = powered ? "off" : "on";
        statusMessage = powered ? "Powering Bluetooth off..." : "Powering Bluetooth on...";
        actionProc.command = ["bluetoothctl", "power", next];
        actionProc.running = true;
    }

    function toggleDevice(mac: string, isConnected: bool): void {
        if (actionProc.running || !mac)
            return;
        busy = true;
        statusMessage = isConnected ? "Disconnecting..." : "Connecting...";
        const cmd = isConnected ? "disconnect" : "connect";
        actionProc.command = ["bash", "-c", `bluetoothctl ${cmd} "${mac}"`];
        actionProc.running = true;
    }

    function startScan(): void {
        if (scanProc.running || !powered)
            return;
        scanning = true;
        statusMessage = "Scanning for devices (8s)...";
        scanProc.command = ["bash", "-c", "bluetoothctl --timeout 8 scan on >/dev/null 2>&1 || true"];
        scanProc.running = true;
    }

    Process {
        id: refreshProc
        command: [
            "bash", "-c",
            "info=$(bluetoothctl show 2>/dev/null); "
            + "if echo \"$info\" | grep -q 'Controller '; then "
            + "  echo CTRL_OK; "
            + "  pow=$(echo \"$info\" | awk '/Powered:/{print $2; exit}'); "
            + "  echo \"POWER ${pow:-no}\"; "
            + "  bluetoothctl devices 2>/dev/null | while read -r _ mac rest; do "
            + "    [ -z \"$mac\" ] && continue; "
            + "    di=$(bluetoothctl info \"$mac\" 2>/dev/null); "
            + "    c=$(echo \"$di\" | awk '/Connected:/{print $2; exit}'); "
            + "    p=$(echo \"$di\" | awk '/Paired:/{print $2; exit}'); "
            + "    b=$(echo \"$di\" | sed -n 's/.*Battery Percentage:.*(\\([0-9]*\\)).*/\\1%/p' | head -n1); "
            + "    echo \"DEV ${mac}|${c:-no}|${p:-no}|${b}|${rest}\"; "
            + "  done; "
            + "fi"
        ]
        stdout: StdioCollector {
            onStreamFinished: bt.parseState(this.text)
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: function(code) {
            bt.busy = false;
            if (code !== 0)
                bt.statusMessage = "Bluetooth action failed";
            else
                bt.statusMessage = "";
            bt.refresh();
        }
    }

    Process {
        id: scanProc
        onExited: {
            bt.scanning = false;
            bt.statusMessage = "";
            bt.refresh();
        }
    }

    Timer {
        interval: 12000
        repeat: true
        running: true
        onTriggered: bt.refresh()
    }

    Component.onCompleted: refresh()
}
