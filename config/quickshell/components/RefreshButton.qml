import QtQuick
import qs

// Refresh button for a drawer header. While busy a spinner takes its place at
// the same size, so the header doesn't shift.
Item {
    id: root

    property bool busy: false
    property color tint: Theme.subtext1
    signal activated()

    implicitWidth: button.width
    implicitHeight: button.height

    IconButton {
        id: button
        visible: !root.busy
        glyph: "\u{F0450}"   // refresh
        tint: root.tint
        onActivated: root.activated()
    }

    Spinner {
        anchors.centerIn: parent
        visible: root.busy
        color: root.tint
    }
}
