import QtQuick
import Quickshell

// What is playing: cover, title, a line to seek along, previous / play /
// next, the player's own volume, and a list to choose from when several
// programs are playing something.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    readonly property var player: Players.current
    readonly property real length: player && player.lengthSupported ? player.length : 0
    readonly property bool seekable: player !== null && player.canSeek && player.positionSupported && length > 0

    // Players only announce their position when it jumps, so ask while open.
    Timer {
        interval: 1000
        repeat: true
        running: panel.player !== null && panel.player.isPlaying
        onTriggered: panel.player.positionChanged()
    }

    Heading {
        text: panel.player ? Players.name(panel.player) : "media"
        action: Players.all.length > 1 ? "next player" : ""
        onTriggered: Players.cycle()
    }

    Note {
        visible: panel.player === null
        text: "nothing is playing. start music or a video and it shows up here."
    }

    Item {
        visible: panel.player !== null
        width: panel.width
        implicitHeight: 96
        height: implicitHeight

        Rectangle {
            id: cover
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 80
            height: 80
            color: Theme.surface
            radius: Theme.radius
            clip: true

            Label {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "\u{F075A}"
                font.pixelSize: 28
                color: Theme.muted
            }
            Image {
                id: art
                anchors.fill: parent
                source: panel.player ? panel.player.trackArtUrl || "" : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 160
                sourceSize.height: 160
            }
        }

        Column {
            anchors.left: cover.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Label {
                width: parent.width
                text: panel.player ? panel.player.trackTitle || Players.name(panel.player) : ""
                color: Theme.bright
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                visible: text !== ""
                text: panel.player ? panel.player.trackArtist || "" : ""
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                visible: text !== ""
                text: panel.player ? panel.player.trackAlbum || "" : ""
                color: Theme.muted
                elide: Text.ElideRight
            }
        }
    }

    Slider {
        visible: panel.seekable
        labelWidth: 56
        valueWidth: 56
        label: visible ? Players.clock(panel.player.position) : ""
        valueText: Players.clock(panel.length)
        value: visible ? panel.player.position / panel.length : 0
        onMoved: v => panel.player.position = v * panel.length
    }

    Row {
        visible: panel.player !== null
        anchors.horizontalCenter: parent.horizontalCenter
        height: Theme.rowHeight + 10
        spacing: 34

        component Button: Label {
            id: button
            property bool usable: true
            signal act()

            height: parent.height
            font.pixelSize: Theme.fontSize + 9
            color: !usable ? Theme.subtle : area.containsMouse ? Theme.bright : Theme.fg

            MouseArea {
                id: area
                anchors.fill: parent
                anchors.margins: -8
                hoverEnabled: true
                onClicked: if (button.usable) button.act()
            }
        }

        Button {
            text: "\u{F04AE}"
            usable: panel.player ? panel.player.canGoPrevious : false
            onAct: panel.player.previous()
        }
        Button {
            text: panel.player && panel.player.isPlaying ? "\u{F03E4}" : "\u{F040A}"
            usable: panel.player ? panel.player.canTogglePlaying : false
            onAct: panel.player.togglePlaying()
        }
        Button {
            text: "\u{F04AD}"
            usable: panel.player ? panel.player.canGoNext : false
            onAct: panel.player.next()
        }
    }

    Slider {
        visible: panel.player !== null && panel.player.volumeSupported && panel.player.canControl
        label: "vol"
        value: visible ? panel.player.volume : 0
        onMoved: v => panel.player.volume = v
    }

    Rule { visible: Players.all.length > 1 }
    Heading { visible: Players.all.length > 1; text: "players" }

    Repeater {
        model: Players.all.length > 1 ? Players.all : []

        Entry {
            required property var modelData
            text: Players.name(modelData) + (modelData.trackTitle ? "  ·  " + modelData.trackTitle : "")
            detail: modelData.isPlaying ? "playing" : "paused"
            selected: modelData === panel.player
            onClicked: Players.pick(modelData)
        }
    }

    Rule {}
    Entry {
        text: "sound devices and volumes"
        detail: "›"
        onClicked: Ui.toggle("audio")
    }
}
