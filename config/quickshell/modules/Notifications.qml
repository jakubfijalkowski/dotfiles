import Quickshell.Io
import QtQuick
import qs
import qs.components

// Notification / focus mode pill. Left click opens the mode menu (or:
// qs ipc call focus toggle), right click turns the mode off.
BarPill {
    id: root

    readonly property var modes: [
        {
            name: "off",
            label: "Notifications on",
            glyph: "\u{F009C}",   // bell-outline
            accent: Theme.overlay2
        },
        {
            name: "quiet",
            label: "Quiet",
            detail: "Notifications off",
            glyph: "\u{F0A91}",   // bell-off-outline
            accent: Theme.peach
        },
        {
            name: "focus",
            label: "Focus",
            detail: "Only picked windows, no notifications",
            glyph: "\u{F05DD}",   // bullseye
            accent: Theme.mauve
        }
    ]
    readonly property var current: modes.find(m => m.name === FocusMode.mode)

    contentWidth: content.implicitWidth
    accent: current.accent
    neutral: !drawer.open && current.name === "off"
    highlighted: drawer.open
    tooltipText: drawer.open ? ""
        : current.name === "off" ? current.label
        : current.label + ": " + current.detail.toLowerCase() + "\nRight-click to turn off"

    function pick(name: string): void {
        drawer.open = false;
        // Picking the active mode again turns it off.
        if (name === current.name) FocusMode.off();
        else if (name === "quiet") FocusMode.quiet();
        else FocusMode.pick();
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
        else if (mouse.button === Qt.RightButton)
            FocusMode.off();
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.mdiFontFamily
            font.pixelSize: Theme.iconFontSize
            color: root.fg
            textFormat: Text.PlainText
            text: root.current.glyph
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: FocusMode.focused
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: root.fg
            textFormat: Text.PlainText
            text: FocusMode.windows.length
        }
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent
        // The toasts stack where this drops down; hide them while it's out.
        onShownChanged: Notifs.hold(drawer, shown)

        FocusMenu {
            modes: root.modes
            current: root.current
            active: drawer.open
            onPicked: name => root.pick(name)
            onAddRequested: {
                drawer.open = false;
                FocusMode.pick();
            }
            onCloseRequested: drawer.open = false
        }
    }

    IpcHandler {
        target: "focus"
        function toggle(): void { drawer.toggle(); }
        function off(): void { FocusMode.off(); }
        function quiet(): void { FocusMode.quiet(); }
        // Starts focus mode; while it's on, shows or hides one more window.
        function focus(): void { FocusMode.pick(); }
    }
}
