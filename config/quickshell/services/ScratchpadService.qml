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

    Process {
        id: initProc
        command: ["bash", "-c", `mkdir -p "${pad.stateDir}" && touch "${pad.notePath}"`]
        onExited: pad.dirReady = true
    }

    Timer {
        id: saveDebounce
        interval: 400
        repeat: false
        onTriggered: {
            if (pad.loaded && pad.dirReady)
                noteFile.setText(pad.text);
        }
    }

    function updateText(newText: string): void {
        if (text === newText)
            return;
        text = newText;
        saveDebounce.restart();
    }

    FileView {
        id: noteFile
        path: pad.dirReady ? pad.notePath : ""
        atomicWrites: true
        onLoaded: {
            pad.text = text();
            pad.loaded = true;
        }
        onLoadFailed: {
            pad.loaded = true;
        }
    }

    Component.onCompleted: initProc.running = true
}
