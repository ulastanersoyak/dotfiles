import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Power: battery, performance profile, screen brightness, and leaving the
// session. Anything that ends the session asks for a second click.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.ready && battery.isLaptopBattery

    // Which destructive entry is armed, waiting for the second click.
    property string armed: ""
    Timer { id: disarm; interval: 3000; onTriggered: panel.armed = "" }

    function duration(seconds) {
        var m = Math.round(seconds / 60);
        return m >= 60 ? Math.floor(m / 60) + "h " + (m % 60) + "m" : m + "m";
    }

    function confirm(name, command) {
        if (armed !== name) { armed = name; disarm.restart(); return; }
        armed = "";
        Ui.close();
        Quickshell.execDetached(command);
    }

    Component.onCompleted: Brightness.refresh()

    Heading { text: "power" }

    Entry {
        visible: panel.hasBattery
        text: "battery"
        dim: true
        passive: true
        detailColor: Theme.fg
        detail: {
            if (!panel.hasBattery) return "";
            var b = panel.battery;
            var out = Math.round(b.percentage * 100) + "%";
            if (b.state === UPowerDeviceState.Charging && b.timeToFull > 0) out += "  full in " + panel.duration(b.timeToFull);
            else if (b.state === UPowerDeviceState.Discharging && b.timeToEmpty > 0) out += "  " + panel.duration(b.timeToEmpty) + " left";
            else if (b.state === UPowerDeviceState.FullyCharged) out += "  full";
            else if (!UPower.onBattery) out += "  plugged in";
            return out;
        }
    }

    Slider {
        visible: Brightness.available
        label: "light"
        value: Brightness.value
        onMoved: v => Brightness.set(v)
    }

    Rule {}
    Heading { text: "profile" }

    Entry {
        text: "power saver"
        selected: PowerProfiles.profile === PowerProfile.PowerSaver
        onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
    }
    Entry {
        text: "balanced"
        selected: PowerProfiles.profile === PowerProfile.Balanced
        onClicked: PowerProfiles.profile = PowerProfile.Balanced
    }
    Entry {
        visible: PowerProfiles.hasPerformanceProfile
        text: "performance"
        selected: PowerProfiles.profile === PowerProfile.Performance
        onClicked: PowerProfiles.profile = PowerProfile.Performance
    }

    Rule {}
    Heading { text: "session" }

    Entry {
        text: "lock"
        onClicked: { Ui.close(); Quickshell.execDetached(["loginctl", "lock-session"]); }
    }
    Entry {
        text: "suspend"
        onClicked: { Ui.close(); Quickshell.execDetached(["systemctl", "suspend"]); }
    }
    Entry {
        text: panel.armed === "logout" ? "click again to log out" : "log out"
        onClicked: panel.confirm("logout", ["hyprctl", "eval", "hl.dispatch(hl.dsp.exit())"])
    }
    Entry {
        text: panel.armed === "reboot" ? "click again to restart" : "restart"
        onClicked: panel.confirm("reboot", ["systemctl", "reboot"])
    }
    Entry {
        text: panel.armed === "off" ? "click again to shut down" : "shut down"
        onClicked: panel.confirm("off", ["systemctl", "poweroff"])
    }
}
