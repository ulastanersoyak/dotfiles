import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland

// A small line at the bottom of the screen when volume or brightness changes.
PanelWindow {
    id: win

    property string label: "vol"
    property real level: 0
    property bool waitingForBrightness: false
    // The first values arrive while the audio service connects; those are
    // not changes the user made.
    property bool ready: false

    function show(name, value) {
        label = name;
        level = value;
        hide.restart();
    }

    function brightness() {
        waitingForBrightness = true;
        Brightness.refresh();
    }

    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    function volume() {
        if (!ready || !audio || Ui.panel === "audio") return;
        show(audio.muted ? "mute" : "vol", audio.muted ? 0 : audio.volume);
    }

    Connections {
        target: win.audio
        function onVolumeChanged() { win.volume(); }
        function onMutedChanged() { win.volume(); }
    }

    Connections {
        target: Brightness
        function onRefreshed() {
            if (!win.waitingForBrightness) return;
            win.waitingForBrightness = false;
            win.show("light", Brightness.value);
        }
    }

    Timer { interval: 2000; running: true; onTriggered: win.ready = true }
    Timer { id: hide; interval: 1400 }

    screen: Ui.screen
    visible: hide.running
    anchors { bottom: true }
    margins { bottom: 90 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 300
    implicitHeight: 40
    color: "transparent"
    // Never takes clicks or focus.
    mask: Region {}

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "merc-osd"

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        border.width: 1
        border.color: Theme.subtle
        radius: Theme.radius

        Label {
            id: name
            x: 14
            width: 42
            height: parent.height
            text: win.label
            color: Theme.muted
        }

        Item {
            anchors.left: name.right
            anchors.right: number.left
            anchors.leftMargin: 6
            anchors.rightMargin: 12
            height: parent.height

            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; color: Theme.subtle }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * Math.max(0, Math.min(1, win.level))
                height: 2
                color: Theme.bright
            }
        }

        Label {
            id: number
            anchors.right: parent.right
            anchors.rightMargin: 14
            width: 30
            height: parent.height
            horizontalAlignment: Text.AlignRight
            text: Math.round(win.level * 100)
        }
    }
}
