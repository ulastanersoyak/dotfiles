import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Sound: output volume and device, a volume line for every program that is
// playing something, microphone volume and mute.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    function nodes(wantSink) {
        var all = Pipewire.nodes ? Pipewire.nodes.values : [];
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var n = all[i];
            if (!n || n.isStream || !n.audio) continue;
            if (n.isSink === wantSink) out.push(n);
        }
        return out;
    }

    // Programs currently playing audio. Streams that record instead (a
    // visualiser, a call's microphone) are the ones that are not sinks.
    readonly property var streams: {
        var all = Pipewire.nodes ? Pipewire.nodes.values : [];
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var n = all[i];
            if (!n || !n.isStream || !n.isSink || !n.audio) continue;
            // The screen-reader service keeps idle streams open all day.
            if (appName(n).indexOf("speech-dispatcher") === 0) continue;
            out.push(n);
        }
        return out;
    }
    // Volume of a stream is only readable while it is being tracked.
    PwObjectTracker { objects: panel.streams }

    function appName(node) {
        var p = node.properties || {};
        return String(p["application.name"] || node.description || node.name || "app").toLowerCase();
    }

    function title(node) {
        return String(node.description || node.nickname || node.name || "");
    }

    Heading {
        text: "output"
        action: panel.sink && panel.sink.audio ? (panel.sink.audio.muted ? "muted" : "mute") : ""
        actionActive: panel.sink !== null && panel.sink.audio !== null && panel.sink.audio.muted
        onTriggered: panel.sink.audio.muted = !panel.sink.audio.muted
    }

    Slider {
        visible: panel.sink !== null && panel.sink.audio !== null
        label: "vol"
        value: visible ? panel.sink.audio.volume : 0
        onMoved: v => panel.sink.audio.volume = v
    }

    Repeater {
        model: panel.nodes(true)

        Entry {
            required property var modelData
            text: panel.title(modelData)
            selected: modelData === panel.sink
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }

    Rule { visible: panel.streams.length > 0 }
    Heading { visible: panel.streams.length > 0; text: "programs" }

    Repeater {
        model: panel.streams

        Column {
            id: app
            required property var modelData
            width: panel.width

            Entry {
                text: panel.appName(app.modelData)
                detail: app.modelData.audio.muted ? "muted" : "mute"
                detailColor: app.modelData.audio.muted ? Theme.bright : Theme.muted
                onClicked: app.modelData.audio.muted = !app.modelData.audio.muted
            }
            Slider {
                label: ""
                value: app.modelData.audio.volume
                onMoved: v => app.modelData.audio.volume = v
            }
        }
    }

    Rule {}

    Heading {
        text: "microphone"
        action: panel.source && panel.source.audio ? (panel.source.audio.muted ? "muted" : "mute") : ""
        actionActive: panel.source !== null && panel.source.audio !== null && panel.source.audio.muted
        onTriggered: panel.source.audio.muted = !panel.source.audio.muted
    }

    Slider {
        visible: panel.source !== null && panel.source.audio !== null
        label: "mic"
        value: visible ? panel.source.audio.volume : 0
        onMoved: v => panel.source.audio.volume = v
    }

    Repeater {
        model: panel.nodes(false)

        Entry {
            required property var modelData
            text: panel.title(modelData)
            selected: modelData === panel.source
            onClicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }
}
