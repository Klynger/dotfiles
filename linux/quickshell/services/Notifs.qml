pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

// The notification server: the shell owns org.freedesktop.Notifications
// so popups, the bar bell and the center all read one
// state. Everything is tracked into history; popups are the recent subset
// still on screen, and do-not-disturb only silences popups, never history.
Singleton {
    id: root

    // How long a popup stays, in ms, when the app does not ask for a
    // specific expiry itself. Critical notifications never auto-expire.
    property int popupTimeout: 10000

    property bool dnd: false
    property bool centerOpen: false

    readonly property var all: server.trackedNotifications.values

    property var popups: []

    NotificationServer {
        id: server

        actionsSupported: true
        bodySupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notif => {
            notif.tracked = true;
            if (!root.dnd)
                root.popups = root.popups.concat([notif]);
        }
    }

    function removePopup(notif) {
        root.popups = root.popups.filter(p => p !== notif);
    }

    // Clicking a notification: run the app's default action when it has
    // one, then bring the app's window forward. Apps cannot raise their own
    // window on Wayland from a notification click, so the shell does it.
    function open(notif): void {
        const def = notif.actions.find(a => a.identifier === "default");
        const win = windowOf(notif);
        if (def)
            def.invoke();
        else
            notif.dismiss();
        if (win)
            win.activate();
        removePopup(notif);
    }

    // The window a notification belongs to, or null. Chrome sends every
    // site's notifications under its own name with the site's host leading
    // the body, and names a web app window chrome-<host>__<path>-<profile>.
    function windowOf(notif) {
        const windows = ToplevelManager.toplevels.values;
        const host = /^(?:<a [^>]*>)?([a-z0-9-]+(?:\.[a-z0-9-]+)+)/i.exec(notif.body);
        if (host) {
            const webApp = windows.find(w => w.appId.startsWith("chrome-" + host[1] + "__"));
            if (webApp)
                return webApp;
        }
        const names = [notif.desktopEntry, notif.appName].filter(n => n !== "").map(n => n.toLowerCase());
        const matches = id => names.some(n => n === id || n.split(".").pop() === id || id.split(".").pop() === n);
        return windows.find(w => matches(w.appId.toLowerCase())) ?? null;
    }

    function dismissAll(): void {
        const tracked = [...server.trackedNotifications.values];
        tracked.forEach(n => n.dismiss());
        root.popups = [];
    }

    function toggleCenter(): void {
        root.centerOpen = !root.centerOpen;
    }

    function toggleDnd(): void {
        root.dnd = !root.dnd;
        if (root.dnd)
            root.popups = [];
    }
}
