import QtQuick

// A line or two of explanation inside a panel.
Label {
    width: parent ? parent.width - 16 : 200
    x: 8
    wrapMode: Text.WordWrap
    color: Theme.muted
    font.pixelSize: Theme.fontSize - 1
    topPadding: 4
    bottomPadding: 6
    verticalAlignment: Text.AlignTop
}
