pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../config"

Singleton {
    id: notifs

    readonly property int maxTrackedHistory: 50
    readonly property var list: server.trackedNotifications
    readonly property int count: server.trackedNotifications.values.length

    // Stable per-ID ListModel so adding/removing one toast never recreates sibling
    // delegates or resets their countdown timers.
    readonly property ListModel toastModel: ListModel {}
    readonly property int activeToastCount: toastModel.count

    // Map notifId -> Notification object (ListModel only stores primitives reliably)
    property var _notifById: ({})

    function notifForId(notifId: int): var {
        return _notifById[notifId] || null;
    }

    function _findToastIndex(notifId: int): int {
        for (let i = 0; i < toastModel.count; i++) {
            if (toastModel.get(i).notifId === notifId)
                return i;
        }
        return -1;
    }

    function hideToast(notifId: int): void {
        const idx = _findToastIndex(notifId);
        if (idx >= 0)
            toastModel.remove(idx);
        const map = _notifById;
        if (map[notifId] !== undefined) {
            delete map[notifId];
            _notifById = map;
        }
    }

    function clearToasts(): void {
        toastModel.clear();
        _notifById = ({});
    }

    function dismiss(n: var): void {
        if (!n)
            return;
        hideToast(n.id);
        if (typeof n.dismiss === "function")
            n.dismiss();
    }

    function clearAll(): void {
        clearToasts();
        const items = server.trackedNotifications.values.slice();
        for (let i = 0; i < items.length; i++) {
            if (items[i] && typeof items[i].dismiss === "function")
                items[i].dismiss();
        }
    }

    function _trimHistory(): void {
        const items = server.trackedNotifications.values;
        if (!items || items.length <= maxTrackedHistory)
            return;
        const excess = items.length - maxTrackedHistory;
        const toDrop = [];
        for (let i = 0; i < excess; i++) {
            if (items[i])
                toDrop.push(items[i]);
        }
        for (let j = 0; j < toDrop.length; j++) {
            hideToast(toDrop[j].id);
            if (typeof toDrop[j].dismiss === "function")
                toDrop[j].dismiss();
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
            // Respect transient hint (show toast, do not store in Control Center history)
            if (!n.transient) {
                n.tracked = true;
                notifs._trimHistory();
            }

            // Remove toast if app closes or replaces the notification
            n.closed.connect(function() {
                notifs.hideToast(n.id);
            });

            // Never re-spawn historical toasts from previous reload generation
            if (n.lastGeneration)
                return;

            const isCritical = (n.urgency === NotificationUrgency.Critical);
            if (!Config.notifications.enabled)
                return;
            if ((ShellState.dnd || ShellState.controlCenterOpen) && !isCritical)
                return;

            let timeoutMs = Config.notifications.defaultTimeoutMs;
            if (isCritical || n.expireTimeout === 0)
                timeoutMs = 0;
            else if (n.expireTimeout > 0)
                timeoutMs = Math.max(1500, Math.min(20000, Math.round(n.expireTimeout * 1000)));

            const map = notifs._notifById;
            map[n.id] = n;
            notifs._notifById = map;

            const existingIdx = notifs._findToastIndex(n.id);
            if (existingIdx >= 0)
                notifs.toastModel.remove(existingIdx);

            notifs.toastModel.insert(0, {
                notifId: n.id,
                timeoutMs: timeoutMs,
                timeStr: Qt.formatTime(new Date(), "HH:mm")
            });

            const limit = Math.max(1, Config.notifications.maxVisibleToasts);
            while (notifs.toastModel.count > limit) {
                const lastId = notifs.toastModel.get(notifs.toastModel.count - 1).notifId;
                notifs.hideToast(lastId);
            }
        }
    }
}
