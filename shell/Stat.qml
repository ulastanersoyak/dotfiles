import QtQuick

// "vol 45" — a quiet lower-case name followed by its value. Clicking opens
// the panel named in `panel`; the item stays lit while that panel is open.
Item {
    id: stat

    property string name
    property string value
    property color valueColor: Theme.fg
    property string panel
    readonly property bool open: panel !== "" && Ui.panel === panel
    signal clicked()
    signal scrolled(int direction)

    implicitWidth: row.implicitWidth
    width: implicitWidth
    height: parent ? parent.height : row.implicitHeight

    Row {
        id: row
        spacing: 6
        height: stat.height

        Label {
            text: stat.name
            height: row.height
            visible: text !== ""
            color: stat.open ? Theme.bright : area.containsMouse ? Theme.fg : Theme.muted
        }
        Label {
            text: stat.value
            height: row.height
            visible: text !== ""
            color: stat.open || area.containsMouse ? Theme.bright : stat.valueColor
        }
    }

    // Underline while the panel is open.
    Rectangle {
        visible: stat.open
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        width: parent.width
        height: 1
        color: Theme.bright
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.leftMargin: -8
        anchors.rightMargin: -8
        hoverEnabled: true
        onClicked: {
            if (stat.panel !== "") Ui.toggle(stat.panel);
            stat.clicked();
        }
        onWheel: wheel => stat.scrolled(wheel.angleDelta.y > 0 ? 1 : -1)
    }
}
