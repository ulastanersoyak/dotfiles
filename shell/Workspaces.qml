import QtQuick
import Quickshell
import Quickshell.Hyprland

// Numbers of the workspaces that exist. The one shown on this monitor is
// cream; the rest are muted. Click to switch, scroll to step through.
Item {
    id: root

    required property var screen

    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1

    readonly property var ids: {
        var list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        var out = [];
        for (var i = 0; i < list.length; i++)
            if (list[i].id > 0) out.push(list[i].id);
        if (activeId > 0 && out.indexOf(activeId) < 0) out.push(activeId);
        out.sort(function (a, b) { return a - b; });
        return out;
    }

    function focus(target) {
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + target + " })");
    }

    implicitWidth: row.implicitWidth
    width: implicitWidth
    height: parent ? parent.height : row.implicitHeight

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => root.focus(wheel.angleDelta.y > 0 ? "'e-1'" : "'e+1'")
    }

    Row {
        id: row
        spacing: 12
        height: root.height

        Repeater {
            model: root.ids

            Label {
                required property int modelData
                readonly property bool current: modelData === root.activeId

                text: modelData
                height: row.height
                color: current ? Theme.bright : Theme.muted
                font.bold: current

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: root.focus(parent.modelData)
                }
            }
        }
    }
}
