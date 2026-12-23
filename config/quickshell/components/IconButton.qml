import QtQuick
import qs

// Borderless glyph button for card rows and drawer headers; tints on hover.
Rectangle {
    id: root

    property string glyph: ""
    property color tint: Theme.subtext1
    signal activated()

    width: 26
    height: 26
    radius: 7
    color: mouse.containsMouse ? Theme.alpha(tint, 0.16) : "transparent"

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
