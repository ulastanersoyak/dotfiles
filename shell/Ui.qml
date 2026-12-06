pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// What is open right now. One panel or the launcher at a time.
Singleton {
    id: root

    // "", "wifi", "bluetooth", "gpu", "audio", "power", "notifications",
    // "calendar", "display"
    property string panel: ""
    // "", "apps", "clipboard", "keys"
    property string launcher: ""
    // Text the launcher starts with (used by `ipc call shell launcher`).
    property string launcherQuery: ""

    // Bars register here so a click on one does not count as "outside".
    property var bars: []
    function registerBar(bar) {
        var list = bars.slice();
        list.push(bar);
        bars = list;
    }

    // True inside the `bin/merc test` preview window.
    readonly property bool nested: Quickshell.env("MERC_NESTED") === "1"
    readonly property string repo: Quickshell.env("MERC_ROOT") || Quickshell.shellDir.replace(/\/shell\/?$/, "")

    // The monitor that has focus: panels, launcher and OSD open there.
    readonly property var screen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        for (var i = 0; i < screens.length; i++)
            if (focused && screens[i].name === focused.name) return screens[i];
        return screens.length > 0 ? screens[0] : null;
    }

    // Presentation mode: no dimming or locking (the bars hold an idle
    // inhibitor while this is true) and no notification popups.
    property bool presenting: false
    property bool dndBefore: false
    function setPresenting(on) {
        if (on === presenting) return;
        if (on) { dndBefore = Notifs.dnd; Notifs.dnd = true; }
        else Notifs.dnd = dndBefore;
        presenting = on;
    }

    // The window overview (Super+Shift+Tab).
    property bool overview: false
    function toggleOverview() {
        panel = "";
        launcher = "";
        overview = !overview;
    }

    function toggle(name) {
        overview = false;
        launcher = "";
        panel = panel === name ? "" : name;
    }

    function toggleLauncher(mode, query) {
        overview = false;
        panel = "";
        launcherQuery = query || "";
        launcher = launcher === mode ? "" : mode;
    }

    function close() {
        overview = false;
        panel = "";
        launcher = "";
    }
}
