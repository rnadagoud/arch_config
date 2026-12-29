pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

Singleton {
    id: launcher

    readonly property var builtInActions: [
        { id: "settings", name: "Shell Settings", subtitle: "Customize glass, animations, bar & overview", icon: "󰒓", keywords: "settings theme config customize" },
        { id: "controlcenter", name: "Control Center", subtitle: "Open right sidebar toggles & notifications", icon: "󰒔", keywords: "control center wifi bluetooth audio notifications" },
        { id: "dashboard", name: "Overview Dashboard", subtitle: "Open clock dashboard, weather & performance", icon: "󰕮", keywords: "dashboard calendar weather performance media" },
        { id: "wallpaper", name: "Wallpaper & Theme Studio", subtitle: "Pick wallpaper and sync matugen colors everywhere", icon: "󰸉", keywords: "wallpaper matugen theme colors background" },
        { id: "clipboard", name: "Clipboard History", subtitle: "Browse, copy or delete cliphist items", icon: "󰅌", keywords: "clipboard history paste cliphist" },
        { id: "randomwall", name: "Random Wallpaper", subtitle: "Switch to a random wallpaper and resync colors", icon: "󰒟", keywords: "random wallpaper background" },
        { id: "darkmode", name: "Toggle Dark / Light Glass", subtitle: "Switch between Dark Glass and Light Frost", icon: "󰔎", keywords: "dark light theme mode" },
        { id: "reloadwm", name: "Reload Hyprland", subtitle: "Apply Lua config changes immediately", icon: "󰑐", keywords: "reload hyprland wm" },
        { id: "restartqs", name: "Restart Quickshell", subtitle: "Cleanly restart the desktop shell", icon: "󰜉", keywords: "restart quickshell shell reload" },
        { id: "lock", name: "Lock Screen", subtitle: "Lock current Wayland session", icon: "󰌾", keywords: "lock session screen" },
        { id: "powermenu", name: "Power Menu", subtitle: "Sleep, hibernate, reboot, UEFI, power off", icon: "󰐥", keywords: "power shutdown reboot sleep hibernate logout bios" },
        { id: "suspend", name: "Suspend System", subtitle: "Put desktop to sleep", icon: "󰤄", keywords: "sleep suspend power" }
    ]

    function evaluateMath(rawQuery: string): var {
        let q = String(rawQuery || "").trim();
        const explicit = q.startsWith("=");
        if (explicit)
            q = q.substring(1).trim();
        if (q.length === 0)
            return null;

        // Require at least one digit and either explicit '=' or an operator/function
        if (!/[0-9]/.test(q))
            return null;
        if (!explicit && !(/[+\-*/%^()]/.test(q) || /\b(sqrt|sin|cos|tan|abs|round|floor|ceil|log|pow|pi|e)\b/i.test(q)))
            return null;

        // Whitelist characters & math identifiers strictly
        const stripped = q.replace(/\b(sqrt|sin|cos|tan|abs|round|floor|ceil|log|log10|exp|pow|min|max|pi|e)\b/gi, "");
        if (/[^0-9+\-*/%^().,\s]/.test(stripped))
            return null;

        try {
            let expr = q
                .replace(/\^/g, "**")
                .replace(/\bpi\b/gi, "Math.PI")
                .replace(/\be\b/gi, "Math.E")
                .replace(/\b(sqrt|sin|cos|tan|abs|round|floor|ceil|log|log10|exp|pow|min|max)\b/gi, function(m) {
                    return "Math." + m.toLowerCase();
                });

            const fn = new Function("return (" + expr + ");");
            const val = fn();
            if (typeof val !== "number" || !isFinite(val) || isNaN(val))
                return null;

            const formatted = Number.isInteger(val) ? String(val) : String(Number(val.toFixed(6)));
            return {
                kind: "calc",
                title: formatted,
                subtitle: `${q} = ${formatted}  ·  Enter to copy`,
                iconGlyph: "󰪚",
                iconPath: "",
                copyValue: formatted
            };
        } catch (e) {
            return null;
        }
    }

    function fuzzyScore(haystack: string, needle: string): int {
        const h = haystack.toLowerCase();
        const n = needle.toLowerCase();
        if (!h || !n)
            return 0;
        if (h === n)
            return 1000;
        if (h.startsWith(n))
            return 850 - Math.min(100, h.length - n.length);
        const wordIdx = h.indexOf(" " + n);
        if (wordIdx >= 0)
            return 720 - wordIdx;
        const subIdx = h.indexOf(n);
        if (subIdx >= 0)
            return 600 - subIdx;

        // Subsequence fuzzy match
        let hi = 0;
        let streak = 0;
        let score = 0;
        for (let ni = 0; ni < n.length; ni++) {
            const ch = n.charAt(ni);
            const found = h.indexOf(ch, hi);
            if (found < 0)
                return 0;
            streak = (found === hi) ? streak + 1 : 0;
            score += 20 + streak * 15;
            hi = found + 1;
        }
        return Math.max(10, score - Math.min(120, h.length));
    }

    function search(rawQuery: string): var {
        const q = String(rawQuery || "").trim();
        if (q.length === 0)
            return [];

        const results = [];

        // Explicit shell command mode (`> command`)
        if (q.startsWith(">")) {
            const cmd = q.substring(1).trim();
            if (cmd.length > 0) {
                results.push({
                    kind: "run",
                    title: `Run: ${cmd}`,
                    subtitle: "Execute command in background shell",
                    iconGlyph: "󰆍",
                    iconPath: "",
                    command: cmd
                });
            }
            for (let a = 0; a < builtInActions.length; a++) {
                const act = builtInActions[a];
                const sc = cmd.length === 0 ? 100 : Math.max(fuzzyScore(act.name, cmd), fuzzyScore(act.keywords, cmd));
                if (sc > 0) {
                    results.push({
                        kind: "action",
                        actionId: act.id,
                        title: act.name,
                        subtitle: act.subtitle,
                        iconGlyph: act.icon,
                        iconPath: ""
                    });
                }
            }
            return results.slice(0, 10);
        }

        // 1. Live Calculator result at top
        const calcRes = evaluateMath(q);
        if (calcRes)
            results.push(calcRes);

        // 2. Fuzzy DesktopEntries Applications
        const apps = DesktopEntries.applications.values;
        const scoredApps = [];
        for (let i = 0; i < apps.length; i++) {
            const entry = apps[i];
            if (!entry || !entry.name)
                continue;
            const sName = fuzzyScore(entry.name, q);
            const sGen = entry.genericName ? Math.round(fuzzyScore(entry.genericName, q) * 0.72) : 0;
            const sCom = entry.comment ? Math.round(fuzzyScore(entry.comment, q) * 0.55) : 0;
            const sId = entry.id ? Math.round(fuzzyScore(entry.id, q) * 0.65) : 0;
            const best = Math.max(sName, sGen, sCom, sId);
            if (best > 0) {
                scoredApps.push({
                    score: best,
                    entry: entry
                });
            }
        }
        scoredApps.sort(function(a, b) {
            if (b.score !== a.score)
                return b.score - a.score;
            return a.entry.name.localeCompare(b.entry.name);
        });

        const maxApps = calcRes ? 7 : 8;
        for (let j = 0; j < Math.min(maxApps, scoredApps.length); j++) {
            const e = scoredApps[j].entry;
            const iconPath = e.icon ? (Quickshell.iconPath(e.icon, true) || "") : "";
            results.push({
                kind: "app",
                title: e.name,
                subtitle: e.genericName || e.comment || "Application",
                iconGlyph: "󰣆",
                iconPath: iconPath,
                entry: e
            });
        }

        // 3. Matching Built-in Shell Actions
        for (let k = 0; k < builtInActions.length && results.length < 10; k++) {
            const act = builtInActions[k];
            const sc = Math.max(fuzzyScore(act.name, q), fuzzyScore(act.keywords, q));
            if (sc >= 350) {
                results.push({
                    kind: "action",
                    actionId: act.id,
                    title: act.name,
                    subtitle: act.subtitle,
                    iconGlyph: act.icon,
                    iconPath: ""
                });
            }
        }

        // 4. Fallback Run Command option
        if (!q.startsWith("=")) {
            results.push({
                kind: "run",
                title: `Run "${q}"`,
                subtitle: "Execute directly via bash",
                iconGlyph: "󰆍",
                iconPath: "",
                command: q
            });
        }

        return results;
    }

    function execute(item: var): void {
        if (!item)
            return;
        if (item.kind === "app" && item.entry) {
            item.entry.execute();
        } else if (item.kind === "calc" && item.copyValue) {
            Quickshell.execDetached(["bash", "-c", `printf '%s' "${item.copyValue}" | wl-copy`]);
        } else if (item.kind === "run" && item.command) {
            Quickshell.execDetached(["bash", "-c", item.command]);
        } else if (item.kind === "action") {
            const id = item.actionId;
            if (id === "settings")
                ShellState.openSettings(0);
            else if (id === "controlcenter")
                ShellState.openControlCenter(null, "");
            else if (id === "dashboard")
                ShellState.openDashboard(0, null);
            else if (id === "wallpaper")
                ShellState.openWallpaperPicker(null);
            else if (id === "clipboard")
                ShellState.toggleClipboard(null);
            else if (id === "randomwall")
                WallpaperService.applyRandom();
            else if (id === "darkmode") {
                Config.appearance.darkMode = !Config.appearance.darkMode;
                Config.save();
            } else if (id === "reloadwm")
                Quickshell.execDetached(["hyprctl", "reload"]);
            else if (id === "restartqs")
                Quickshell.execDetached(["bash", "-c", "pkill -x quickshell; sleep 0.15; quickshell &"]);
            else if (id === "lock")
                Quickshell.execDetached(["loginctl", "lock-session"]);
            else if (id === "powermenu")
                ShellState.openPowerMenu(null);
            else if (id === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
        }
    }
}
