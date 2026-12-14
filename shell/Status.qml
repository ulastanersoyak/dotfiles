import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Right side of the bar. Every item except the keyboard layout opens a panel
// when clicked; the clock opens a calendar.
//
// `level` is how much room the bar has: 0 shows everything, 1 shortens the
// disk item and date, 2 also drops the keyboard layout, processor, GPU and
// disk.
Row {
    id: root

    property int level: 0

    spacing: Theme.gap
    height: parent ? parent.height : implicitHeight

    // -------------------------------------------------------- notifications
    Stat {
        name: "ntf"
        panel: "notifications"
        value: Notifs.dnd ? "off" : Notifs.count > 0 ? String(Notifs.count) : ""
        valueColor: Notifs.dnd ? Theme.muted : Theme.bright
    }

    // -------------------------------------------------------------- screens
    // Only present when there is something to say: an external screen is
    // connected, or presentation mode is on.
    Stat {
        name: "scr"
        panel: "display"
        visible: Displays.externals.length > 0 || Ui.presenting
        value: Ui.presenting ? "presenting" : String(Displays.active)
        valueColor: Ui.presenting ? Theme.yellow : Theme.fg
    }

    // ------------------------------------------------------ keyboard layout
    property string layout: ""

    function shortLayout(name) {
        var n = (name || "").toLowerCase();
        if (n.indexOf("turk") >= 0) return "tr";
        if (n.indexOf("english") >= 0) return "us";
        return n.slice(0, 2);
    }

    Process {
        running: true
        command: ["sh", "-c", "hyprctl devices -j | jq -r '[.keyboards[] | select(.main)][0].active_keymap // empty'"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim()) root.layout = root.shortLayout(text.trim())
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            // data is "<keyboard name>,<layout name>"
            var data = String(event.data);
            root.layout = root.shortLayout(data.slice(data.lastIndexOf(",") + 1));
        }
    }

    Stat { name: "kb"; value: root.layout; visible: root.layout !== "" && root.level < 2 }

    // ------------------------------------------------------------ processor
    // Click: the full picture in btop.
    Stat {
        name: "cpu"
        visible: Sys.cpu >= 0 && root.level < 2
        value: Sys.cpu + "%"
        valueColor: Sys.cpu >= 90 ? Theme.red : Theme.fg
        onClicked: Quickshell.execDetached(["foot", "-c", Ui.repo + "/foot/foot.ini", "btop"])
    }

    // ------------------------------------------------------------------ GPU
    // Which card is doing the work and how busy it is: NVIDIA while it is
    // awake, otherwise Intel. Red when NVIDIA is awake on battery.
    Stat {
        name: "gpu"
        panel: "gpu"
        visible: (Gpu.present || Sys.gpu >= 0) && root.level < 2
        value: {
            var card = Gpu.names[Gpu.awake ? "nvidia" : "intel"];
            return Sys.gpu >= 0 ? card + " " + Sys.gpu + "%" : card;
        }
        valueColor: Gpu.awake && UPower.onBattery ? Theme.red : Theme.fg
    }

    // ----------------------------------------------------------------- fans
    // The faster fan; yellow when it is running hard.
    Stat {
        name: "fan"
        panel: "fans"
        visible: Fans.present && root.level < 2
        value: Fans.fastest > 0 ? Fans.short(Fans.fastest) : "off"
        valueColor: Fans.fastest >= 4000 ? Theme.yellow : Fans.fastest > 0 ? Theme.fg : Theme.muted
    }

    // ----------------------------------------------------------------- disk
    // free, then used/total, in GB. Narrower bars keep only the free space.
    Stat {
        name: "ssd"
        visible: Sys.diskTotal > 0 && root.level < 2
        value: root.level > 0 ? Sys.diskFree + "g free"
                              : Sys.diskFree + "g free  " + Sys.diskUsed + "/" + Sys.diskTotal + "g"
        valueColor: Sys.diskFree < 20 ? Theme.red : Theme.fg
        onClicked: Quickshell.execDetached(["foot", "-c", Ui.repo + "/foot/foot.ini", "yazi", "/"])
    }

    // -------------------------------------------------------------- network
    // Traffic in MB per second, never the network's name (it is in the
    // panel). "none" or "off" when there is no connection.
    Stat {
        name: "net"
        panel: "wifi"
        value: Net.kind === "" ? (Net.wifiEnabled ? "none" : "off")
                               : "↓" + Sys.rate(Sys.down) + " ↑" + Sys.rate(Sys.up) + " mb"
        valueColor: Net.kind === "" ? Theme.muted : Theme.fg
    }

    // ------------------------------------------------------------ Bluetooth
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int btConnected: {
        var list = Bluetooth.devices ? Bluetooth.devices.values : [];
        var n = 0;
        for (var i = 0; i < list.length; i++) if (list[i].connected) n++;
        return n;
    }

    Stat {
        name: "bt"
        panel: "bluetooth"
        visible: root.adapter !== null
        value: !root.adapter || !root.adapter.enabled ? "off" : root.btConnected > 0 ? String(root.btConnected) : "on"
        valueColor: root.adapter && root.adapter.enabled ? Theme.fg : Theme.muted
    }

    // --------------------------------------------------------------- volume
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    Stat {
        name: "vol"
        panel: "audio"
        visible: root.sink !== null && root.sink.audio !== null
        value: !root.sink || !root.sink.audio ? "" : root.sink.audio.muted ? "mute" : String(Math.round(root.sink.audio.volume * 100))
        valueColor: root.sink && root.sink.audio && root.sink.audio.muted ? Theme.muted : Theme.fg
        onScrolled: direction => {
            var v = root.sink.audio.volume + direction * 0.05;
            root.sink.audio.volume = Math.max(0, Math.min(1, v));
        }
    }

    // -------------------------------------------------------------- battery
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.ready && battery.isLaptopBattery
    readonly property int percent: hasBattery ? Math.round(battery.percentage * 100) : -1
    readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging

    Stat {
        name: root.hasBattery ? "bat" : "pwr"
        panel: "power"
        value: root.hasBattery ? root.percent + (root.charging ? "+" : "") : ""
        valueColor: root.hasBattery && !root.charging && root.percent <= 15 ? Theme.red : Theme.fg
    }

    // ---------------------------------------------------------------- clock
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Stat {
        panel: "calendar"
        name: root.level > 0 ? "" : Qt.formatDateTime(clock.date, "ddd d MMM").toLowerCase()
        value: Qt.formatDateTime(clock.date, "HH:mm")
        valueColor: Theme.bright
    }
}
