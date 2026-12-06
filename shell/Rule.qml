import QtQuick

// Thin separator between sections of a panel.
Item {
    width: parent ? parent.width : 200
    implicitHeight: 13
    height: implicitHeight

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 8
        width: parent.width - 16
        height: 1
        color: Theme.surface
    }
}
