import QtQuick
import qs

// One row in a drawer: badge, label, optional detail. Clicking it activates
// it, unless it's given buttons as children: then only those act.
// Card insets its children, so the click area lives beside it.
Item {
    id: root

    required property color accent
    required property string glyph
    // Greys the badge, e.g. for a device that is offline.
    property bool active: true
    // One of several to pick from: the active one is ticked, none has a chevron.
    property bool choice: false
    required property string label
    property string detail: ""
    property bool detailItalic: false
    default property alias actions: actionRow.data
    readonly property bool clickable: actionRow.children.length === 0
    readonly property bool hovered: cardMouse.containsMouse
    signal activated()

    height: card.height

    Card {
        id: card
        width: parent.width
        padding: 10
        color: root.hovered ? Theme.cardHoverBg : Theme.cardBg
        border.color: root.hovered ? Theme.alpha(root.accent, 0.6) : Theme.cardBorder

        Behavior on border.color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }

        Item {
            width: parent.width
            height: Math.max(badge.height, info.implicitHeight)

            Rectangle {
                id: badge
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                radius: 9
                color: Theme.chipBg(root.accent, root.active)
                border.width: 1
                border.color: Theme.chipBorder(root.accent, root.active)

                Text {
                    anchors.centerIn: parent
                    font.family: Theme.mdiFontFamily
                    font.pixelSize: 15
                    color: Theme.chipFg(root.accent, root.active)
                    textFormat: Text.PlainText
                    text: root.glyph
                }
            }

            Column {
                id: info
                anchors.left: badge.right
                anchors.leftMargin: 10
                anchors.right: root.clickable ? chevron.left : actionRow.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupBodySize
                    font.weight: Font.DemiBold
                    color: Theme.text
                    textFormat: Text.PlainText
                    text: root.label
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.WordWrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupCaptionSize
                    font.italic: root.detailItalic
                    color: Theme.subtext0
                    textFormat: Text.PlainText
                    text: root.detail
                }
            }

            Row {
                id: actionRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
            }

            Text {
                id: chevron
                visible: root.clickable
                anchors.right: parent.right
                anchors.rightMargin: root.hovered ? 0 : 4
                anchors.verticalCenter: parent.verticalCenter
                font.family: Theme.mdiFontFamily
                font.pixelSize: 16
                color: root.hovered || root.choice ? root.accent : Theme.overlay1
                textFormat: Text.PlainText
                text: !root.choice ? "\u{F0142}"   // chevron-right
                    : root.active ? "\u{F012C}" : ""   // check

                Behavior on anchors.rightMargin {
                    NumberAnimation {
                        duration: Theme.springDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.curveSpring
                    }
                }
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }
            }
        }
    }

    MouseArea {
        id: cardMouse
        visible: root.clickable
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
