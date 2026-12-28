import Quickshell.Services.UPower
import QtQuick
import qs
import qs.components

// Power profile drawer: pick one of the profiles.
Column {
    id: root

    // The entries of BatteryModule's `profiles`, and the active one.
    required property var profiles
    required property var current

    readonly property int listWidth: 280

    signal picked(var profile)

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: root.current.glyph
        tint: root.current.accent
        title: "Power profile"
        subtitle: {
            switch (PowerProfiles.degradationReason) {
            case PerformanceDegradationReason.LapDetected: return "Slowed down: on a lap";
            case PerformanceDegradationReason.HighTemperature: return "Slowed down: too hot";
            default: return root.current.label;
            }
        }
    }

    Repeater {
        model: root.profiles

        ActionCard {
            required property var modelData

            width: root.listWidth
            accent: modelData.accent
            choice: true
            active: modelData.profile === root.current.profile
            glyph: modelData.glyph
            label: modelData.label
            detail: modelData.detail
            onActivated: root.picked(modelData.profile)
        }
    }
}
