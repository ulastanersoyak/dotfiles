import QtQuick
import Quickshell

// Screens and projectors: how each external screen is arranged, and a
// presentation mode that keeps everything awake and quiet.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    readonly property var choices: [
        { key: "right",  text: "extend to the right" },
        { key: "left",   text: "extend to the left" },
        { key: "mirror", text: "mirror the laptop screen" },
        { key: "only",   text: "this screen only" },
        { key: "off",    text: "off" }
    ]

    function size(o) {
        return o.disabled ? "off" : o.width + "×" + o.height + "  " + o.hz + " hz";
    }

    Component.onCompleted: Displays.refresh()

    Heading {
        text: "screens"
        action: Object.keys(Displays.layouts).length > 0 ? "reset" : ""
        onTriggered: Displays.reset()
    }

    Repeater {
        model: Displays.outputs.filter(function (o) { return o.name === Displays.laptop; })
        Entry {
            required property var modelData
            passive: true
            text: "laptop screen"
            detail: panel.size(modelData)
            detailColor: Theme.fg
        }
    }

    Repeater {
        model: Displays.externals

        Column {
            id: screen
            required property var modelData
            readonly property string layout: Displays.layoutOf(modelData.name)
            width: panel.width

            Rule {}

            Entry {
                passive: true
                text: screen.modelData.description || screen.modelData.name
                detail: screen.modelData.mirror ? "mirroring" : panel.size(screen.modelData)
                detailColor: Theme.fg
            }

            Repeater {
                model: panel.choices
                Entry {
                    required property var modelData
                    text: modelData.text
                    selected: screen.layout === modelData.key
                    onClicked: Displays.set(screen.modelData.name, modelData.key)
                }
            }
        }
    }

    Note {
        visible: Displays.externals.length === 0
        text: "no external screen connected. plug one in and this panel opens by itself."
    }

    // The HDMI port hangs off the NVIDIA card; in an intel-only session it
    // is dead and nothing here could switch it on without a new login.
    Column {
        visible: Gpu.session === "intel"
        width: panel.width

        Rule {}

        Note {
            color: Theme.yellow
            text: "the hdmi port is off: this session runs on intel only. usb-c screens work as they are."
        }

        Entry {
            text: "switch hdmi on at next login"
            detail: Gpu.hdmiNext ? "armed" : "once"
            detailColor: Gpu.hdmiNext ? Theme.bright : Theme.muted
            selected: Gpu.hdmiNext
            onClicked: Gpu.requestHdmi()
        }

        Note {
            visible: Gpu.hdmiNext
            text: "log out (super+ctrl+shift+m) and back in. works on battery too, for that one login."
        }
    }

    Rule {}

    Entry {
        text: "presentation mode"
        detail: Ui.presenting ? "on" : "off"
        detailColor: Ui.presenting ? Theme.bright : Theme.muted
        selected: Ui.presenting
        onClicked: Ui.setPresenting(!Ui.presenting)
    }

    Note {
        text: "keeps the screens from dimming or locking and holds notifications back until you switch it off."
    }
}
