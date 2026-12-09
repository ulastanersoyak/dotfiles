pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Fan speeds and temperatures every two seconds, and fan control through
// bin/merc-fan when its driver is installed (fans/install.sh).
//
// Speeds come from ACPI (the EC's TFN1 and TFN2). Control is either "auto"
// (the firmware decides) or a fixed percent. A fixed speed is a risk if the
// laptop gets hot under it, so the firmware takes over again by itself
// above 92°C (processor) or 87°C (graphics card).
Singleton {
    id: root

    property var fans: []           // [{ name: "fan 1", rpm: 2600 }]
    property int cpuTemp: -1        // °C, processor package
    property int gpuTemp: -1        // °C, the NVIDIA card while it is awake
    // The firmware lists more fans than the laptop has; the extra ones always
    // read 0. A fan is shown once it has been seen turning.
    property var seen: ({})
    readonly property int fastest: fans.reduce((m, f) => Math.max(m, f.rpm), 0)
    readonly property bool present: fans.length > 0

    property bool controllable: false   // merc-fan found the driver
    property string mode: "auto"        // "auto" or a percent, as text
    readonly property bool manual: mode !== "auto"
    readonly property string helper: Quickshell.shellDir + "/../bin/merc-fan"

    function setAuto() { run(["auto"]); }
    // a slider sends many values while it is dragged; only the last one,
    // a quarter of a second after it stops, goes to the fans
    property int pending: -1
    // never below 25: the driver turns anything under about 12 into "off"
    function setPercent(p) { pending = Math.max(25, Math.round(p)); mode = String(pending); settle.restart(); }
    Timer {
        id: settle
        interval: 250
        onTriggered: if (root.pending >= 0) { root.run(["set", String(root.pending)]); root.pending = -1; }
    }
    property var queued: null
    function run(args) {
        if (control.running) { queued = args; return; }
        control.command = [helper].concat(args);
        control.running = true;
    }

    Process {
        id: control
        onExited: {
            if (root.queued) { var next = root.queued; root.queued = null; root.run(next); }
            else query.running = true;
        }
    }

    Process {
        id: query
        command: [root.helper, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var s = JSON.parse(text);
                    root.controllable = s.available === true;
                    root.mode = s.available ? String(s.mode) : "auto";
                } catch (e) {
                    root.controllable = false;
                }
            }
        }
    }

    // the safety net for a fixed speed
    onCpuTempChanged: guard()
    onGpuTempChanged: guard()
    function guard() {
        if (!manual || control.running) return;
        if (cpuTemp >= 92 || gpuTemp >= 87) {
            setAuto();
            Quickshell.execDetached(["notify-send", "-u", "critical", "fans",
                "too hot for a fixed fan speed; the firmware has the fans again"]);
        }
    }

    function short(rpm) {
        return rpm >= 1000 ? (rpm / 1000).toFixed(1) + "k" : String(rpm);
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            sample.running = true;
            if (!query.running && !control.running) query.running = true;
            // asking a sleeping NVIDIA card would wake it
            if (Gpu.awake) nvidia.running = true; else root.gpuTemp = -1;
        }
    }

    // "fan <acpi path> <rpm>" per firmware fan, then "cpu <milli °C>".
    Process {
        id: sample
        command: ["sh", "-c",
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  [ \"$(cat $h/name 2>/dev/null)\" = acpi_fan ] || continue; " +
            "  echo fan $(cat $h/device/firmware_node/path 2>/dev/null) $(cat $h/fan1_input 2>/dev/null); " +
            "done; " +
            "for h in /sys/class/hwmon/hwmon*; do " +
            "  [ \"$(cat $h/name 2>/dev/null)\" = coretemp ] && echo cpu $(cat $h/temp1_input); " +
            "done"]
        stdout: StdioCollector {
            onStreamFinished: {
                var fans = [], cpu = -1, seen = root.seen;
                var lines = text.trim().split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var p = lines[i].trim().split(/\s+/);
                    if (p[0] === "cpu" && p.length > 1) cpu = Math.round(Number(p[1]) / 1000);
                    // only the fans the embedded controller drives (TFN*)
                    if (p[0] === "fan" && p.length > 2 && /TFN/.test(p[1])) {
                        var rpm = Number(p[2]) || 0;
                        if (rpm > 0) seen[p[1]] = true;
                        if (seen[p[1]]) fans.push({ name: "fan " + (fans.length + 1), rpm: rpm });
                    }
                }
                root.fans = fans;
                root.cpuTemp = cpu;
            }
        }
    }

    Process {
        id: nvidia
        command: ["nvidia-smi", "--query-gpu=temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                var t = parseInt(text.trim());
                root.gpuTemp = isNaN(t) ? -1 : t;
            }
        }
    }
}
