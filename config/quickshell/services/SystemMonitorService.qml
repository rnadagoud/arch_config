pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: sys

    // CPU
    property real cpuPercent: 0
    property int cpuTemp: 0
    property var cpuCores: []
    readonly property ListModel cpuCoreModel: ListModel {}
    property string loadAvg: "0.00"

    // Memory & Swap
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real memPercent: 0
    property real swapUsedGb: 0
    property real swapTotalGb: 0

    // GPU (NVIDIA)
    property bool hasGpu: false
    property string gpuName: "GPU"
    property real gpuPercent: 0
    property int gpuTemp: 0
    property int gpuVramUsedMb: 0
    property int gpuVramTotalMb: 0
    property real gpuPowerW: 0
    property int gpuClockMhz: 0

    // Network & Disk & Uptime
    property real netRxBps: 0
    property real netTxBps: 0
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property real diskPercent: 0
    property string uptimeText: "0m"

    // Rolling 30-sample histories (0..100 normalized for charts, raw for net)
    readonly property int maxSamples: 30
    property var cpuHistory: [0, 0]
    property var gpuHistory: [0, 0]
    property var memHistory: [0, 0]
    property var netRxHistory: [0, 0]
    property var netTxHistory: [0, 0]

    // Internal delta tracking
    property var _prevCpu: null
    property var _prevCores: ({})
    property real _prevRx: -1
    property real _prevTx: -1
    property real _prevTimeMs: 0

    function _pushHistory(arr: var, val: real): var {
        const next = arr ? arr.slice() : [];
        next.push(val);
        while (next.length > maxSamples)
            next.shift();
        return next;
    }

    function formatRate(bps: real): string {
        if (bps >= 1048576)
            return `${(bps / 1048576).toFixed(1)} MB/s`;
        if (bps >= 1024)
            return `${(bps / 1024).toFixed(0)} KB/s`;
        return `${Math.round(bps)} B/s`;
    }

    function formatUptime(totalSeconds: real): string {
        const s = Math.max(0, Math.floor(totalSeconds));
        const d = Math.floor(s / 86400);
        const h = Math.floor((s % 86400) / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (d > 0)
            return `${d}d ${h}h ${m}m`;
        if (h > 0)
            return `${h}h ${m}m`;
        return `${m}m`;
    }

    function _syncCoreModel(coreUsages: var): void {
        while (cpuCoreModel.count > coreUsages.length)
            cpuCoreModel.remove(cpuCoreModel.count - 1);
        for (let i = 0; i < coreUsages.length; i++) {
            if (i < cpuCoreModel.count)
                cpuCoreModel.setProperty(i, "usage", coreUsages[i]);
            else
                cpuCoreModel.append({ usage: coreUsages[i] });
        }
    }

    function parseSample(raw: string): void {
        const now = Date.now();
        const staleThresholdMs = Math.max(4000, Config.dashboard.pollIntervalMs * 2.5);
        const wasIdleGap = _prevTimeMs > 0 && (now - _prevTimeMs) > staleThresholdMs;

        if (wasIdleGap) {
            _prevCpu = null;
            _prevCores = ({});
            _prevRx = -1;
            _prevTx = -1;
        }

        const dtSec = (_prevTimeMs > 0 && !wasIdleGap) ? Math.max(0.2, (now - _prevTimeMs) / 1000.0) : 1.0;
        _prevTimeMs = now;

        const lines = raw.split("\n");
        let coreUsages = [];
        let memTotalKb = 0, memAvailKb = 0, swapTotalKb = 0, swapFreeKb = 0;
        let rxSum = 0, txSum = 0;
        let hadCpuDelta = false;
        let hadNetDelta = false;

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line)
                continue;

            if (line.startsWith("CPU ")) {
                const parts = line.substring(4).trim().split(/\s+/);
                const key = parts[0];
                const nums = parts.slice(1).map(Number);
                const idle = (nums[3] || 0) + (nums[4] || 0);
                let total = 0;
                for (let k = 0; k < nums.length; k++)
                    total += (nums[k] || 0);

                if (key === "cpu") {
                    if (_prevCpu) {
                        const dTotal = total - _prevCpu.total;
                        const dIdle = idle - _prevCpu.idle;
                        if (dTotal > 0) {
                            cpuPercent = Math.max(0, Math.min(100, ((dTotal - dIdle) / dTotal) * 100));
                            hadCpuDelta = true;
                        }
                    }
                    _prevCpu = { total: total, idle: idle };
                } else if (key.startsWith("cpu")) {
                    const prev = _prevCores[key];
                    let pct = 0;
                    if (prev) {
                        const dT = total - prev.total;
                        const dI = idle - prev.idle;
                        if (dT > 0)
                            pct = Math.max(0, Math.min(100, ((dT - dI) / dT) * 100));
                    }
                    _prevCores[key] = { total: total, idle: idle };
                    coreUsages.push(Math.round(pct));
                }
            } else if (line.startsWith("MEM ")) {
                const parts = line.substring(4).trim().split(/\s+/);
                const label = parts[0];
                const kb = Number(parts[1]) || 0;
                if (label === "MemTotal:") memTotalKb = kb;
                else if (label === "MemAvailable:") memAvailKb = kb;
                else if (label === "SwapTotal:") swapTotalKb = kb;
                else if (label === "SwapFree:") swapFreeKb = kb;
            } else if (line.startsWith("UPTIME ")) {
                const secs = Number(line.substring(7).trim().split(/\s+/)[0]) || 0;
                uptimeText = formatUptime(secs);
            } else if (line.startsWith("LOAD ")) {
                loadAvg = line.substring(5).trim().split(/\s+/).slice(0, 3).join("  ");
            } else if (line.startsWith("TEMP ")) {
                const t = Number(line.substring(5).trim()) || 0;
                if (t > 0)
                    cpuTemp = t > 1000 ? Math.round(t / 1000) : Math.round(t);
            } else if (line.startsWith("NET ")) {
                const body = line.substring(4).trim();
                const colonIdx = body.indexOf(":");
                if (colonIdx > 0) {
                    const iface = body.substring(0, colonIdx).trim();
                    if (iface !== "lo") {
                        const cols = body.substring(colonIdx + 1).trim().split(/\s+/);
                        rxSum += Number(cols[0]) || 0;
                        txSum += Number(cols[8]) || 0;
                    }
                }
            } else if (line.startsWith("DISK ")) {
                const cols = line.substring(5).trim().split(/\s+/);
                const totalB = Number(cols[0]) || 0;
                const usedB = Number(cols[1]) || 0;
                if (totalB > 0) {
                    diskTotalGb = totalB / 1073741824.0;
                    diskUsedGb = usedB / 1073741824.0;
                    diskPercent = (usedB / totalB) * 100.0;
                }
            } else if (line.startsWith("GPU ")) {
                const cols = line.substring(4).split(",").map(s => s.trim());
                if (cols.length >= 7) {
                    hasGpu = true;
                    gpuName = cols[0].replace("NVIDIA GeForce ", "");
                    gpuPercent = Number(cols[1]) || 0;
                    gpuTemp = Math.round(Number(cols[2]) || 0);
                    gpuVramUsedMb = Math.round(Number(cols[3]) || 0);
                    gpuVramTotalMb = Math.round(Number(cols[4]) || 0);
                    gpuPowerW = Number(cols[5]) || 0;
                    gpuClockMhz = Math.round(Number(cols[6]) || 0);
                }
            }
        }

        if (coreUsages.length > 0 && hadCpuDelta) {
            cpuCores = coreUsages;
            _syncCoreModel(coreUsages);
        } else if (coreUsages.length > 0 && cpuCoreModel.count === 0) {
            cpuCores = coreUsages;
            _syncCoreModel(coreUsages);
        }

        if (memTotalKb > 0) {
            const usedKb = Math.max(0, memTotalKb - memAvailKb);
            memTotalGb = memTotalKb / 1048576.0;
            memUsedGb = usedKb / 1048576.0;
            memPercent = (usedKb / memTotalKb) * 100.0;
        }
        if (swapTotalKb > 0) {
            swapTotalGb = swapTotalKb / 1048576.0;
            swapUsedGb = Math.max(0, swapTotalKb - swapFreeKb) / 1048576.0;
        } else {
            swapTotalGb = 0;
            swapUsedGb = 0;
        }

        if (_prevRx >= 0 && rxSum >= _prevRx) {
            netRxBps = (rxSum - _prevRx) / dtSec;
            hadNetDelta = true;
        }
        if (_prevTx >= 0 && txSum >= _prevTx) {
            netTxBps = (txSum - _prevTx) / dtSec;
            hadNetDelta = true;
        }
        _prevRx = rxSum;
        _prevTx = txSum;

        if (hadCpuDelta)
            cpuHistory = _pushHistory(cpuHistory, cpuPercent);
        gpuHistory = _pushHistory(gpuHistory, gpuPercent);
        memHistory = _pushHistory(memHistory, memPercent);
        if (hadNetDelta) {
            netRxHistory = _pushHistory(netRxHistory, netRxBps);
            netTxHistory = _pushHistory(netTxHistory, netTxBps);
        }

        // After an idle gap reset, grab one quick delta sample so charts update promptly
        if (wasIdleGap && ShellState.dashboardOpen)
            baselineFollowupTimer.restart();
    }

    Process {
        id: probeProc
        command: [
            "bash", "-c",
            "awk '/^cpu/{print \"CPU\", $0}' /proc/stat; "
            + "awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/{print \"MEM\", $1, $2}' /proc/meminfo; "
            + "echo \"UPTIME $(cat /proc/uptime)\"; "
            + "echo \"LOAD $(cat /proc/loadavg)\"; "
            + "for h in /sys/class/hwmon/hwmon*; do "
            + "  n=$(cat \"$h/name\" 2>/dev/null); "
            + "  if [[ \"$n\" == \"k10temp\" || \"$n\" == \"coretemp\" || \"$n\" == \"zenpower\" ]]; then "
            + "    t=$(cat \"$h/temp1_input\" 2>/dev/null); [ -n \"$t\" ] && echo \"TEMP $t\" && break; "
            + "  fi; "
            + "done; "
            + "awk 'NR>2{print \"NET\", $0}' /proc/net/dev; "
            + "df -B1 --output=size,used / | awk 'NR==2{print \"DISK\", $1, $2}'; "
            + "command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,clocks.gr --format=csv,noheader,nounits 2>/dev/null | head -n 1 | sed 's/^/GPU /'"
        ]
        stdout: StdioCollector {
            onStreamFinished: sys.parseSample(this.text)
        }
    }

    Process {
        id: uptimeProc
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const secs = Number((this.text || "").trim().split(/\s+/)[0]) || 0;
                if (secs > 0)
                    sys.uptimeText = sys.formatUptime(secs);
            }
        }
    }

    function pollNow(): void {
        if (!probeProc.running)
            probeProc.running = true;
    }

    function refreshUptime(): void {
        if (!uptimeProc.running)
            uptimeProc.running = true;
    }

    Timer {
        id: baselineFollowupTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (ShellState.dashboardOpen)
                sys.pollNow();
        }
    }

    Timer {
        id: pollTimer
        interval: Math.max(800, Config.dashboard.pollIntervalMs)
        repeat: true
        running: ShellState.dashboardOpen
        triggeredOnStart: true
        onTriggered: sys.pollNow()
    }

    // Grab an initial lightweight uptime at startup; full probe runs when Dashboard opens
    Component.onCompleted: refreshUptime()
}
