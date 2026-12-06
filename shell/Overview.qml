import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Every open window as a live thumbnail, on the focused screen.
// Arrows or Tab move, Enter or a click goes to the window, Escape closes.
PanelWindow {
    id: win

    readonly property bool open: Ui.overview
    property var windows: []
    property int current: 0

    // Grid shape: as square as the number of windows allows.
    readonly property int count: windows.length
    readonly property int columns: Math.max(1, Math.ceil(Math.sqrt(count * 1.6)))
    readonly property int rows: Math.max(1, Math.ceil(count / columns))
    readonly property int gap: 22
    readonly property real cellW: Math.min(520, (width - 160 - (columns - 1) * gap) / columns)
    readonly property real cellH: Math.min(cellW * 0.66, (height - 200 - (rows - 1) * gap) / rows)

    screen: Ui.screen
    visible: open
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.88)

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "merc-overview"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function collect() {
        Hyprland.refreshToplevels();
        var all = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var t = all[i];
            if (!t || !t.wayland) continue;
            out.push(t);
        }
        // By workspace, hidden ("special") ones last.
        function order(t) {
            var id = t.workspace ? t.workspace.id : 9999;
            return id < 0 ? 5000 - id : id;
        }
        out.sort(function (a, b) { return order(a) - order(b); });
        windows = out;
        current = 0;
        for (var j = 0; j < out.length; j++)
            if (out[j].activated) current = j;
    }

    function go(index) {
        var t = windows[index];
        Ui.overview = false;
        if (!t) return;
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + t.address + "\" })");
    }

    function move(dx, dy) {
        if (count === 0) return;
        var next = current + dx + dy * columns;
        if (dy !== 0 && (next < 0 || next >= count)) return;
        current = (next + count) % count;
    }

    onOpenChanged: if (open) { collect(); keys.forceActiveFocus(); }

    Item {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Ui.overview = false
        Keys.onReturnPressed: win.go(win.current)
        Keys.onEnterPressed: win.go(win.current)
        Keys.onLeftPressed: win.move(-1, 0)
        Keys.onRightPressed: win.move(1, 0)
        Keys.onUpPressed: win.move(0, -1)
        Keys.onDownPressed: win.move(0, 1)
        Keys.onTabPressed: win.move(1, 0)
        Keys.onBacktabPressed: win.move(-1, 0)

        // A click on the empty part closes.
        MouseArea { anchors.fill: parent; onClicked: Ui.overview = false }

        Label {
            visible: win.count === 0
            anchors.centerIn: parent
            text: "no windows open"
            color: Theme.muted
        }

        Grid {
            anchors.centerIn: parent
            columns: win.columns
            spacing: win.gap

            Repeater {
                model: win.windows

                Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool selected: index === win.current
                    readonly property string place: {
                        var w = modelData.workspace;
                        if (!w) return "";
                        return w.id < 0 ? "hidden" : String(w.id);
                    }

                    width: win.cellW
                    height: win.cellH + 26

                    Rectangle {
                        id: frame
                        width: parent.width
                        height: win.cellH
                        color: Theme.bgAlt
                        radius: Theme.radius
                        border.width: 1
                        border.color: card.selected ? Theme.bright : Theme.subtle

                        // The window keeps its own shape inside the tile.
                        ScreencopyView {
                            readonly property var size: (card.modelData.lastIpcObject || {}).size || [16, 10]
                            readonly property real fit: Math.min((frame.width - 2) / Math.max(1, size[0]),
                                                                 (frame.height - 2) / Math.max(1, size[1]))
                            anchors.centerIn: parent
                            width: Math.round(size[0] * fit)
                            height: Math.round(size[1] * fit)
                            captureSource: win.open ? card.modelData.wayland : null
                            live: win.open
                            paintCursor: false
                            smooth: true
                        }
                    }

                    Row {
                        anchors.top: frame.bottom
                        anchors.topMargin: 6
                        width: parent.width
                        spacing: 8

                        Label {
                            id: number
                            text: card.place
                            color: card.selected ? Theme.bright : Theme.muted
                        }
                        Label {
                            width: parent.width - number.width - 8
                            elide: Text.ElideRight
                            text: card.modelData.title || ""
                            color: card.selected ? Theme.bright : Theme.fg
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: win.current = card.index
                        onClicked: win.go(card.index)
                    }
                }
            }
        }
    }
}
