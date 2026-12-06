import QtQuick
import Quickshell

// A month at a time, weeks starting on Monday, with ISO week numbers.
// Scroll or use the arrows to change month; click the title to come back.
Column {
    id: panel

    width: parent ? parent.width : Theme.panelWidth

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date today: clock.date

    // First day of the month on show.
    property date shown: new Date(today.getFullYear(), today.getMonth(), 1)

    function step(months) {
        shown = new Date(shown.getFullYear(), shown.getMonth() + months, 1);
    }

    function isoWeek(d) {
        var t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        var day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        var yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - yearStart) / 86400000 + 1) / 7);
    }

    // Six rows of seven days, starting on the Monday on or before the 1st.
    readonly property var weeks: {
        var first = new Date(shown.getFullYear(), shown.getMonth(), 1);
        var offset = (first.getDay() + 6) % 7;
        var rows = [];
        for (var w = 0; w < 6; w++) {
            var days = [];
            for (var d = 0; d < 7; d++)
                days.push(new Date(first.getFullYear(), first.getMonth(), 1 - offset + w * 7 + d));
            // A sixth row that is entirely next month is left out.
            if (w === 5 && days[0].getMonth() !== shown.getMonth()) break;
            rows.push({ week: isoWeek(days[0]), days: days });
        }
        return rows;
    }

    readonly property real cell: (width - 16) / 8

    Item {
        width: parent.width
        height: Theme.rowHeight

        Label {
            x: 8
            height: parent.height
            text: Qt.formatDate(panel.shown, "MMMM yyyy").toLowerCase()
            color: title.containsMouse ? Theme.bright : Theme.fg
            MouseArea {
                id: title
                anchors.fill: parent
                hoverEnabled: true
                onClicked: panel.shown = new Date(panel.today.getFullYear(), panel.today.getMonth(), 1)
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            height: parent.height
            spacing: 18

            Repeater {
                model: [{ text: "‹", by: -1 }, { text: "›", by: 1 }]
                Label {
                    required property var modelData
                    height: parent.height
                    text: modelData.text
                    font.pixelSize: Theme.fontSize + 3
                    color: arrow.containsMouse ? Theme.bright : Theme.muted
                    MouseArea {
                        id: arrow
                        anchors.fill: parent
                        anchors.margins: -8
                        hoverEnabled: true
                        onClicked: panel.step(parent.modelData.by)
                    }
                }
            }
        }
    }

    Rule {}

    Item {
        width: parent.width
        height: grid.height

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => panel.step(wheel.angleDelta.y > 0 ? -1 : 1)
        }

        Column {
            id: grid
            x: 8
            width: parent.width - 16

            Row {
                Repeater {
                    model: ["wk", "mo", "tu", "we", "th", "fr", "sa", "su"]
                    Label {
                        required property string modelData
                        required property int index
                        width: panel.cell
                        height: Theme.rowHeight
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: index === 0 ? Theme.subtle : Theme.muted
                    }
                }
            }

            Repeater {
                model: panel.weeks

                Row {
                    id: week
                    required property var modelData

                    Label {
                        width: panel.cell
                        height: Theme.rowHeight
                        horizontalAlignment: Text.AlignHCenter
                        text: week.modelData.week
                        color: Theme.subtle
                    }

                    Repeater {
                        model: week.modelData.days

                        Item {
                            id: day
                            required property var modelData
                            readonly property bool inMonth: modelData.getMonth() === panel.shown.getMonth()
                            readonly property bool isToday: modelData.toDateString() === panel.today.toDateString()
                            width: panel.cell
                            height: Theme.rowHeight

                            Rectangle {
                                visible: day.isToday
                                anchors.centerIn: parent
                                width: 28
                                height: 22
                                radius: Theme.radius
                                color: Theme.bright
                            }
                            Label {
                                anchors.fill: parent
                                horizontalAlignment: Text.AlignHCenter
                                text: day.modelData.getDate()
                                font.bold: day.isToday
                                color: day.isToday ? Theme.bg : day.inMonth ? Theme.fg : Theme.subtle
                            }
                        }
                    }
                }
            }
        }
    }
}
