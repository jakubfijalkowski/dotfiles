import QtQuick
import qs

// Tailscale's dot-grid logo, which neither icon font carries. Its "T" lights
// up while connected.
Grid {
    id: root

    property color color: Theme.text
    property bool lit: true
    property real dotSize: 4

    columns: 3
    spacing: dotSize / 2

    Repeater {
        model: 9

        Rectangle {
            required property int index

            width: root.dotSize
            height: root.dotSize
            radius: root.dotSize / 2
            color: root.color
            opacity: root.lit && [3, 4, 5, 7].includes(index) ? 1 : 0.35

            Behavior on opacity { NumberAnimation { duration: Theme.stateDuration; easing.type: Easing.InOutQuad } }
        }
    }
}
