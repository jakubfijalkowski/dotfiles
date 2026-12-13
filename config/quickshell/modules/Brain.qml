import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components

// Starts Claude Code in ~/MyBrain, in one of the modes below: the prompt opens
// the session, an empty one starts it bare.
BarPill {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/MyBrain"
    readonly property var modes: [
        { label: "Brain", glyph: "\u{F12CA}", prompt: "" },   // chat-processing-outline
        { label: "Inbox", glyph: "\u{F02FB}", prompt: "Process my inbox." },   // inbox-arrow-down
        { label: "Scan", glyph: "\u{F0437}",   // radar
          prompt: "Scan all inbound connections since the last scan and file anything that matters." },
    ]

    function launch(mode: var) {
        Apps.launch(["xdg-terminal-exec", "--dir=" + dir, "--", "claude"]
            .concat(mode.prompt ? [mode.prompt] : []));
        drawer.open = false;
    }

    accent: Theme.maroon
    highlighted: drawer.open
    text: "\u{F09D1}"   // brain
    fontFamily: Theme.mdiFontFamily
    fontPixelSize: Theme.iconFontSize
    tooltipText: drawer.open ? "" : "Claude in ~/MyBrain"

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        BrainLauncher {
            brain: root
        }
    }

    IpcHandler {
        target: "brain"
        function toggle(): void { drawer.toggle(); }
    }
}
