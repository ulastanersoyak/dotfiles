pragma Singleton

import QtQml
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The notification daemon. `popups` are on screen right now, `history` is
// everything not yet dismissed.
Singleton {
    id: root

    property bool dnd: false
    readonly property ListModel popups: ListModel {}
    readonly property ListModel history: ListModel {}
    readonly property int count: history.count

    // Live Notification objects by our row key, for actions and dismissal.
    property var live: ({})
    property int serial: 0

    function add(app, summary, body, critical, timeout, notification) {
        serial += 1;
        var key = serial;
        var actions = [];
        if (notification) {
            var objects = Object.assign({}, live);
            objects[key] = notification;
            live = objects;
            for (var i = 0; i < notification.actions.length; i++)
                actions.push({ label: notification.actions[i].text, slot: i });
            notification.closed.connect(function () { root.remove(key, false); });
        }
        var row = {
            key: key,
            app: app || "",
            summary: summary || "",
            body: body || "",
            critical: critical,
            time: Qt.formatTime(new Date(), "HH:mm"),
            actions: actions,
            // Critical notifications stay until dismissed.
            life: critical ? 0 : (timeout > 0 ? timeout : 5000)
        };
        history.insert(0, row);
        if (!dnd || critical) popups.insert(0, row);
        while (popups.count > 4) popups.remove(popups.count - 1);
        while (history.count > 50) remove(history.get(history.count - 1).key, true);
    }

    function indexIn(model, key) {
        for (var i = 0; i < model.count; i++)
            if (model.get(i).key === key) return i;
        return -1;
    }

    // Take a popup off screen but keep it in the history.
    function hide(key) {
        var i = indexIn(popups, key);
        if (i >= 0) popups.remove(i);
    }

    // Remove everywhere; `tell` also informs the app that sent it.
    function remove(key, tell) {
        hide(key);
        var i = indexIn(history, key);
        if (i >= 0) history.remove(i);
        var notification = live[key];
        if (notification) {
            var objects = Object.assign({}, live);
            delete objects[key];
            live = objects;
            if (tell) notification.dismiss();
        }
    }

    function invoke(key, index) {
        var notification = live[key];
        if (notification && notification.actions[index]) notification.actions[index].invoke();
        remove(key, true);
    }

    function clear() {
        while (history.count > 0) remove(history.get(0).key, true);
    }

    // Only one program can be the notification daemon. Inside the preview
    // window the real session already has one, and it must keep the job.
    Instantiator {
        active: !Ui.nested

        NotificationServer {
            keepOnReload: false
            bodySupported: true
            actionsSupported: true
            onNotification: n => {
                n.tracked = true;
                root.add(n.appName, n.summary, n.body,
                         n.urgency === NotificationUrgency.Critical,
                         n.expireTimeout > 0 ? n.expireTimeout * 1000 : 0, n);
            }
        }
    }
}
