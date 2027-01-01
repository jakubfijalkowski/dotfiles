import QtQuick
import qs
import qs.components

// Brain drawer: a card per mode, showing the prompt it opens with; a click
// starts that session in a terminal. Then a field to start a new work task,
// and a card per active one, with buttons for its session and its folder. The
// header buttons open a vault in Obsidian and sync them all in place.
Column {
    id: root

    // The Brain pill: its modes and tasks, launch(), createTask(), openTask(),
    // browseTask(), its vaults, openVault() and sync().
    required property var brain

    readonly property int listWidth: 340
    readonly property color accent: brain.accent

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: "\u{F09D1}"   // brain
        tint: root.accent
        title: "Brain"
        subtitle: root.brain.syncing ? "Syncing the vaults…" : "Claude Code in ~/MyBrain"

        Repeater {
            model: root.brain.vaults

            IconButton {
                required property var modelData

                outlined: true
                tint: root.accent
                glyph: modelData.glyph
                onActivated: root.brain.openVault(modelData.name)
            }
        }

        RefreshButton {
            busy: root.brain.syncing
            tint: root.accent
            onActivated: root.brain.sync()
        }
    }

    Text {
        visible: root.brain.syncError !== ""
        width: root.listWidth
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: Theme.reallyRed
        textFormat: Text.PlainText
        text: root.brain.syncError
    }

    Repeater {
        model: root.brain.modes

        ActionCard {
            required property var modelData

            width: root.listWidth
            accent: root.accent
            glyph: modelData.glyph
            label: modelData.label
            detail: modelData.prompt ? "“" + modelData.prompt + "”" : "Interactive session"
            detailItalic: modelData.prompt !== ""
            onActivated: root.brain.launch(modelData)
        }
    }

    SectionLabel {
        topPadding: 6
        text: "Active work"
    }

    Row {
        spacing: root.spacing

        TextBox {
            id: newTask
            width: root.listWidth - startButton.width - parent.spacing
            tint: root.accent
            placeholder: "New task…"
            onEdited: root.brain.createError = ""
            onAccepted: root.brain.createTask(text)

            Connections {
                target: root.brain
                function onTaskCreated() { newTask.text = ""; }
            }
        }

        ActionButton {
            id: startButton
            width: 84
            enabled: newTask.text.trim() !== "" && !root.brain.creating
            tint: root.accent
            glyph: "\u{F040A}"   // play
            label: root.brain.creating ? "Starting…" : "Start"
            onActivated: root.brain.createTask(newTask.text)
        }
    }

    Text {
        visible: root.brain.createError !== ""
        width: root.listWidth
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: Theme.reallyRed
        textFormat: Text.PlainText
        text: root.brain.createError
    }

    Repeater {
        model: root.brain.tasks

        ActionCard {
            required property string modelData

            width: root.listWidth
            accent: root.accent
            glyph: "\u{F0814}"   // briefcase-outline
            label: modelData

            IconButton {
                glyph: "\u{F0DCF}"   // folder-open-outline
                outlined: true
                onActivated: root.brain.browseTask(modelData)
            }
            IconButton {
                glyph: "\u{F167A}"   // robot-outline
                tint: root.accent
                outlined: true
                onActivated: root.brain.openTask(modelData)
            }
        }
    }

    Text {
        visible: root.brain.tasksFailed
        width: root.listWidth
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: Theme.overlay1
        textFormat: Text.PlainText
        text: "Couldn't list the work tasks"
    }
}
