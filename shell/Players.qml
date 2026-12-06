pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

// Which media player the bar and the media panel are talking to: the one
// picked by hand, otherwise whichever is playing, otherwise the first.
Singleton {
    id: root

    readonly property var all: Mpris.players ? Mpris.players.values : []

    property var pinned: null
    readonly property var current: {
        if (pinned && all.indexOf(pinned) >= 0) return pinned;
        for (var i = 0; i < all.length; i++)
            if (all[i].isPlaying) return all[i];
        return all.length > 0 ? all[0] : null;
    }

    readonly property string track: {
        if (!current) return "";
        var title = current.trackTitle || "";
        var artist = current.trackArtist || "";
        if (title && artist) return title + "  —  " + artist;
        return title || artist || current.identity || "";
    }

    function name(player) {
        if (!player) return "";
        // Firefox calls itself "Mozilla org.mozilla.firefox"; the last part
        // of the desktop entry is the plain program name.
        var entry = String(player.desktopEntry || "").split(".").pop();
        return String(entry || player.identity || "player").toLowerCase();
    }

    function pick(player) { pinned = player; }

    function cycle() {
        if (all.length < 2) return;
        pinned = all[(all.indexOf(current) + 1) % all.length];
    }

    // Heights (0..1) of the sound wave in the bar, from cava. It only runs
    // while something is playing, and is one process for all bars.
    property var wave: []
    readonly property bool playing: current !== null && current.isPlaying
    // Nothing to draw for while a fullscreen window (a game, a film) has focus.
    readonly property bool hidden: ToplevelManager.activeToplevel !== null && ToplevelManager.activeToplevel.fullscreen
    readonly property bool listening: playing && !hidden

    Process {
        id: cava
        command: ["cava", "-p", Quickshell.shellDir + "/cava.conf"]
        stdout: SplitParser {
            onRead: line => {
                var parts = line.split(";");
                var out = [];
                for (var i = 0; i < parts.length; i++)
                    if (parts[i] !== "") out.push(Math.min(1, parseInt(parts[i]) / 100));
                root.wave = out;
            }
        }
        onExited: code => { root.wave = []; console.log("cava exited", code); }
    }
    // Set by hand rather than bound: a process that ends on its own would
    // otherwise never be started again.
    onListeningChanged: cava.running = listening
    Component.onCompleted: cava.running = listening

    // "3:07" or "1:02:45".
    function clock(seconds) {
        var s = Math.max(0, Math.floor(seconds || 0));
        var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
        var tail = (r < 10 ? "0" : "") + r;
        return h > 0 ? h + ":" + (m < 10 ? "0" : "") + m + ":" + tail : m + ":" + tail;
    }
}
