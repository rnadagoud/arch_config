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
        const mons = Hyprland.monitors.values;
        if (!screen || !screen.name)
            return null;
        const target = String(screen.name);
        for (let i = 0; i < mons.length; i++) {
            if (mons[i] && mons[i].name === target)
                return mons[i];
        }
        return null;
    }

    function workspaceById(wsId: int): var {
        const list = Hyprland.workspaces.values;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === wsId)
                return list[i];
        }
        return null;
    }

    function workspaceMonitorName(wsId: int): string {
        const ws = workspaceById(wsId);
        if (!ws)
            return "";
        if (ws.monitor && ws.monitor.name)
            return String(ws.monitor.name);
        if (ws.lastIpcObject && ws.lastIpcObject.monitor)
            return String(ws.lastIpcObject.monitor);
        return "";
    }

    // Eagerly initialize Hyprland IPC models at singleton startup so lazy
    // property bindings in Workspaces never trigger synchronous re-entry.
    Component.onCompleted: {
        const _m = Hyprland.monitors.values;
        const _w = Hyprland.workspaces.values;
        const _t = Hyprland.toplevels.values;
    }

    function isWorkspaceOccupied(wsId: int): bool {
        const ws = workspaceById(wsId);
        if (!ws)
            return false;
        if (ws.lastIpcObject && typeof ws.lastIpcObject.windows === "number")
            return ws.lastIpcObject.windows > 0;
        const tls = Hyprland.toplevels.values;
        for (let i = 0; i < tls.length; i++) {
            const tl = tls[i];
            if (tl && tl.workspace && tl.workspace.id === wsId)
                return true;
        }
        return false;
    }

    function isWorkspaceUrgent(wsId: int): bool {
        const ws = workspaceById(wsId);
        return ws !== null && !!ws.urgent;
    }

    function activeWorkspaceIdFor(screen: var): int {
        const _wss = Hyprland.workspaces.values;
        const mon = monitorFor(screen);
        if (mon && mon.activeWorkspace)
            return mon.activeWorkspace.id;
        if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.activeWorkspace)
            return Hyprland.focusedMonitor.activeWorkspace.id;
        return 1;
    }

    function isWorkspaceActiveOnOtherScreen(wsId: int, screen: var): bool {
        const mons = Hyprland.monitors.values;
        const myName = screen && screen.name ? String(screen.name) : "";
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i];
            if (!m || !m.activeWorkspace)
                continue;
            if (m.name !== myName && m.activeWorkspace.id === wsId)
                return true;
        }
        return false;
    }

    // Returns sorted positive workspace IDs keeping stable 1..N slot positions across
    // monitors (so in "dots" mode, dot #2 is always workspace 2 and dot #3 is always 3).
    function workspaceIdsForScreen(screen: var, minCount: int, showEmpty: bool): var {
        const _wss = Hyprland.workspaces.values;
        const _tls = Hyprland.toplevels.values;
        const _mons = Hyprland.monitors.values;

        const activeId = activeWorkspaceIdFor(screen);
        const idSet = {};

        if (showEmpty) {
            const limit = Math.max(1, minCount);
            for (let id = 1; id <= limit; id++)
                idSet[id] = true;
        }

        if (activeId > 0)
            idSet[activeId] = true;

        // Include any occupied or active workspaces (including > minCount)
        for (let i = 0; i < _wss.length; i++) {
            const ws = _wss[i];
            if (!ws || ws.id <= 0)
                continue;
            if (ws.id === activeId || isWorkspaceOccupied(ws.id))
                idSet[ws.id] = true;
        }

        const out = Object.keys(idSet).map(function(k) { return parseInt(k, 10); });
        out.sort(function(a, b) { return a - b; });
        if (out.length === 0)
            out.push(activeId > 0 ? activeId : 1);
        return out;
    }

    function _normAddr(addr: string): string {
        return String(addr || "").toLowerCase().replace(/^0x/, "");
    }

    function _isSafeAddress(addr: string): bool {
        return /^(0x)?[0-9a-fA-F]{1,20}$/.test(String(addr || ""));
    }

    function _isSafeMonitorName(name: string): bool {
        return /^[A-Za-z0-9_.-]{1,64}$/.test(String(name || ""));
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

    function waylandToplevelForAddress(addr: string): var {
        const tl = toplevelForAddress(addr);
        return tl ? tl.wayland : null;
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

    function clearOverviewGeometry(): void {
        eventRefreshTimer.stop();
        clientGeometry = [];
        monitorGeometryById = ({});
    }

    function _parseGeometry(raw: string): void {
        if (!ShellState.overviewOpen)
            return;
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
                    iconPath: iconForClass(cls)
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
        onTriggered: {
            if (ShellState.overviewOpen)
                hypr.refreshOverviewGeometry();
        }
    }

    function _focusMonitorForScreen(screen: var): void {
        if (!screen || !screen.name)
            return;
        const monName = String(screen.name);
        if (!_isSafeMonitorName(monName))
            return;
        if (!Hyprland.focusedMonitor || Hyprland.focusedMonitor.name !== monName)
            Hyprland.dispatch(`hl.dsp.focus({ monitor = "${monName}" })`);
    }

    function switchWorkspace(wsId: int): void {
        switchWorkspaceOnScreen(wsId, null);
    }

    function switchWorkspaceOnScreen(wsId: int, screen: var): void {
        const ws = workspaceById(wsId);
        if (ws && typeof ws.activate === "function") {
            ws.activate();
            return;
        }
        if (screen)
            _focusMonitorForScreen(screen);
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${Math.max(1, wsId)} })`);
    }

    function stepWorkspace(delta: int): void {
        stepWorkspaceOnScreen(delta, null);
    }

    function stepWorkspaceOnScreen(delta: int, screen: var): void {
        if (screen)
            _focusMonitorForScreen(screen);
        const rel = delta > 0 ? "m+1" : "m-1";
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
        if (_isSafeAddress(address))
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${address}" })`);
    }

    function closeWindow(address: string): void {
        if (!_isSafeAddress(address))
            return;
        Hyprland.dispatch(`hl.dsp.window.close({ window = "address:${address}" })`);
        eventRefreshTimer.restart();
    }

    function moveWindowToWorkspace(address: string, wsId: int): void {
        if (!_isSafeAddress(address) || wsId <= 0)
            return;
        Hyprland.dispatch(`hl.dsp.window.move({ window = "address:${address}", workspace = ${wsId}, follow = false })`);
        eventRefreshTimer.restart();
    }
}
