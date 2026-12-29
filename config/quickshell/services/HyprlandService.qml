pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: hypr

    readonly property var focusedMonitor: Hyprland.focusedMonitor
    readonly property var activeToplevel: Hyprland.activeToplevel
    readonly property var workspaces: Hyprland.workspaces
    readonly property var monitors: Hyprland.monitors
    readonly property var toplevels: Hyprland.toplevels

    // Detailed client geometry from `hyprctl clients -j` + monitor geometry
    // Used by the Live Workspace Overview to place ScreencopyView thumbnails accurately.
    property var clientGeometry: []
    property var monitorGeometryById: ({})

    readonly property string activeWindowTitle: {
        const win = Hyprland.activeToplevel;
        if (!win)
            return "";
        return win.title || "";
    }

    readonly property string activeWindowClass: {
        const win = Hyprland.activeToplevel;
        if (!win)
            return "";
        if (win.lastIpcObject && win.lastIpcObject.class)
            return String(win.lastIpcObject.class);
        return "";
    }

    function monitorFor(screen: var): var {
        return Hyprland.monitorFor(screen);
    }

    function workspaceById(wsId: int): var {
        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === wsId)
                return list[i];
        }
        return null;
    }

    function isWorkspaceOccupied(wsId: int): bool {
        const ws = workspaceById(wsId);
        return ws !== null;
    }

    function isWorkspaceUrgent(wsId: int): bool {
        const ws = workspaceById(wsId);
        return ws !== null && !!ws.urgent;
    }

    function activeWorkspaceIdFor(screen: var): int {
        const mon = Hyprland.monitorFor(screen);
        if (mon && mon.activeWorkspace)
            return mon.activeWorkspace.id;
        if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace)
            return Hyprland.focusedMonitor.activeWorkspace.id;
        return 1;
    }

    function _normAddr(addr: string): string {
        return String(addr || "").toLowerCase().replace(/^0x/, "");
    }

    function toplevelForAddress(addr: string): var {
        const target = _normAddr(addr);
        if (!target)
            return null;
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++) {
            const tl = list[i];
            if (tl && _normAddr(tl.address) === target)
                return tl;
        }
        return null;
    }

    function iconForClass(winClass: string): string {
        if (!winClass)
            return "";
        const entry = DesktopEntries.heuristicLookup(winClass);
        if (entry && entry.icon) {
            const resolved = Quickshell.iconPath(entry.icon, true);
            if (resolved)
                return resolved;
        }
        const direct = Quickshell.iconPath(winClass.toLowerCase(), true);
        return direct || "";
    }

    function clientsOnWorkspace(wsId: int): var {
        const out = [];
        for (let i = 0; i < clientGeometry.length; i++) {
            const c = clientGeometry[i];
            if (c && c.workspaceId === wsId)
                out.push(c);
        }
        return out;
    }

    function refreshOverviewGeometry(): void {
        Hyprland.refreshToplevels();
        if (!geomProc.running)
            geomProc.running = true;
    }

    function _parseGeometry(raw: string): void {
        try {
            const sep = "\n---MONS---\n";
            const idx = raw.indexOf(sep);
            if (idx < 0)
                return;
            const clientsJson = JSON.parse(raw.substring(0, idx) || "[]");
            const monsJson = JSON.parse(raw.substring(idx + sep.length) || "[]");

            const monMap = {};
            for (let m = 0; m < monsJson.length; m++) {
                const mon = monsJson[m];
                if (!mon)
                    continue;
                const sc = (mon.scale && mon.scale > 0) ? mon.scale : 1.0;
                monMap[mon.id] = {
                    id: mon.id,
                    name: mon.name || "",
                    x: mon.x || 0,
                    y: mon.y || 0,
                    width: (mon.width || 1920) / sc,
                    height: (mon.height || 1080) / sc
                };
            }
            monitorGeometryById = monMap;

            const parsed = [];
            for (let i = 0; i < clientsJson.length; i++) {
                const c = clientsJson[i];
                if (!c || !c.mapped || c.hidden)
                    continue;
                const wsId = (c.workspace && c.workspace.id) ? c.workspace.id : -1;
                if (wsId <= 0)
                    continue;
                const mon = monMap[c.monitor] || { x: 0, y: 0, width: 1920, height: 1080 };
                const atX = (c.at && c.at.length >= 2) ? c.at[0] : mon.x;
                const atY = (c.at && c.at.length >= 2) ? c.at[1] : mon.y;
                const szW = (c.size && c.size.length >= 2) ? c.size[0] : 400;
                const szH = (c.size && c.size.length >= 2) ? c.size[1] : 300;

                const normX = Math.max(0, Math.min(0.95, (atX - mon.x) / Math.max(1, mon.width)));
                const normY = Math.max(0, Math.min(0.95, (atY - mon.y) / Math.max(1, mon.height)));
                const normW = Math.max(0.06, Math.min(1.0 - normX, szW / Math.max(1, mon.width)));
                const normH = Math.max(0.06, Math.min(1.0 - normY, szH / Math.max(1, mon.height)));

                const addr = String(c.address || "");
                const tl = toplevelForAddress(addr);
                const cls = String(c.class || c.initialClass || "");

                parsed.push({
                    address: addr,
                    title: String(c.title || cls || "Window"),
                    winClass: cls,
                    workspaceId: wsId,
                    floating: !!c.floating,
                    normX: normX,
                    normY: normY,
                    normW: normW,
                    normH: normH,
                    focusOrder: c.focusHistoryID || 0,
                    iconPath: iconForClass(cls),
                    waylandToplevel: tl ? tl.wayland : null
                });
            }

            // Paint tiled windows first, then floating windows on top
            parsed.sort(function(a, b) {
                if (a.floating !== b.floating)
                    return a.floating ? 1 : -1;
                return b.focusOrder - a.focusOrder;
            });

            clientGeometry = parsed;
        } catch (e) {
            console.warn("[HyprlandService] Failed parsing client geometry:", e);
        }
    }

    Process {
        id: geomProc
        command: [
            "bash", "-c",
            "hyprctl clients -j 2>/dev/null; printf '\\n---MONS---\\n'; hyprctl monitors -j 2>/dev/null"
        ]
        stdout: StdioCollector {
            onStreamFinished: hypr._parseGeometry(this.text)
        }
    }

    // Refresh geometry automatically on Hyprland window/workspace events while Overview is open
    Connections {
        target: Hyprland
        function onRawEvent(event: var): void {
            if (!ShellState.overviewOpen)
                return;
            const nm = event ? String(event.name || "") : "";
            if (nm === "openwindow" || nm === "closewindow" || nm === "movewindow"
                || nm === "movewindowv2" || nm === "workspace" || nm === "workspacev2"
                || nm === "windowtitle" || nm === "changefloatingmode" || nm === "fullscreen") {
                eventRefreshTimer.restart();
            }
        }
    }

    Timer {
        id: eventRefreshTimer
        interval: 60
        repeat: false
        onTriggered: hypr.refreshOverviewGeometry()
    }

    function switchWorkspace(wsId: int): void {
        const ws = workspaceById(wsId);
        if (ws && typeof ws.activate === "function") {
            ws.activate();
            return;
        }
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsId} })`);
    }

    function stepWorkspace(delta: int): void {
        const rel = delta > 0 ? "e+1" : "e-1";
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${rel}" })`);
    }

    function focusWindow(address: string, wsId: int): void {
        if (wsId > 0)
            switchWorkspace(wsId);
        const tl = toplevelForAddress(address);
        if (tl && tl.wayland && typeof tl.wayland.activate === "function") {
            tl.wayland.activate();
            return;
        }
        if (address && address.length > 0)
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }

    function closeWindow(address: string): void {
        if (!address)
            return;
        Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${address}" })`);
        eventRefreshTimer.restart();
    }

    function moveWindowToWorkspace(address: string, wsId: int): void {
        if (!address || wsId <= 0)
            return;
        Hyprland.dispatch(`hl.dsp.window.move({ window = "address:${address}", workspace = ${wsId}, follow = false })`);
        eventRefreshTimer.restart();
    }
}
