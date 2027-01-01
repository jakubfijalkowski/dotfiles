import QtQuick
import qs

// Glyph button for card rows and drawer headers; tints on hover. Borderless
// unless `outlined`, which matches ActionButton; in a header, always outlined.
Rectangle {
    id: root

    property string glyph: ""
    property color tint: Theme.subtext1
    property bool outlined: false
    signal activated()

    width: 26
    height: 26
    radius: 7
    opacity: enabled ? 1 : 0.35
    color: Theme.alpha(tint, mouse.containsMouse ? 0.16 : outlined ? 0.06 : 0)
    border.width: outlined ? 1 : 0
    border.color: Theme.alpha(tint, 0.6)

    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }

    Text {
        anchors.centerIn: parent
        font.family: Theme.mdiFontFamily
        font.pixelSize: 15
        color: root.tint
        textFormat: Text.PlainText
        text: root.glyph
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
