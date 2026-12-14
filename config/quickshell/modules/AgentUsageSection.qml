import QtQuick
import qs
import qs.components

// One agent in the usage drawer: its header (plan, age, usage-page link), a
// card per limit window (meter + reset time), and the collector's notes.
Column {
    id: root

    // A UsageCollector.
    required property var agent
    // The AgentUsage pill, for its shared helpers.
    required property var usage

    signal openRequested()

    readonly property var record: agent.record
    readonly property color tint: usage.agentAccent(agent)

    function updatedText(fetchedAt: real, now: date): string {
        if (!fetchedAt) return "never measured";
        const mins = Math.floor((now - fetchedAt) / 60000);
        if (mins < 1) return "updated just now";
        if (mins < 60) return "updated " + mins + " min ago";
        return "updated " + Qt.formatDateTime(new Date(fetchedAt), "HH:mm");
    }

    spacing: 6

    DrawerHeader {
        width: parent.width
        glyph: root.agent.mark
        glyphFamily: Theme.iconFontFamily
        tint: root.tint
        title: root.agent.name
        subtitle: [root.record.plan, root.updatedText(root.record.fetchedAt, Time.now)].filter(s => s).join(" · ")

        Row {
            spacing: 8

            Spinner {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.agent.loading
                color: root.tint
            }

            ActionButton {
                width: height
                tint: root.tint
                glyph: "\u{F03CC}"   // open-in-new
                onActivated: root.openRequested()
            }
        }
    }

    Repeater {
        model: root.agent.limits

        Card {
            id: limitCard
            required property var modelData
            readonly property color tint: root.agent.dimmed ? Theme.overlay1 : root.usage.levelColor(modelData.percent)

            width: root.width
            padding: 10

            Column {
                width: parent.width
                spacing: 6

                Item {
                    width: parent.width
                    height: labelText.implicitHeight

                    Text {
                        id: labelText
                        anchors.left: parent.left
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupBodySize
                        font.weight: Font.DemiBold
                        color: Theme.text
                        textFormat: Text.PlainText
                        text: limitCard.modelData.label
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.baseline: labelText.baseline
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupBodySize
                        font.weight: Font.DemiBold
                        color: limitCard.tint
                        textFormat: Text.PlainText
                        text: root.usage.percentText(limitCard.modelData)
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Theme.meterTrack

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, limitCard.modelData.percent / 100))
                        height: parent.height
                        radius: parent.radius
                        color: limitCard.tint

                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.springDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.curveDecel
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupCaptionSize
                    color: Theme.subtext0
                    textFormat: Text.PlainText
                    text: {
                        const t = root.usage.resetText(limitCard.modelData.resetsAt, Time.now);
                        return t ? t.charAt(0).toUpperCase() + t.slice(1) : "Window reset";
                    }
                }
            }
        }
    }

    Text {
        visible: text !== ""
        width: root.width
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: Theme.subtext0
        textFormat: Text.PlainText
        text: root.record.note || ""
    }

    Text {
        visible: text !== ""
        width: root.width
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: root.agent.status === "" ? Theme.overlay1
            : root.agent.status === "paused" ? Theme.yellow : Theme.red
        textFormat: Text.PlainText
        text: root.record.detail
    }
}
