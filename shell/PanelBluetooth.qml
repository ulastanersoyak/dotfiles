import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth: switch the adapter, connect and disconnect paired devices,
// scan for and pair new ones.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled

    readonly property var devices: {
        var list = Bluetooth.devices ? Bluetooth.devices.values.slice() : [];
        var paired = [], found = [];
        for (var i = 0; i < list.length; i++) {
            var d = list[i];
            if (d.paired || d.connected) paired.push(d);
            // Unnamed devices are noise: every phone and beacon in range.
            else if (d.name && d.name !== d.address) found.push(d);
        }
        function byName(a, b) { return String(a.name).localeCompare(String(b.name)); }
        paired.sort(function (a, b) { return a.connected !== b.connected ? (a.connected ? -1 : 1) : byName(a, b); });
        found.sort(byName);
        return { paired: paired, found: found };
    }

    // Stop scanning when the panel closes; it costs power.
    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false

    Heading {
        text: "bluetooth"
        action: panel.adapter === null ? "" : panel.on ? "on" : "off"
        actionActive: panel.on
        onTriggered: panel.adapter.enabled = !panel.adapter.enabled
    }

    Note { visible: panel.adapter === null; text: "no bluetooth adapter found." }
    Note { visible: panel.adapter !== null && !panel.on; text: "bluetooth is switched off." }
    Note { visible: panel.on && panel.devices.paired.length === 0; text: "no paired devices yet. scan to find one." }

    Repeater {
        model: panel.on ? panel.devices.paired : []

        Entry {
            required property var modelData
            text: modelData.name || modelData.address
            selected: modelData.connected
            detail: modelData.pairing ? "pairing…"
                  : modelData.state === BluetoothDeviceState.Connecting ? "connecting…"
                  : modelData.state === BluetoothDeviceState.Disconnecting ? "disconnecting…"
                  : modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%  connected" : "connected")
                  : "paired"
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
        }
    }

    Rule { visible: panel.on }

    Heading {
        visible: panel.on
        text: "nearby"
        action: panel.adapter && panel.adapter.discovering ? "scanning… stop" : "scan"
        actionActive: panel.adapter !== null && panel.adapter.discovering
        onTriggered: panel.adapter.discovering = !panel.adapter.discovering
    }

    Repeater {
        model: panel.on ? panel.devices.found.slice(0, 8) : []

        Entry {
            required property var modelData
            text: modelData.name
            detail: modelData.pairing ? "pairing…" : "pair"
            onClicked: {
                // Trusting lets the device reconnect on its own later.
                modelData.trusted = true;
                modelData.pair();
            }
        }
    }

    Note {
        visible: panel.on && panel.adapter.discovering && panel.devices.found.length === 0
        text: "put the device in pairing mode."
    }
}
