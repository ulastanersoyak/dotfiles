import QtQuick
import Quickshell

// Previous / play-pause / next and the current track, for whatever is
// playing: Spotify, a YouTube tab in Firefox, mpv. Hidden when nothing is
// open. Click the track text for the media panel (cover, seeking, choice of
// player); right-click it to step to the next player.
Row {
    id: root

    readonly property var players: Players.all
    readonly property var player: Players.current
    readonly property string track: Players.track

    // Width the bar can spare; the track text shrinks to fit and disappears
    // before it would run into the status items.
    property real maxWidth: 10000
    readonly property real textRoom: maxWidth - 96

    // The three buttons need about 80 px; with less room (a small projector)
    // the media controls step aside for the status items.
    visible: player !== null && maxWidth >= 80
    spacing: 14
    height: parent ? parent.height : implicitHeight

    component Button: Label {
        id: button
        property bool enabledAction: true
        signal act()

        height: root.height
        font.pixelSize: Theme.fontSize + 3
        color: !enabledAction ? Theme.subtle : area.containsMouse ? Theme.bright : Theme.fg

        MouseArea {
            id: area
            anchors.fill: parent
            anchors.margins: -5
            hoverEnabled: true
            onClicked: if (button.enabledAction) button.act()
        }
    }

    Button {
        text: "\u{F04AE}"
        enabledAction: root.player ? root.player.canGoPrevious : false
        onAct: root.player.previous()
    }
    Button {
        text: root.player && root.player.isPlaying ? "\u{F03E4}" : "\u{F040A}"
        enabledAction: root.player ? root.player.canTogglePlaying : false
        onAct: root.player.togglePlaying()
    }
    Button {
        text: "\u{F04AD}"
        enabledAction: root.player ? root.player.canGoNext : false
        onAct: root.player.next()
    }

    // Sound wave of what the speakers are playing. Flat when paused, and
    // the first thing to go when the bar is short of room.
    Row {
        id: wave
        visible: root.textRoom > 260
        height: root.height
        spacing: 2

        Repeater {
            model: 14

            Item {
                required property int index
                width: 2
                height: wave.height

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 2 + Math.round((Players.wave[index] || 0) * 14)
                    color: Players.playing ? Theme.bright : Theme.subtle
                }
            }
        }
    }

    Label {
        text: root.track
        height: root.height
        width: Math.max(0, Math.min(implicitWidth, 460, root.textRoom - (wave.visible ? 70 : 0)))
        visible: root.textRoom > 60
        elide: Text.ElideRight
        color: Ui.panel === "media" || title.containsMouse ? Theme.bright
             : root.player && root.player.isPlaying ? Theme.fg : Theme.muted

        MouseArea {
            id: title
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) Players.cycle();
                else Ui.toggle("media");
            }
        }
    }

    // Which player this is, shown only when there is a choice.
    Label {
        visible: root.players.length > 1 && root.textRoom > 600
        text: root.player ? (root.player.identity || "").toLowerCase() : ""
        height: root.height
        color: Theme.muted
    }
}
