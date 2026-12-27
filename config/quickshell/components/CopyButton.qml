import Quickshell
import QtQuick
import qs

// Copies `value` to the clipboard, ticking briefly to confirm.
IconButton {
    id: root

    required property string value

    glyph: ticked.running ? "\u{F012C}" : "\u{F018F}"   // check / content-copy
    onActivated: {
        Quickshell.execDetached(["wl-copy", "--", value]);
        ticked.restart();
    }

    Timer {
        id: ticked
        interval: 1500
    }
}
