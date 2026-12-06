import QtQuick

// Notifications that have not been dismissed, newest first, and the
// do-not-disturb switch.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    Heading {
        text: "notifications"
        action: Notifs.dnd ? "do not disturb: on" : "do not disturb: off"
        actionActive: Notifs.dnd
        onTriggered: Notifs.dnd = !Notifs.dnd
    }

    Note {
        visible: Notifs.dnd
        text: "new notifications are collected here without popping up. critical ones still show."
    }

    Note {
        visible: Notifs.count === 0
        text: "nothing new."
    }

    Repeater {
        model: Notifs.history

        Item {
            id: card
            required property var model
            width: panel.width
            height: text.implicitHeight + 14

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: area.containsMouse ? Theme.surface : "transparent"
            }

            Column {
                id: text
                x: 8
                y: 7
                width: parent.width - 16
                spacing: 2

                Item {
                    width: parent.width
                    height: head.implicitHeight
                    Label {
                        id: head
                        width: parent.width - when.width - 8
                        elide: Text.ElideRight
                        text: card.model.summary || card.model.app
                        color: card.model.critical ? Theme.red : Theme.bright
                    }
                    Label {
                        id: when
                        anchors.right: parent.right
                        text: card.model.time
                        color: Theme.muted
                    }
                }
                Label {
                    width: parent.width
                    visible: card.model.body !== ""
                    text: card.model.body
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: Theme.fg
                    font.pixelSize: Theme.fontSize - 1
                }
                Label {
                    visible: card.model.app !== "" && card.model.summary !== ""
                    text: card.model.app.toLowerCase()
                    color: Theme.muted
                    font.pixelSize: Theme.fontSize - 1
                }
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Notifs.remove(card.model.key, true)
            }
        }
    }

    Rule { visible: Notifs.count > 0 }

    Entry {
        visible: Notifs.count > 0
        text: "clear all"
        onClicked: Notifs.clear()
    }
}
