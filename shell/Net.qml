pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi and wired state through NetworkManager's nmcli.
// Nothing is polled: `nmcli monitor` prints a line whenever something
// changes, and that triggers a refresh.
Singleton {
    id: root

    property bool wifiEnabled: true
    property string kind: ""        // "wifi", "wired" or "" when offline
    property string ssid: ""        // name of the connected Wi-Fi network
    property var networks: []       // [{ ssid, signal, secure, active }]
    property var known: ({})        // saved connection names
    property bool scanning: false
    property bool busy: false       // a connect/disconnect is running
    property string message: ""     // last result, shown in the panel

    function refresh() {
        stateQuery.running = true;
        listQuery.running = true;
        knownQuery.running = true;
    }

    function scan() {
        if (scanning || !wifiEnabled) return;
        scanning = true;
        scanQuery.running = true;
    }

    function setWifi(on) {
        run(["nmcli", "radio", "wifi", on ? "on" : "off"], "");
    }

    function connect(ssid, password) {
        var cmd = ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid];
        if (password) cmd = cmd.concat(["password", password]);
        run(cmd, "connecting to " + ssid + "…");
    }

    function disconnect() {
        run(["sh", "-c", "nmcli device disconnect \"$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2==\"wifi\"{print $1; exit}')\""], "disconnecting…");
    }

    function forget(ssid) {
        run(["nmcli", "connection", "delete", "id", ssid], "");
    }

    function run(command, note) {
        if (busy) return;
        busy = true;
        message = note;
        action.command = command;
        action.running = true;
    }

    function parseList(text) {
        // Lines look like "*:72:WPA2:Network name"; the name is last because
        // it is the only field that may itself contain colons.
        var best = {};
        var lines = text.split("\n");
        for (var i = 0; i < lines.length; i++) {
            var parts = lines[i].split(":");
            if (parts.length < 4) continue;
            var name = parts.slice(3).join(":");
            if (!name) continue;
            var item = {
                ssid: name,
                signal: parseInt(parts[1]) || 0,
                secure: parts[2] !== "" && parts[2] !== "--",
                active: parts[0].trim() === "*"
            };
            if (!best[name] || item.active || (!best[name].active && item.signal > best[name].signal))
                best[name] = item;
        }
        var out = [];
        for (var key in best) out.push(best[key]);
        out.sort(function (a, b) {
            if (a.active !== b.active) return a.active ? -1 : 1;
            return b.signal - a.signal;
        });
        return out;
    }

    Process {
        id: stateQuery
        command: ["sh", "-c", "nmcli -t radio wifi; nmcli -t -e no -f TYPE,STATE,CONNECTION device | awk -F: '$2==\"connected\" && ($1==\"wifi\" || $1==\"ethernet\") { print; exit }'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n");
                root.wifiEnabled = lines[0] === "enabled";
                var dev = lines.length > 1 ? lines[1] : "";
                if (dev.indexOf("wifi:") === 0) {
                    root.kind = "wifi";
                    root.ssid = dev.split(":").slice(2).join(":");
                } else if (dev.indexOf("ethernet:") === 0) {
                    root.kind = "wired";
                    root.ssid = "";
                } else {
                    root.kind = "";
                    root.ssid = "";
                }
            }
        }
    }

    Process {
        id: listQuery
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector { onStreamFinished: root.networks = root.parseList(text) }
    }

    Process {
        id: scanQuery
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "yes"]
        stdout: StdioCollector { onStreamFinished: root.networks = root.parseList(text) }
        onExited: root.scanning = false
    }

    Process {
        id: knownQuery
        command: ["nmcli", "-t", "-e", "no", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = {};
                var lines = text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var cut = lines[i].lastIndexOf(":");
                    if (cut > 0 && lines[i].slice(cut + 1) === "802-11-wireless")
                        out[lines[i].slice(0, cut)] = true;
                }
                root.known = out;
            }
        }
    }

    Process {
        id: action
        stderr: StdioCollector { id: actionErr }
        onExited: (code, status) => {
            root.busy = false;
            if (code === 0) {
                root.message = "";
            } else {
                // nmcli prefixes its errors with "Error: "
                var err = actionErr.text.trim().split("\n").pop().replace(/^Error:\s*/, "");
                root.message = err || "failed";
            }
            root.refresh();
        }
    }

    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
    }

    // Several monitor lines arrive per change; refresh once they stop.
    Timer { id: settle; interval: 400; onTriggered: root.refresh() }

    Component.onCompleted: refresh()
}
