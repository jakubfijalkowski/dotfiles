import QtQuick
import qs

// Sensor readings in the power drawer: glyph + name on the left, the readings on
// the right.
Item {
    id: root

    property string glyph: ""
    property string name: ""
    property color tint: Theme.text
    // [{ name, value }], the name left empty where there is nothing to tell apart.
    property var readings: []
    property string unit: ""

    // Some desktop boards report half a dozen fans, too many for one line.
    readonly property int perLine: 3
    readonly property var lines: Array.from({ length: Math.ceil(readings.length / perLine) },
        (_, i) => readings.slice(i * perLine, (i + 1) * perLine))

    width: parent.width
    height: Math.max(header.height, lineColumn.height)

    Row {
        id: header
        height: 16
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.mdiFontFamily
            font.pixelSize: 14
            color: root.tint
            text: root.glyph
            textFormat: Text.PlainText
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.popupBodySize
            color: Theme.subtext1
            text: root.name
        }
    }

    Column {
        id: lineColumn
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: root.lines

            Row {
                id: line
                required property var modelData
                anchors.right: parent.right
                spacing: 5

                Row {
                    spacing: 14

                    Repeater {
                        model: line.modelData

                        Row {
                            id: reading
                            required property var modelData
                            spacing: 5

                            Text {
                                visible: text !== ""
                                // Names can come from the hardware; the cap keeps a full line of
                                // long ones clear of the header.
                                width: Math.min(Math.ceil(implicitWidth), 42)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.popupBodySize
                                color: Theme.subtext0
                                text: reading.modelData.name
                                textFormat: Text.PlainText
                            }
                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.popupBodySize
                                font.weight: Font.DemiBold
                                color: Theme.text
                                text: reading.modelData.value
                            }
                        }
                    }
                }
                Text {
                    visible: text !== ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupBodySize
                    color: Theme.subtext0
                    text: root.unit
                }
            }
        }
    }
}
