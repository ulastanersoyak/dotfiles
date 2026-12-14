pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Hybrid graphics: which cards this session opened, whether the NVIDIA card
// is awake, and which mode the next login will use.
//
// The compositor can only pick its GPUs when it starts, so switching writes
// the choice to a state file that hypr/lua/env.lua reads at login.
Singleton {
    id: root

    // "intel" or "hybrid" for a real session; "" inside the nested preview.
    readonly property string session: Quickshell.env("MERC_GPUS") || ""
    // "active" or "suspended"; "" when there is no such card.
    property string power: ""
    readonly property bool awake: power === "active"
    readonly property bool present: power !== ""
    // Short names of the cards for the bar, from lspci once: "intel" for the
    // built-in one, the model for NVIDIA ("rtx 5070").
    property var names: ({ intel: "intel", nvidia: "nvidia" })
    Process {
        running: true
        command: ["lspci", "-mm"]
        stdout: StdioCollector {
            onStreamFinished: {
                var n = { intel: "intel", nvidia: "nvidia" };
                var lines = text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var l = lines[i];
                    if (!/"(VGA compatible controller|3D controller)"/.test(l) || !/NVIDIA/.test(l)) continue;
                    var m = l.match(/(RTX|GTX|MX)\s*([A-Z]*\s*\d+\w*)/i);
                    if (m) n.nvidia = (m[1] + " " + m[2]).toLowerCase().replace(/\s+/g, " ");
                }
                root.names = n;
            }
        }
    }

    // Mode for the next login.
    property string next: "intel"

    readonly property string stateFile:
        (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/merc/gpu-mode"

    function setNext(mode) {
        next = mode;
        writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "sh", stateFile, mode];
        writer.running = true;
    }

    Process { id: writer }

    // One-time pass for the next login to open the NVIDIA card even on
    // battery, so the HDMI port works (hypr/lua/env.lua uses it up).
    property bool hdmiNext: false
    function requestHdmi() {
        hdmiNext = true;
        once.running = true;
    }
    Process {
        id: once
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && : > \"$(dirname \"$1\")/gpu-once\"", "sh", root.stateFile]
    }

    // The saved choice; before one exists, the mode of the existing setup
    // (its flag file is empty, so only its presence matters).
    function refresh() { reader.running = true; }

    Process {
        id: reader
        running: true
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || { test -e \"$HOME/.config/hypr/nvidia-mode\" && echo nvidia || echo intel; }", "sh", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = text.trim();
                if (v === "intel" || v === "nvidia") root.next = v;
            }
        }
    }

    // Reading runtime_status does not wake the card (nvidia-smi would).
    FileView {
        id: powerFile
        path: "/sys/bus/pci/devices/0000:01:00.0/power/runtime_status"
        onLoaded: root.power = text().trim()
        onLoadFailed: root.power = ""
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: powerFile.reload()
    }
}
