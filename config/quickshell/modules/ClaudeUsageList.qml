import Quickshell
import QtQuick
import qs
import qs.components

// Claude usage drawer: a card per limit window (meter + reset time), the
// collector's status line, and refresh / usage-page actions.
Column {
    id: root

    // The ClaudeUsage pill: its record, settled limits and helpers.
    required property var usage

    signal refreshRequested()
    signal closeRequested()

    readonly property int listWidth: 320
    readonly property var record: usage.record

    function updatedText(fetchedAt: real, now: date): string {
        if (!fetchedAt) return "never measured";
        const mins = Math.floor((now - fetchedAt) / 60000);
        if (mins < 1) return "updated just now";
        if (mins < 60) return "updated " + mins + " min ago";
        return "updated " + Qt.formatDateTime(new Date(fetchedAt), "HH:mm");
    }

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: "\u{F167A}"   // robot-outline
        tint: root.usage.accent
        title: "Claude"
        subtitle: !root.record ? "Checking…"
            : [root.record.plan, root.updatedText(root.record.fetchedAt, Time.now)].filter(s => s).join(" · ")

        Spinner {
            visible: root.usage.loading
            color: root.usage.accent
        }
    }

    Repeater {
        model: root.usage.limits

        Card {
            id: limitCard
            required property var modelData
            readonly property color tint: root.usage.dimmed ? Theme.overlay1 : root.usage.levelColor(modelData.percent)

            width: root.listWidth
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
        width: root.listWidth
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: root.usage.status === "" ? Theme.overlay1
            : root.usage.status === "paused" ? Theme.yellow : Theme.red
        textFormat: Text.PlainText
        text: root.record ? root.record.detail : ""
    }

    Row {
        width: root.listWidth
        spacing: 6

        ActionButton {
            width: (root.listWidth - parent.spacing) / 2
            label: "Refresh"
            tint: root.usage.accent
            glyph: "\u{F0450}"   // refresh
            onActivated: root.refreshRequested()
        }

        ActionButton {
            width: (root.listWidth - parent.spacing) / 2
            label: "Usage page"
            tint: root.usage.accent
            glyph: "\u{F03CC}"   // open-in-new
            onActivated: {
                Apps.launch(["xdg-open", "https://claude.ai/settings/usage"]);
                root.closeRequested();
            }
        }
    }
}
