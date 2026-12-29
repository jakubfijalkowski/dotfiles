import Quickshell
import QtQuick
import qs
import qs.components

// Mode drawer: pick Quiet or Focus and, in Focus, the windows to show; below,
// the recent notifications, missed ones included.
Column {
    id: root

    // The entries of the pill's `modes`, and the active one.
    required property var modes
    required property var current

    // True while the drawer is open.
    required property bool active

    readonly property int listWidth: 340

    signal picked(string name)
    signal addRequested()
    signal closeRequested()

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: root.current.glyph
        tint: root.current.accent
        active: root.current.name !== "off"
        title: root.current.label
        subtitle: {
            const n = FocusMode.windows.length;
            switch (root.current.name) {
            case "focus": return n === 1 ? "1 window visible" : n + " windows visible";
            case "quiet": return "Missed ones are listed below";
            default: return "Pick a mode to cut distractions";
            }
        }
    }

    Repeater {
        model: root.modes.filter(m => m.name !== "off")

        ActionCard {
            required property var modelData

            width: root.listWidth
            accent: modelData.accent
            choice: true
            active: modelData.name === root.current.name
            glyph: modelData.glyph
            label: modelData.label
            detail: modelData.detail
            onActivated: root.picked(modelData.name)
        }
    }

    SectionLabel {
        visible: FocusMode.focused
        topPadding: 4
        text: "Visible windows"
    }

    Card {
        visible: FocusMode.focused
        width: root.listWidth
        padding: 10
        verticalPadding: 6

        Column {
            width: parent.width
            spacing: 2

            Repeater {
                // Matched by identity, so hover survives the other rows changing.
                model: ScriptModel { values: FocusMode.windows }

                Item {
                    id: row
                    required property var modelData

                    width: parent.width
                    height: hideButton.height

                    Image {
                        id: icon
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 17
                        height: 17
                        source: Icons.resolve(row.modelData.lastIpcObject?.class, "application-x-executable")
                        sourceSize.width: 2 * width
                        sourceSize.height: 2 * height
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }

                    Text {
                        anchors.left: icon.right
                        anchors.leftMargin: 9
                        anchors.right: hideButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupBodySize
                        color: Theme.text
                        textFormat: Text.PlainText
                        text: row.modelData.title
                    }

                    IconButton {
                        id: hideButton
                        anchors.right: parent.right
                        glyph: "\u{F0156}"   // close
                        onActivated: FocusMode.hide(row.modelData)
                    }
                }
            }
        }
    }

    ActionButton {
        visible: FocusMode.focused
        width: root.listWidth
        label: "Add window"
        tint: root.current.accent
        glyph: "\u{F0415}"   // plus
        onActivated: root.addRequested()
    }

    RecentNotifications {
        width: root.listWidth
        topPadding: 4
        active: root.active
        onCloseRequested: root.closeRequested()
    }
}
