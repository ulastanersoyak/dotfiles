pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screens: what is connected and how each external one is arranged.
//
// A choice is written to ~/.local/state/merc/displays.lua and the Hyprland
// config is reloaded; hypr/lua/monitors.lua reads the file. Going through
// the config (instead of changing the live state) is what lets a mirror be
// undone and keeps the arrangement when the config reloads for other reasons.
Singleton {
    id: root

    readonly property string laptop: Ui.nested ? "WAYLAND-1" : "eDP-1"
    // [{ name, description, width, height, hz, disabled, mirror }]
    property var outputs: []
    // Saved choice per output name: right, left, mirror, only, off.
    property var layouts: ({})

    readonly property var externals: outputs.filter(function (o) { return o.name !== root.laptop; })
    readonly property int active: outputs.filter(function (o) { return !o.disabled; }).length

    readonly property string stateFile:
        (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/merc/displays.lua"

    function refresh() {
        monitorQuery.running = true;
        stateQuery.running = true;
    }

    // What an output is doing now, in the words of the panel.
    function layoutOf(name) {
        return layouts[name] || "auto";
    }

    function set(name, layout) {
        var next = Object.assign({}, layouts);
        if (layout === "auto") delete next[name];
        else next[name] = layout;
        layouts = next;

        var body = "return {\n";
        for (var key in next) body += "    [\"" + key + "\"] = \"" + next[key] + "\",\n";
        body += "}\n";
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s' \"$2\" > \"$1\" && hyprctl reload", "sh", stateFile, body];
        writer.running = true;
    }

    function reset() {
        layouts = ({});
        writer.command = ["sh", "-c", "rm -f \"$1\"; hyprctl reload", "sh", stateFile];
        writer.running = true;
    }

    Process { id: writer; onExited: settle.restart() }

    Process {
        id: monitorQuery
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                try {
                    var all = JSON.parse(text);
                    for (var i = 0; i < all.length; i++) {
                        var m = all[i];
                        out.push({
                            name: m.name,
                            description: String(m.description || "").replace(/\s*\(.*\)\s*$/, ""),
                            width: m.width, height: m.height,
                            hz: Math.round(m.refreshRate),
                            disabled: m.disabled === true,
                            mirror: m.mirrorOf !== undefined && m.mirrorOf !== "none"
                        });
                    }
                } catch (e) {}
                out.sort(function (a, b) {
                    if ((a.name === root.laptop) !== (b.name === root.laptop)) return a.name === root.laptop ? -1 : 1;
                    return a.name.localeCompare(b.name);
                });
                root.outputs = out;
            }
        }
    }

    Process {
        id: stateQuery
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null; true", "sh", stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = {};
                var re = /\["([^"]+)"\]\s*=\s*"([a-z]+)"/g;
                var m;
                while ((m = re.exec(text)) !== null) out[m[1]] = m[2];
                root.layouts = out;
            }
        }
    }

    // Plugging and unplugging, as the toolkit itself sees it.
    property int known: Quickshell.screens.length
    Connections {
        target: Quickshell
        function onScreensChanged() {
            var now = Quickshell.screens.length;
            if (root.ready && now > root.known) {
                // A screen was just plugged in: offer the choices right away.
                Ui.panel = "display";
                // A layout remembered for this screen only becomes a rule
                // once the screen is there (hypr/lua/monitors.lua).
                reloadSoon.restart();
            } else if (root.ready && now < root.known) {
                // Re-read the config so a laptop panel that was switched off
                // for "this screen only" comes back when that screen leaves.
                reloadSoon.restart();
            }
            root.known = now;
            settle.restart();
        }
    }

    // Screens that are already there at login are not "just plugged in".
    property bool ready: false
    Timer { interval: 5000; running: true; onTriggered: root.ready = true }

    // Re-read the Hyprland config shortly after a plug or unplug, once the
    // compositor has finished adding or removing the screen.
    Timer {
        id: reloadSoon
        interval: 500
        onTriggered: { reloader.running = true; settle.restart(); }
    }
    Process { id: reloader; command: ["hyprctl", "reload"] }

    // Give the compositor a moment to finish rearranging before asking.
    Timer { id: settle; interval: 900; onTriggered: root.refresh() }

    Component.onCompleted: refresh()
}
