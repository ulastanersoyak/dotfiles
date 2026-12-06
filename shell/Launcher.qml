import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

// One search box, three lists:
//   apps       installed programs (Shift+Enter starts one on the NVIDIA card)
//   clipboard  clipboard history; Enter copies the entry again
//   keys       the keyboard shortcuts that carry a description
PanelWindow {
    id: win

    readonly property string mode: Ui.launcher
    readonly property bool open: mode !== ""
    readonly property int maxRows: 9

    property string query: ""
    property var clips: []
    property var binds: []

    screen: Ui.screen
    visible: open
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 580
    implicitHeight: box.implicitHeight
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "merc-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [win]
        active: win.open
        onCleared: Ui.close()
    }

    onOpenChanged: {
        if (!open) return;
        query = Ui.launcherQuery;
        input.text = query;
        list.currentIndex = 0;
        input.forceActiveFocus();
        if (mode === "clipboard") clipQuery.running = true;
        if (mode === "keys") bindQuery.running = true;
    }
    onModeChanged: list.currentIndex = 0

    // ------------------------------------------------------------- sources
    Process {
        id: clipQuery
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                var lines = text.split("\n");
                for (var i = 0; i < lines.length && out.length < 300; i++) {
                    var tab = lines[i].indexOf("\t");
                    if (tab < 0) continue;
                    out.push({ title: lines[i].slice(tab + 1).trim(), detail: "", raw: lines[i] });
                }
                win.clips = out;
            }
        }
    }

    Process {
        id: bindQuery
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = [];
                try {
                    var all = JSON.parse(text);
                    for (var i = 0; i < all.length; i++) {
                        var b = all[i];
                        if (!b.has_description || !b.description) continue;
                        var keys = [];
                        if (b.modmask & 64) keys.push("super");
                        if (b.modmask & 4) keys.push("ctrl");
                        if (b.modmask & 8) keys.push("alt");
                        if (b.modmask & 1) keys.push("shift");
                        keys.push(String(b.key).toLowerCase());
                        out.push({ title: b.description, detail: keys.join(" + ") });
                    }
                } catch (e) {}
                win.binds = out;
            }
        }
    }

    readonly property var apps: {
        var all = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        var out = [];
        for (var i = 0; i < all.length; i++) {
            var a = all[i];
            if (!a || a.noDisplay || !a.name) continue;
            out.push({ title: a.name, detail: a.genericName || "", extra: (a.keywords || []).join(" ") + " " + (a.comment || ""), entry: a });
        }
        out.sort(function (x, y) { return x.title.toLowerCase().localeCompare(y.title.toLowerCase()); });
        return out;
    }

    // ------------------------------------------------------------ filtering
    // Best matches first: the title starts with the query, then a word in
    // the title does, then the title contains it, then anything else does.
    function rank(item, q) {
        var title = item.title.toLowerCase();
        if (title.indexOf(q) === 0) return 0;
        if (title.indexOf(" " + q) >= 0) return 1;
        if (title.indexOf(q) >= 0) return 2;
        var rest = ((item.detail || "") + " " + (item.extra || "")).toLowerCase();
        return rest.indexOf(q) >= 0 ? 3 : -1;
    }

    readonly property var results: {
        var source = mode === "apps" ? apps : mode === "clipboard" ? clips : mode === "keys" ? binds : [];
        var q = query.trim().toLowerCase();
        if (q === "") return source;
        var hits = [];
        for (var i = 0; i < source.length; i++) {
            var r = rank(source[i], q);
            if (r >= 0) hits.push({ r: r, i: i, item: source[i] });
        }
        hits.sort(function (a, b) { return a.r !== b.r ? a.r - b.r : a.i - b.i; });
        return hits.map(function (h) { return h.item; });
    }

    function activate(index, onNvidia) {
        var item = results[index];
        if (!item) return;
        if (mode === "apps") {
            if (onNvidia) Quickshell.execDetached(["prime-run"].concat(item.entry.command));
            else item.entry.execute();
        } else if (mode === "clipboard") {
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", item.raw]);
        }
        Ui.close();
    }

    // ----------------------------------------------------------------- view
    Rectangle {
        id: box
        width: parent.width
        implicitHeight: content.implicitHeight + 2 * Theme.pad
        height: implicitHeight
        color: Theme.bg
        border.width: 1
        border.color: Theme.bright
        radius: Theme.radius

        Column {
            id: content
            x: Theme.pad
            y: Theme.pad
            width: parent.width - 2 * Theme.pad

            Item {
                width: parent.width
                height: Theme.rowHeight + 4

                Label {
                    id: prompt
                    x: 8
                    height: parent.height
                    text: win.mode === "apps" ? "run" : win.mode === "clipboard" ? "clip" : "keys"
                    color: Theme.muted
                }

                TextInput {
                    id: input
                    anchors.left: prompt.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.bright
                    selectionColor: Theme.slate
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    clip: true
                    focus: true
                    onTextChanged: { win.query = text; list.currentIndex = 0; }

                    Keys.onEscapePressed: Ui.close()
                    Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
                    Keys.onDownPressed: list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            win.activate(list.currentIndex, (event.modifiers & Qt.ShiftModifier) !== 0);
                            event.accepted = true;
                        }
                    }
                }
            }

            Rule {}

            ListView {
                id: list
                width: parent.width
                height: Math.min(count, win.maxRows) * Theme.rowHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: win.results

                delegate: Entry {
                    required property var modelData
                    required property int index
                    width: list.width
                    text: modelData.title
                    detail: modelData.detail || ""
                    highlighted: ListView.isCurrentItem
                    onClicked: win.activate(index, false)
                }
            }

            Note {
                visible: list.count === 0
                text: win.mode === "clipboard" && win.clips.length === 0 ? "the clipboard history is empty." : "no matches."
            }

            Rule {}

            Note {
                bottomPadding: 0
                text: win.mode === "apps" ? "enter  open      shift+enter  open on nvidia      esc  close"
                    : win.mode === "clipboard" ? "enter  copy again      esc  close"
                    : "esc  close"
            }
        }
    }
}
