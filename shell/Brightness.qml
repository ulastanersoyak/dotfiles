pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Laptop panel brightness through brightnessctl.
Singleton {
    id: root

    property real value: 1      // 0..1
    property bool available: false
    signal refreshed()

    function refresh() { query.running = true; }

    function set(v) {
        // Never fully black: 2% is still readable in a dark room.
        value = Math.max(0.02, Math.min(1, v));
        setter.command = ["brightnessctl", "-q", "set", Math.round(value * 100) + "%"];
        setter.running = true;
    }

    Process { id: setter }

    Process {
        id: query
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "intel_backlight,backlight,48000,100%,48000"
                var fields = text.trim().split(",");
                if (fields.length < 5) { root.available = false; return; }
                root.available = true;
                root.value = (parseInt(fields[2]) || 0) / (parseInt(fields[4]) || 1);
                root.refreshed();
            }
        }
    }

    Component.onCompleted: refresh()
}
