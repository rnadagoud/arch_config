pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: pad

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/shell"
    readonly property string notePath: stateDir + "/scratchpad.txt"

    property string text: ""
    property bool dirReady: false
    property bool loaded: false
    property bool _dirty: false

    Process {
        id: initProc
        command: [
            "bash", "-c",
            "mkdir -p \"$1\" && touch \"$2\"",
            "--", pad.stateDir, pad.notePath
        ]
        onExited: pad.dirReady = true
    }

    Timer {
        id: saveDebounce
        interval: 400
        repeat: false
        onTriggered: pad.flush()
    }

    function updateText(newText: string): void {
        if (text === newText)
            return;
        text = newText;
        _dirty = true;
        saveDebounce.restart();
    }

    function flush(): void {
        saveDebounce.stop();
        if (_dirty && loaded && dirReady) {
            _dirty = false;
            noteFile.setText(text);
        }
    }

    FileView {
        id: noteFile
        path: pad.dirReady ? pad.notePath : ""
        atomicWrites: true
        onLoaded: {
            pad.loaded = true;
            if (pad._dirty) {
                // User edited before initial load completed; persist user's edits
                pad.flush();
            } else {
                pad.text = text();
            }
        }
        onLoadFailed: {
            pad.loaded = true;
            if (pad._dirty)
                pad.flush();
        }
    }

    Component.onCompleted: initProc.running = true
    Component.onDestruction: flush()
}
