import QtQuick
import qs

// Refresh button for a drawer header; its glyph turns into a spinner while busy.
IconButton {
    id: root

    property bool busy: false

    outlined: true
    glyph: busy ? "" : "\u{F0450}"   // refresh

    Spinner {
        anchors.centerIn: parent
        visible: root.busy
        color: root.tint
    }
}
