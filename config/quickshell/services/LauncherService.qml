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
        { id: "restartqs", name: "Restart Quickshell", subtitle: "Cleanly restart the desktop shell via systemd", icon: "󰜉", keywords: "restart quickshell shell reload" },
        { id: "lock", name: "Lock Screen", subtitle: "Lock current Wayland session", icon: "󰌾", keywords: "lock session screen" },
        { id: "powermenu", name: "Power Menu", subtitle: "Sleep, hibernate, reboot, UEFI, power off", icon: "󰐥", keywords: "power shutdown reboot sleep hibernate logout bios" },
        { id: "suspend", name: "Suspend System", subtitle: "Put desktop to sleep", icon: "󰤄", keywords: "sleep suspend power" }
    ]

    // Safe recursive-descent math evaluator (zero dynamic code evaluation / new Function)
    function _evalSafeMath(input: string): real {
        let pos = 0;
        const len = input.length;

        function skipWs(): void {
            while (pos < len && /\s/.test(input.charAt(pos)))
                pos++;
        }

        function parseExpr(): real {
            let val = parseTerm();
            while (true) {
                skipWs();
                const ch = pos < len ? input.charAt(pos) : "";
                if (ch === "+") {
                    pos++;
                    val += parseTerm();
                } else if (ch === "-") {
                    pos++;
                    val -= parseTerm();
                } else {
                    break;
                }
            }
            return val;
        }

        function parseTerm(): real {
            let val = parseUnary();
            while (true) {
                skipWs();
                const ch = pos < len ? input.charAt(pos) : "";
                if (ch === "*") {
                    pos++;
                    val *= parseUnary();
                } else if (ch === "/") {
                    pos++;
                    val /= parseUnary();
                } else if (ch === "%") {
                    pos++;
                    val %= parseUnary();
                } else {
                    break;
                }
            }
            return val;
        }

        function parseUnary(): real {
            skipWs();
            const ch = pos < len ? input.charAt(pos) : "";
            if (ch === "+") {
                pos++;
                return parseUnary();
            }
            if (ch === "-") {
                pos++;
                // Standard math precedence: -2^2 === -(2^2) === -4
                return -parsePower();
            }
            return parsePower();
        }

        function parsePower(): real {
            let base = parsePrimary();
            skipWs();
            if (pos < len && input.charAt(pos) === "^") {
                pos++;
                const exp = parseUnary();
                return Math.pow(base, exp);
            }
            if (pos + 1 < len && input.substring(pos, pos + 2) === "**") {
                pos += 2;
                const exp = parseUnary();
                return Math.pow(base, exp);
            }
            return base;
        }

        function parsePrimary(): real {
            skipWs();
            if (pos >= len)
                throw new Error("unexpected end");

            const ch = input.charAt(pos);
            if (ch === "(") {
                pos++;
                const v = parseExpr();
                skipWs();
                if (pos >= len || input.charAt(pos) !== ")")
                    throw new Error("missing )");
                pos++;
                return v;
            }

            // Number with optional scientific notation (e.g. 1e5, 2.5e-3, .5)
            const numMatch = input.substring(pos).match(/^(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?/);
            if (numMatch) {
                pos += numMatch[0].length;
                return Number(numMatch[0]);
            }

            // Constants & math functions
            const idMatch = input.substring(pos).match(/^[a-zA-Z_][a-zA-Z0-9_]*/);
            if (idMatch) {
                const ident = idMatch[0].toLowerCase();
                pos += idMatch[0].length;
                if (ident === "pi")
                    return Math.PI;
                if (ident === "e")
                    return Math.E;

                skipWs();
                if (pos >= len || input.charAt(pos) !== "(")
                    throw new Error("unknown identifier");
                pos++;
                const args = [];
                skipWs();
                if (pos < len && input.charAt(pos) !== ")") {
                    args.push(parseExpr());
                    while (true) {
                        skipWs();
                        if (pos < len && input.charAt(pos) === ",") {
                            pos++;
                            args.push(parseExpr());
                        } else {
                            break;
                        }
                    }
                }
                skipWs();
                if (pos >= len || input.charAt(pos) !== ")")
                    throw new Error("missing )");
                pos++;

                if (args.length === 1) {
                    if (ident === "sqrt") return Math.sqrt(args[0]);
                    if (ident === "sin") return Math.sin(args[0]);
                    if (ident === "cos") return Math.cos(args[0]);
                    if (ident === "tan") return Math.tan(args[0]);
                    if (ident === "abs") return Math.abs(args[0]);
                    if (ident === "round") return Math.round(args[0]);
                    if (ident === "floor") return Math.floor(args[0]);
                    if (ident === "ceil") return Math.ceil(args[0]);
                    if (ident === "log") return Math.log(args[0]);
                    if (ident === "log10") return Math.log10(args[0]);
                    if (ident === "exp") return Math.exp(args[0]);
                } else if (args.length >= 2) {
                    if (ident === "pow" && args.length === 2) return Math.pow(args[0], args[1]);
                    if (ident === "min") return Math.min.apply(Math, args);
                    if (ident === "max") return Math.max.apply(Math, args);
                }
                throw new Error("unknown function");
            }

            throw new Error("unexpected token");
        }

        const result = parseExpr();
        skipWs();
        if (pos !== len)
            throw new Error("trailing input");
        return result;
    }

    function evaluateMath(rawQuery: string): var {
        let q = String(rawQuery || "").trim();
        const explicit = q.startsWith("=");
        if (explicit)
            q = q.substring(1).trim();
        if (q.length === 0)
            return null;

        // Require at least one digit and either explicit '=' or an operator/function/sci-notation
        if (!/[0-9]/.test(q))
            return null;
        if (!explicit && !(/[+\-*/%^()]/.test(q) || /\d[eE][+-]?\d/.test(q) || /\b(sqrt|sin|cos|tan|abs|round|floor|ceil|log|log10|exp|pow|min|max|pi|e)\b/i.test(q)))
            return null;

        try {
            const val = _evalSafeMath(q);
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

        // Never auto-insert `bash -c <query>` without explicit `>` prefix
        return results;
    }

    function execute(item: var): void {
        if (!item)
            return;
        if (item.kind === "app" && item.entry) {
            const e = item.entry;
            if (e.runInTerminal && e.command && e.command.length > 0) {
                const args = ["kitty"];
                if (e.workingDirectory && e.workingDirectory.length > 0) {
                    args.push("--directory");
                    args.push(e.workingDirectory);
                }
                args.push("-e");
                for (let i = 0; i < e.command.length; i++)
                    args.push(String(e.command[i]));
                Quickshell.execDetached(args);
            } else {
                e.execute();
            }
        } else if (item.kind === "calc" && item.copyValue) {
            Quickshell.execDetached([
                "bash", "-c",
                "printf '%s' \"$1\" | wl-copy",
                "--", String(item.copyValue)
            ]);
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
                Quickshell.execDetached(["systemctl", "--user", "restart", "quickshell.service"]);
            else if (id === "lock")
                Quickshell.execDetached(["loginctl", "lock-session"]);
            else if (id === "powermenu")
                ShellState.openPowerMenu(null);
            else if (id === "suspend")
                Quickshell.execDetached(["systemctl", "suspend"]);
        }
    }
}
