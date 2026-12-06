pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Machine load for the bar: processor, graphics, network traffic, disk.
// Everything is read from /proc and /sys every two seconds; the disk once
// a minute.
Singleton {
    id: root

    property int cpu: -1            // percent busy, all cores together
    property int gpu: -1            // percent busy of the card doing the work
    property string gpuName: ""     // "nvidia" or "intel": whose number `gpu` is
    property real down: 0           // MB per second received
    property real up: 0             // MB per second sent
    property int diskTotal: 0       // GB, the system drive
    property int diskUsed: 0
    property int diskFree: 0

    property var last: null         // previous sample, to take differences

    function rate(v) {
        return v >= 100 ? String(Math.round(v)) : v >= 10 ? v.toFixed(1) : v.toFixed(2);
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            sample.running = true;
            // Asking a sleeping NVIDIA card would wake it; only ask one
            // that is already awake.
            if (Gpu.awake) nvidia.running = true;
        }
    }

    Process {
        id: sample
        command: ["sh", "-c", "head -n1 /proc/stat; cat /sys/class/drm/card*/gt/gt0/rc6_residency_ms 2>/dev/null | head -n1; echo; echo --; cat /proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = text.split("\n--\n");
                if (parts.length < 2) return;
                var head = parts[0].split("\n");

                var f = head[0].trim().split(/\s+/).slice(1).map(Number);
                var idle = f[3] + (f[4] || 0), total = 0;
                for (var i = 0; i < f.length; i++) total += f[i];

                var rc6 = head.length > 1 && head[1].trim() !== "" ? Number(head[1]) : -1;

                // Real network cards only: wired, Wi-Fi, mobile.
                var rx = 0, tx = 0;
                var lines = parts[1].split("\n");
                for (var j = 0; j < lines.length; j++) {
                    var m = lines[j].match(/^\s*((?:en|eth|wl|ww)[^:]*):\s*(.*)$/);
                    if (!m) continue;
                    var n = m[2].trim().split(/\s+/);
                    rx += Number(n[0]);
                    tx += Number(n[8]);
                }

                var now = { t: Date.now(), idle: idle, total: total, rc6: rc6, rx: rx, tx: tx };
                var p = root.last;
                root.last = now;
                if (!p) return;
                var ms = now.t - p.t;
                if (ms <= 0) return;

                if (now.total > p.total)
                    root.cpu = Math.round(100 * (1 - (now.idle - p.idle) / (now.total - p.total)));
                root.down = Math.max(0, now.rx - p.rx) / 1048576 / (ms / 1000);
                root.up = Math.max(0, now.tx - p.tx) / 1048576 / (ms / 1000);

                // The Intel chip reports how long it slept; the rest is work.
                if (!Gpu.awake) {
                    if (now.rc6 >= 0 && p.rc6 >= 0) {
                        root.gpu = Math.max(0, Math.min(100, Math.round(100 * (1 - (now.rc6 - p.rc6) / ms))));
                        root.gpuName = "intel";
                    } else {
                        root.gpu = -1;
                    }
                }
            }
        }
    }

    Process {
        id: nvidia
        command: ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim());
                if (!isNaN(v)) { root.gpu = v; root.gpuName = "nvidia"; }
            }
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: disk.running = true
    }

    Process {
        id: disk
        command: ["df", "-BG", "--output=size,used,avail", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                var rows = text.trim().split("\n");
                if (rows.length < 2) return;
                var n = rows[1].trim().split(/\s+/).map(function (s) { return parseInt(s); });
                root.diskTotal = n[0]; root.diskUsed = n[1]; root.diskFree = n[2];
            }
        }
    }
}
