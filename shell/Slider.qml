import QtQuick

// A thin line with a cream fill. Drag, click or scroll.
Item {
    id: slider

    property real value: 0      // 0..1
    property string label
    property string valueText: Math.round(value * 100)
    property int labelWidth: 44
    property int valueWidth: 34
    signal moved(real value)

    width: parent ? parent.width : 200
    implicitHeight: Theme.rowHeight
    height: implicitHeight

    Label {
        id: name
        anchors.left: parent.left
        anchors.leftMargin: 8
        width: slider.labelWidth
        height: parent.height
        text: slider.label
        color: Theme.muted
    }

    Item {
        id: track
        anchors.left: name.right
        anchors.right: number.left
        anchors.leftMargin: 8
        anchors.rightMargin: 10
        height: parent.height

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 2
            color: Theme.subtle
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * Math.max(0, Math.min(1, slider.value))
            height: 2
            color: Theme.bright
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width * Math.max(0, Math.min(1, slider.value)) - 1
            width: 2
            height: 12
            color: Theme.bright
        }

        MouseArea {
            anchors.fill: parent
            anchors.topMargin: -4
            anchors.bottomMargin: -4
            function set(x) { slider.moved(Math.max(0, Math.min(1, x / track.width))); }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => { if (pressed) set(mouse.x); }
            onWheel: wheel => slider.moved(Math.max(0, Math.min(1, slider.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    Label {
        id: number
        anchors.right: parent.right
        anchors.rightMargin: 8
        width: slider.valueWidth
        height: parent.height
        horizontalAlignment: Text.AlignRight
        text: slider.valueText
    }
}
