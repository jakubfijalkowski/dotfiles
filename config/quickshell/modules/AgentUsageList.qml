import Quickshell
import QtQuick
import qs
import qs.components

// Agent usage drawer: a section per signed-in agent, then refresh.
Column {
    id: root

    // The AgentUsage pill: its collectors and helpers.
    required property var usage

    signal refreshRequested()
    signal closeRequested()

    readonly property int listWidth: 320

    spacing: 12

    Repeater {
        // ScriptModel diffs by identity, so sections persist across polls.
        model: ScriptModel { values: root.usage.present }

        AgentUsageSection {
            required property var modelData

            width: root.listWidth
            agent: modelData
            usage: root.usage
            onOpenRequested: {
                Apps.launch(["xdg-open", modelData.usagePage]);
                root.closeRequested();
            }
        }
    }

    ActionButton {
        width: root.listWidth
        label: "Refresh"
        tint: root.usage.accent
        glyph: "\u{F0450}"   // refresh
        onActivated: root.refreshRequested()
    }
}
