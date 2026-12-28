import QtQuick
import qs

// Single-line text field, as tall as ActionButton so the two pair up in a row.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder: ""
    property color tint: Theme.subtext1
    signal edited()
    signal accepted()

    height: 30
    radius: Theme.cardRadius
    color: Theme.cardBg
    border.width: 1
    border.color: input.activeFocus ? Theme.alpha(tint, 0.6) : Theme.cardBorder

    Behavior on border.color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        // Takes the keyboard whenever the drawer has it.
        focus: true
        selectByMouse: true
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupBodySize
        color: Theme.text
        selectionColor: Theme.alpha(root.tint, 0.35)
        selectedTextColor: Theme.text
        onTextEdited: root.edited()
        onAccepted: root.accepted()

        HoverHandler { cursorShape: Qt.IBeamCursor }
    }

    Text {
        visible: input.text === "" && input.preeditText === ""
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        font: input.font
        color: Theme.overlay1
        textFormat: Text.PlainText
        text: root.placeholder
    }
}
