pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: clip

    // Array of { id, rawLine, preview, isImage }
    property var entries: []
    property bool loading: false
    property var _deleteQueue: []

    function refresh(): void {
        if (listProc.running)
            return;
        loading = true;
        listProc.running = true;
    }

    function copyEntry(rawLine: string): void {
        if (!rawLine)
            return;
        // Pass line safely via argv to avoid shell-quoting issues
        Quickshell.execDetached([
            "bash", "-c",
            "printf '%s\\n' \"$1\" | cliphist decode | wl-copy",
            "--", rawLine
        ]);
    }

    function _runNextDelete(): void {
        if (delProc.running)
            return;
        if (_deleteQueue.length === 0) {
            refresh();
            return;
        }
        const q = _deleteQueue.slice();
        const nextCmd = q.shift();
        _deleteQueue = q;
        delProc.command = nextCmd;
        delProc.running = true;
    }

    function deleteEntry(rawLine: string): void {
        if (!rawLine)
            return;
        const cmd = [
            "bash", "-c",
            "printf '%s\\n' \"$1\" | cliphist delete",
            "--", rawLine
        ];
        const q = _deleteQueue.slice();
        q.push(cmd);
        _deleteQueue = q;
        _runNextDelete();
    }

    function wipeAll(): void {
        _deleteQueue = [["cliphist", "wipe"]];
        _runNextDelete();
    }

    Process {
        id: listProc
        command: ["bash", "-c", "command -v cliphist >/dev/null && cliphist list | head -n 60 || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                clip.loading = false;
                const lines = this.text.split("\n");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line || !line.trim())
                        continue;
                    const tabIdx = line.indexOf("\t");
                    const id = tabIdx > 0 ? line.substring(0, tabIdx) : String(i);
                    const body = tabIdx > 0 ? line.substring(tabIdx + 1) : line;
                    const isImg = body.startsWith("[[ binary data");
                    out.push({
                        id: id,
                        rawLine: line,
                        preview: isImg ? body.replace(/^\[\[\s*|\s*\]\]$/g, "") : body.trim(),
                        isImage: isImg
                    });
                }
                clip.entries = out;
            }
        }
    }

    Process {
        id: delProc
        onExited: clip._runNextDelete()
    }
}
