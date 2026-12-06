import QtQuick
import Quickshell
import Quickshell.Wayland

// New notifications, stacked under the right end of the bar. Click one to
// dismiss it; it otherwise leaves on its own and stays in the history.
PanelWindow {
    id: win

    screen: Ui.screen
    // The notifications panel shows the same items; no need for both.
    visible: Notifs.popups.count > 0 && Ui.panel === ""
    anchors { top: true; right: true }
    margins { top: 2; right: 10 }
    exclusiveZone: 0
    implicitWidth: Theme.panelWidth
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "merc-notifications"

    Column {
        id: stack
        width: parent.width
        spacing: 6

        Repeater {
            model: Notifs.popups

            Rectangle {
                id: card
                required property var model
                width: stack.width
                height: body.implicitHeight + 2 * 12
                color: Theme.bg
                border.width: 1
                border.color: card.model.critical ? Theme.red : Theme.bright
                radius: Theme.radius

                Timer {
                    interval: card.model.life > 0 ? card.model.life : 1
                    running: card.model.life > 0 && !area.containsMouse
                    onTriggered: Notifs.hide(card.model.key)
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Notifs.remove(card.model.key, true)
                }

                Column {
                    id: body
                    x: 14
                    y: 12
                    width: parent.width - 28
                    spacing: 3

                    Item {
                        width: parent.width
                        height: title.implicitHeight
                        Label {
                            id: title
                            width: parent.width - source.width - 10
                            elide: Text.ElideRight
                            text: card.model.summary || card.model.app
                            color: card.model.critical ? Theme.red : Theme.bright
                            font.bold: true
                        }
                        Label {
                            id: source
                            anchors.right: parent.right
                            text: card.model.summary !== "" ? card.model.app.toLowerCase() : ""
                            color: Theme.muted
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }

                    Label {
                        width: parent.width
                        visible: card.model.body !== ""
                        text: card.model.body
                        wrapMode: Text.WordWrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                    }

                    Row {
                        visible: card.model.actions.count > 0
                        spacing: 18
                        topPadding: 3

                        Repeater {
                            model: card.model.actions

                            Label {
                                required property var model
                                text: model.label
                                color: act.containsMouse ? Theme.bright : Theme.fg
                                font.underline: true

                                MouseArea {
                                    id: act
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    onClicked: Notifs.invoke(card.model.key, parent.model.slot)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
