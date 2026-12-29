pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: nl

    property bool active: false
    property int temperature: 3800

    function enable(tempK: int): void {
        const clamped = Math.max(2000, Math.min(6500, tempK));
        temperature = clamped;
        active = true;
        applyProc.command = [
            "bash", "-c",
            `pkill -x hyprsunset 2>/dev/null; command -v hyprsunset >/dev/null && (nohup hyprsunset -t ${clamped} >/dev/null 2>&1 &)`
        ];
        applyProc.running = true;
    }

    function disable(): void {
        active = false;
        applyProc.command = ["bash", "-c", "pkill -x hyprsunset 2>/dev/null || true"];
        applyProc.running = true;
    }

    function toggle(): void {
        if (active)
            disable();
        else
            enable(temperature);
    }

    function setTemperature(tempK: int): void {
        temperature = Math.max(2000, Math.min(6500, tempK));
        if (active)
            debounceApply.restart();
    }

    Timer {
        id: debounceApply
        interval: 180
        repeat: false
        onTriggered: nl.enable(nl.temperature)
    }

    Process {
        id: applyProc
    }

    Process {
        id: detectProc
        command: ["bash", "-c", "pgrep -x hyprsunset >/dev/null && echo ON || echo OFF"]
        stdout: StdioCollector {
            onStreamFinished: nl.active = this.text.trim() === "ON"
        }
    }

    Component.onCompleted: detectProc.running = true
}
