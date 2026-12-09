import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Fans: how fast each one turns, how warm the processor and graphics card
// are, and the power profile, which is the one lever that changes how hard
// they have to work. The fan speed itself is the firmware's decision.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    function warm(t) { return t >= 90 ? Theme.red : t >= 75 ? Theme.yellow : Theme.fg; }

    Heading { text: "fans" }

    Repeater {
        model: Fans.fans
        Entry {
            required property var modelData
            text: modelData.name
            detail: modelData.rpm > 0 ? modelData.rpm + " rpm" : "stopped"
            detailColor: modelData.rpm > 0 ? Theme.fg : Theme.muted
            dim: true
            passive: true
        }
    }

    Entry {
        visible: Fans.cpuTemp >= 0
        text: "processor"
        detail: Fans.cpuTemp + "°c"
        detailColor: panel.warm(Fans.cpuTemp)
        dim: true
        passive: true
    }

    Entry {
        visible: Gpu.present
        text: "nvidia card"
        detail: Fans.gpuTemp >= 0 ? Fans.gpuTemp + "°c" : "asleep"
        detailColor: Fans.gpuTemp >= 0 ? panel.warm(Fans.gpuTemp) : Theme.muted
        dim: true
        passive: true
    }

    Rule {}
    Heading { text: "control" }

    Entry {
        visible: Fans.controllable
        text: "automatic"
        detail: "firmware decides"
        selected: !Fans.manual
        onClicked: Fans.setAuto()
    }
    Entry {
        visible: Fans.controllable
        text: "fixed speed"
        detail: Fans.manual ? Fans.mode + "%" : ""
        selected: Fans.manual
        onClicked: if (!Fans.manual) Fans.setPercent(50)
    }
    Slider {
        visible: Fans.controllable && Fans.manual
        label: "speed"
        // the slider covers 25-100 percent
        value: (Number(Fans.mode) - 25) / 75
        onMoved: v => Fans.setPercent(25 + v * 75)
    }
    Note {
        visible: Fans.controllable && Fans.manual
        text: "the firmware takes over again above 92°c, and after suspend or a restart."
    }
    Note {
        visible: !Fans.controllable
        text: "fan control needs its driver: run sudo fans/install.sh in the setup's folder."
    }

    Rule {}
    Heading { text: "profile" }

    Entry {
        text: "power saver"
        detail: "quietest"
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
        detail: "loudest"
        selected: PowerProfiles.profile === PowerProfile.Performance
        onClicked: PowerProfiles.profile = PowerProfile.Performance
    }

    Note {
        visible: !Fans.manual
        text: "on automatic the firmware sets the fan speed from the temperature; a lower profile keeps the processor cooler, so the fans spin slower."
    }
}
