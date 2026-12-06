import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Graphics: what this session runs on, whether the NVIDIA card is awake, and
// which mode to use from the next login.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    property bool confirmLogout: false
    Timer { id: disarm; interval: 3000; onTriggered: panel.confirmLogout = false }

    // `gpumode` in a terminal may have changed the choice meanwhile.
    Component.onCompleted: Gpu.refresh()

    Heading { text: "graphics" }

    Entry {
        text: "this session"
        detail: Gpu.session === "hybrid" ? "intel + nvidia" : Gpu.session === "intel" ? "intel only" : "preview window"
        detailColor: Theme.fg
        dim: true
        passive: true
    }

    Entry {
        text: "nvidia card"
        detail: !Gpu.present ? "not found" : Gpu.awake ? "awake" : "asleep"
        detailColor: Gpu.awake && UPower.onBattery ? Theme.red : Theme.fg
        dim: true
        passive: true
    }

    Note {
        visible: Gpu.awake && UPower.onBattery
        color: Theme.red
        text: "the nvidia card is awake on battery and is draining it. log out and back in to put it to sleep."
    }

    Rule {}
    Heading { text: "from next login" }

    Entry {
        text: "intel"
        detail: "best battery"
        selected: Gpu.next === "intel"
        onClicked: Gpu.setNext("intel")
    }
    Entry {
        text: "intel + nvidia"
        detail: "hdmi port works"
        selected: Gpu.next === "nvidia"
        onClicked: Gpu.setNext("nvidia")
    }

    Note {
        text: "the choice applies when you log in again. a login on battery uses intel only, unless hdmi was asked for in the screens panel. to run one program on the nvidia card, start it from the launcher with shift+enter."
    }

    Rule {}

    Entry {
        text: panel.confirmLogout ? "click again to log out" : "log out now"
        detailColor: Theme.red
        onClicked: {
            if (!panel.confirmLogout) { panel.confirmLogout = true; disarm.restart(); return; }
            Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.exit())"]);
        }
    }
}
