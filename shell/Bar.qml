import QtQuick
import Quickshell
import Quickshell.Wayland

// One bar per monitor: workspaces and window title on the left, media in the
// middle, status on the right. Text only.
//
// The bar adapts to its width: the window title goes first, then the long
// forms of the network name and date, then the least-used status items. The
// media text shrinks to whatever is left and its buttons stay.
PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    readonly property int level: width >= 1500 ? 0 : width >= 1150 ? 1 : 2

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: Theme.barBackground
    WlrLayershell.namespace: "merc-bar"

    Component.onCompleted: Ui.registerBar(bar)

    // While presenting, tell the compositor the session is not idle.
    IdleInhibitor {
        window: bar
        enabled: Ui.presenting
    }

    // After login the screen is the bare wallpaper for a moment; the bar
    // settles onto it instead of appearing at once.
    property real shown: 0
    NumberAnimation on shown { from: 0; to: 1; duration: 600; easing.type: Easing.OutCubic }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Theme.barMargin
        anchors.rightMargin: Theme.barMargin
        anchors.topMargin: (bar.shown - 1) * 6
        opacity: bar.shown

        Row {
            id: left
            anchors.left: parent.left
            height: parent.height
            spacing: Theme.gap

            // The launcher for the mouse; the keyboard has Super+A.
            Label {
                height: parent.height
                text: "run"
                color: Ui.launcher === "apps" ? Theme.bright : run.containsMouse ? Theme.fg : Theme.muted

                MouseArea {
                    id: run
                    anchors.fill: parent
                    anchors.margins: -8
                    hoverEnabled: true
                    onClicked: Ui.toggleLauncher("apps", "")
                }
            }

            Workspaces { id: workspaces; screen: bar.screen }

            Label {
                readonly property var window: ToplevelManager.activeToplevel
                readonly property real room: (media.visible ? media.x : status.x) - x - Theme.gap
                height: parent.height
                width: Math.max(0, Math.min(implicitWidth, room))
                visible: bar.level === 0 && room > 60
                elide: Text.ElideRight
                color: Theme.muted
                text: window && window.title ? window.title : ""
            }
        }

        Media {
            id: media
            height: parent.height

            // The space between the workspaces and the status items. The
            // media sits in the middle of the bar when that is free, and
            // otherwise as close to the middle as the status items allow.
            readonly property real from: workspaces.x + workspaces.width + Theme.gap
            readonly property real to: status.x - Theme.gap
            maxWidth: to - from
            x: Math.max(from, Math.min((parent.width - width) / 2, to - width))
        }

        Status {
            id: status
            anchors.right: parent.right
            height: parent.height
            level: bar.level
        }
    }
}
