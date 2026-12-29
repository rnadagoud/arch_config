pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: nl

    property bool active: false
    property int temperature: 3800

    property bool _hasPending: false
    property bool _pendingActive: false
    property int _pendingTemp: 3800

    function _runSerialized(wantActive: bool, tempK: int): void {
        if (applyProc.running) {
            _hasPending = true;
            _pendingActive = wantActive;
            _pendingTemp = tempK;
            return;
        }
        _hasPending = false;
        if (wantActive) {
            applyProc.command = [
                "bash", "-c",
                "pkill -x hyprsunset 2>/dev/null || true; "
                + "for _ in $(seq 1 20); do pgrep -x hyprsunset >/dev/null || break; sleep 0.05; done; "
                + "if command -v hyprsunset >/dev/null 2>&1; then nohup hyprsunset -t \"$1\" >/dev/null 2>&1 </dev/null & fi",
                "--", String(tempK)
            ];
        } else {
            applyProc.command = [
                "bash", "-c",
                "pkill -x hyprsunset 2>/dev/null || true; "
                + "for _ in $(seq 1 20); do pgrep -x hyprsunset >/dev/null || break; sleep 0.05; done"
            ];
        }
        applyProc.running = true;
    }

    function enable(tempK: int): void {
        const clamped = Math.max(2000, Math.min(6500, tempK));
        temperature = clamped;
        active = true;
        _runSerialized(true, clamped);
    }

    function disable(): void {
        active = false;
        debounceApply.stop();
        _runSerialized(false, temperature);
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
        onTriggered: {
            if (nl.active)
                nl.enable(nl.temperature);
        }
    }

    Process {
        id: applyProc
        onExited: {
            if (nl._hasPending) {
                const want = nl._pendingActive;
                const temp = nl._pendingTemp;
                nl._hasPending = false;
                nl._runSerialized(want, temp);
            }
        }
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
