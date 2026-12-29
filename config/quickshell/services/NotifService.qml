pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../config"

Singleton {
    id: notifs

    readonly property var list: server.trackedNotifications
    readonly property int count: server.trackedNotifications.values.length

    // Floating toast queue: Array of { id, notif, timeoutMs, timeStr }
    // Hiding a toast removes it here while keeping it in Control Center (`list`).
    property var activeToasts: []

    function hideToast(notifId: int): void {
        const next = [];
        for (let i = 0; i < activeToasts.length; i++) {
            if (activeToasts[i].id !== notifId)
                next.push(activeToasts[i]);
        }
        activeToasts = next;
    }

    function clearToasts(): void {
        activeToasts = [];
    }

    function dismiss(n: var): void {
        if (!n)
            return;
        hideToast(n.id);
        if (typeof n.dismiss === "function")
            n.dismiss();
    }

    function clearAll(): void {
        activeToasts = [];
        const items = server.trackedNotifications.values.slice();
        for (let i = 0; i < items.length; i++) {
            if (items[i] && typeof items[i].dismiss === "function")
                items[i].dismiss();
        }
    }

    function sendTest(critical: bool): void {
        if (critical) {
            testProc.command = [
                "notify-send", "-u", "critical", "-a", "Quiet Glass",
                "Critical Alert Test",
                "Urgent notifications stay visible until dismissed and glow red."
            ];
        } else {
            testProc.command = [
                "notify-send", "-a", "Quiet Glass",
                "Frosted Notifications Active",
                "Hover to pause auto-dismiss · Right-click to dismiss · Persisted in Control Center."
            ];
        }
        testProc.running = true;
    }

    Process {
        id: testProc
    }

    NotificationServer {
        id: server
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        keepOnReload: true

        onNotification: function(n) {
            n.tracked = true;

            // Remove toast if app closes or replaces the notification
            n.closed.connect(function() {
                notifs.hideToast(n.id);
            });

            const isCritical = (n.urgency === NotificationUrgency.Critical);
            if (!Config.notifications.enabled)
                return;
            if ((ShellState.dnd || ShellState.controlCenterOpen) && !isCritical)
                return;

            let timeoutMs = Config.notifications.defaultTimeoutMs;
            if (isCritical)
                timeoutMs = 0;
            else if (n.expireTimeout > 0)
                timeoutMs = Math.max(1500, Math.min(20000, Math.round(n.expireTimeout * 1000)));

            const entry = {
                id: n.id,
                notif: n,
                timeoutMs: timeoutMs,
                timeStr: Qt.formatTime(new Date(), "HH:mm")
            };

            const next = [entry];
            const limit = Math.max(1, Config.notifications.maxVisibleToasts);
            for (let i = 0; i < notifs.activeToasts.length && next.length < limit; i++) {
                if (notifs.activeToasts[i].id !== n.id)
                    next.push(notifs.activeToasts[i]);
            }
            notifs.activeToasts = next;
        }
    }
}
