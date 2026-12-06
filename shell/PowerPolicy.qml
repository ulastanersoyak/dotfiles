import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Plugging in or unplugging switches the power profile and the laptop
// panel's refresh rate (165 Hz on AC, 60 Hz on battery).
//
// The refresh rate itself is chosen in hypr/lua/monitors.lua from the AC
// state; reloading the config makes it pick again. No polling.
Scope {
    id: root

    // The value settles while UPower connects; that is not an unplug.
    property bool ready: false
    Timer { interval: 4000; running: true; onTriggered: root.ready = true }

    Connections {
        target: UPower
        function onOnBatteryChanged() {
            if (!root.ready || Ui.nested) return;
            PowerProfiles.profile = UPower.onBattery ? PowerProfile.PowerSaver : PowerProfile.Balanced;
            Quickshell.execDetached(["hyprctl", "reload"]);
        }
    }
}
