import QtQuick

// One clickable row in a panel: text on the left, a quiet detail on the right.
Item {
    id: entry

    property string text
    property string detail
    property bool selected: false   // marked with a cream "›"
    property bool dim: false
    property bool highlighted: false  // keyboard cursor (launcher)
    property bool passive: false      // information only: no hover, no click
    property color detailColor: Theme.muted
    signal clicked()

    width: parent ? parent.width : 200
    implicitHeight: Theme.rowHeight
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: entry.highlighted ? Theme.slate : area.containsMouse && !entry.passive ? Theme.surface : "transparent"
    }

    Label {
        id: mark
        anchors.left: parent.left
        anchors.leftMargin: 8
        height: parent.height
        width: 14
        text: entry.selected ? "›" : ""
        color: Theme.bright
    }

    Label {
        anchors.left: mark.right
        anchors.right: side.left
        anchors.rightMargin: 10
        height: parent.height
        elide: Text.ElideRight
        text: entry.text
        color: entry.selected || entry.highlighted ? Theme.bright : entry.dim ? Theme.muted : Theme.fg
    }

    Label {
        id: side
        anchors.right: parent.right
        anchors.rightMargin: 8
        height: parent.height
        text: entry.detail
        color: entry.detailColor
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (!entry.passive) entry.clicked()
    }
}
