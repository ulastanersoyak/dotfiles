import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The drop-down under the right side of the bar. Its content is whichever
// panel Ui.panel names. Closes on Escape or a click anywhere else.
PanelWindow {
    id: win

    readonly property var pages: ({
        wifi: "PanelWifi.qml",
        bluetooth: "PanelBluetooth.qml",
        gpu: "PanelGpu.qml",
        fans: "PanelFans.qml",
        audio: "PanelAudio.qml",
        media: "PanelMedia.qml",
        power: "PanelPower.qml",
        notifications: "PanelNotifications.qml",
        calendar: "PanelCalendar.qml",
        display: "PanelDisplay.qml"
    })
    readonly property bool open: Ui.panel !== "" && pages[Ui.panel] !== undefined

    screen: Ui.screen
    visible: open
    anchors { top: true; right: true }
    margins { top: 2; right: 10 }
    exclusiveZone: 0
    implicitWidth: Theme.panelWidth
    implicitHeight: Math.max(60, Math.min(page.implicitHeight + 2 * Theme.pad, screen ? screen.height - 80 : 700))
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "merc-panel"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win].concat(Ui.bars)
        active: win.open
        onCleared: Ui.close()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        border.width: 1
        border.color: Theme.bright
        radius: Theme.radius
        clip: true

        FocusScope {
            anchors.fill: parent
            anchors.margins: Theme.pad
            focus: true
            Keys.onEscapePressed: Ui.close()

            Flickable {
                anchors.fill: parent
                contentHeight: page.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Loader {
                    id: page
                    width: parent.width
                    // Each panel is created when opened and destroyed when
                    // closed, so nothing scans or polls in the background.
                    source: win.open ? Qt.resolvedUrl(win.pages[Ui.panel]) : ""
                }
            }
        }
    }
}
