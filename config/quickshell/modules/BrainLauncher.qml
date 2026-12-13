import QtQuick
import qs
import qs.components

// Brain drawer: a card per mode, showing the prompt it opens with; a click
// starts that session in a terminal.
Column {
    id: root

    // The Brain pill: its modes and launch().
    required property var brain

    readonly property int listWidth: 340
    readonly property color accent: brain.accent

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: "\u{F09D1}"   // brain
        tint: root.accent
        title: "Brain"
        subtitle: "Claude Code in ~/MyBrain"
    }

    Repeater {
        model: root.brain.modes

        // Card insets its children, so the click area lives beside it.
        Item {
            id: modeCard
            required property var modelData
            readonly property bool hovered: cardMouse.containsMouse

            width: root.listWidth
            height: card.height

            Card {
                id: card
                width: parent.width
                padding: 10
                color: modeCard.hovered ? Theme.cardHoverBg : Theme.cardBg
                border.color: modeCard.hovered ? Theme.alpha(root.accent, 0.6) : Theme.cardBorder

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
                        color: Theme.chipBg(root.accent, true)
                        border.width: 1
                        border.color: Theme.chipBorder(root.accent, true)

                        Text {
                            anchors.centerIn: parent
                            font.family: Theme.mdiFontFamily
                            font.pixelSize: 15
                            color: root.accent
                            textFormat: Text.PlainText
                            text: modeCard.modelData.glyph
                        }
                    }

                    Column {
                        id: info
                        anchors.left: badge.right
                        anchors.leftMargin: 10
                        anchors.right: chevron.left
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
                            text: modeCard.modelData.label
                        }

                        Text {
                            readonly property string prompt: modeCard.modelData.prompt
                            width: parent.width
                            wrapMode: Text.WordWrap
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.popupCaptionSize
                            font.italic: prompt !== ""
                            color: Theme.subtext0
                            textFormat: Text.PlainText
                            text: prompt ? "“" + prompt + "”" : "Interactive session"
                        }
                    }

                    Text {
                        id: chevron
                        anchors.right: parent.right
                        anchors.rightMargin: modeCard.hovered ? 0 : 4
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Theme.mdiFontFamily
                        font.pixelSize: 16
                        color: modeCard.hovered ? root.accent : Theme.overlay1
                        textFormat: Text.PlainText
                        text: "\u{F0142}"   // chevron-right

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
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.brain.launch(modeCard.modelData)
            }
        }
    }
}
