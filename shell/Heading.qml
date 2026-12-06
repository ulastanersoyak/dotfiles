import QtQuick

// Section title of a panel, with an optional clickable word on the right
// ("on", "scan", "clear").
Item {
    id: heading

    property string text
    property string action
    property bool actionActive: false
    signal triggered()

    width: parent ? parent.width : 200
    implicitHeight: Theme.rowHeight
    height: implicitHeight

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 8
        height: parent.height
        text: heading.text
        color: Theme.muted
    }

    Label {
        anchors.right: parent.right
        anchors.rightMargin: 8
        height: parent.height
        visible: heading.action !== ""
        text: heading.action
        color: area.containsMouse || heading.actionActive ? Theme.bright : Theme.fg
        font.underline: area.containsMouse

        MouseArea {
            id: area
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            onClicked: heading.triggered()
        }
    }
}
