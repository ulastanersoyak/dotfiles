import QtQuick

// Wi-Fi: switch the radio, see networks, connect (with a password prompt for
// networks that are new and secured), disconnect.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    // Network waiting for a password.
    property string asking: ""

    Component.onCompleted: { Net.refresh(); Net.scan(); }

    Heading {
        text: "wi-fi"
        action: Net.wifiEnabled ? "on" : "off"
        actionActive: Net.wifiEnabled
        onTriggered: Net.setWifi(!Net.wifiEnabled)
    }

    Note {
        visible: text !== ""
        text: Net.message
        color: Net.busy ? Theme.muted : Theme.red
    }

    Note {
        visible: !Net.wifiEnabled
        text: "wi-fi is switched off."
    }

    Repeater {
        model: Net.wifiEnabled ? Net.networks.slice(0, 12) : []

        Column {
            id: row
            required property var modelData
            readonly property bool saved: Net.known[modelData.ssid] === true
            width: panel.width

            Entry {
                text: row.modelData.ssid
                selected: row.modelData.active
                detail: (row.modelData.active ? "connected  " : row.saved ? "saved  " : row.modelData.secure ? "locked  " : "open  ")
                        + row.modelData.signal + "%"
                onClicked: {
                    if (Net.busy) return;
                    if (row.modelData.active) { Net.disconnect(); return; }
                    if (row.saved || !row.modelData.secure) { panel.asking = ""; Net.connect(row.modelData.ssid, ""); return; }
                    panel.asking = panel.asking === row.modelData.ssid ? "" : row.modelData.ssid;
                }
            }

            // Password line, only under the network that was clicked.
            Item {
                visible: panel.asking === row.modelData.ssid
                width: parent.width
                height: visible ? Theme.rowHeight + 4 : 0

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 22
                    anchors.rightMargin: 8
                    anchors.bottomMargin: 4
                    color: Theme.bgAlt
                    border.width: 1
                    border.color: field.activeFocus ? Theme.bright : Theme.subtle
                    radius: Theme.radius

                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.fg
                        selectionColor: Theme.slate
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        clip: true
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus(); }
                        onAccepted: {
                            if (text.length === 0) return;
                            Net.connect(row.modelData.ssid, text);
                            panel.asking = "";
                        }
                        Keys.onEscapePressed: panel.asking = ""

                        Label {
                            anchors.fill: parent
                            visible: field.text === ""
                            text: "password, then enter"
                            color: Theme.muted
                        }
                    }
                }
            }
        }
    }

    Note {
        visible: Net.wifiEnabled && Net.networks.length === 0
        text: Net.scanning ? "looking for networks…" : "no networks found."
    }

    Rule {}

    Entry {
        text: Net.scanning ? "scanning…" : "scan again"
        dim: Net.scanning
        visible: Net.wifiEnabled
        onClicked: Net.scan()
    }

    Entry {
        visible: Net.kind === "wired"
        text: "wired connection"
        detail: "connected"
        dim: true
        passive: true
    }
}
