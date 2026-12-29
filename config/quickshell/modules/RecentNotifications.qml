import Quickshell
import QtQuick
import qs
import qs.components

// Page through the recent-notification ring with ‹ ›, one card at a time.
Column {
    id: root

    // True while the drawer is open; each opening starts at the newest.
    required property bool active
    signal closeRequested()

    property int notifIndex: 0
    onActiveChanged: if (active) notifIndex = 0

    spacing: 8

    // A new arrival shifts every index; jump back to it rather than let the
    // card swap to a different notification under the cursor.
    Connections {
        target: Notifs
        function onReceivedChanged() { root.notifIndex = 0; }
    }
    readonly property int notifCount: Notifs.historyModel.count
    readonly property var current: {
        Notifs.received;   // re-evaluate when a new notification arrives
        if (notifIndex < 0 || notifIndex >= Notifs.historyModel.count)
            return null;
        return Notifs.historyModel.get(notifIndex);
    }

    function fmtAgo(epochSec: double): string {
        const s = Math.floor(Time.now.getTime() / 1000) - epochSec;
        if (s < 60) return "just now";
        const m = Math.floor(s / 60);
        if (m < 60) return m + "m ago";
        const h = Math.floor(m / 60);
        if (h < 24) return h + "h ago";
        return Math.floor(h / 24) + "d ago";
    }

    // Clicking a history card brings up the app that sent it — its window if
    // one is open, else a fresh launch (the notification's own actions are
    // gone once it stops being tracked).
    function openCurrentNotif() {
        const n = root.current;
        if (n && !Apps.focus([n.desktopEntry, n.appName])) {
            const key = n.desktopEntry || n.appName || "";
            const entry = key ? DesktopEntries.heuristicLookup(key) : null;
            if (entry)
                Apps.launchEntry(entry);
        }
        root.closeRequested();
    }

    component PagerArrow: Rectangle {
        property string glyph: ""
        property bool enabled: true
        signal activated()

        width: 24
        height: 24
        radius: 12
        opacity: enabled ? 1 : 0.3
        color: arrowMouse.containsMouse && enabled ? Theme.cardHoverBg : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }

        Text {
            anchors.centerIn: parent
            font.family: Theme.mdiFontFamily
            font.pixelSize: 18
            color: Theme.subtext1
            text: glyph
            textFormat: Text.PlainText
        }

        MouseArea {
            id: arrowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (parent.enabled) parent.activated()
        }
    }

    Item {
        width: parent.width
        height: 14

        SectionLabel {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Recent"
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.notifCount > 0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.popupMicroSize
            color: Theme.overlay1
            text: (root.notifIndex + 1) + " / " + root.notifCount
        }
    }

    Card {
        id: notifCard
        readonly property var notif: root.current
        width: root.width
        // Lift on hover so it reads as clickable (opens the sending app).
        color: notif && notifClick.containsMouse ? Theme.cardHoverBg : Theme.cardBg

        Item {
            width: parent.width
            // Fixed body height so paging doesn't resize the drawer per card.
            height: 66

            // Click anywhere but the pager arrows to open the app.
            MouseArea {
                id: notifClick
                anchors.fill: parent
                enabled: notifCard.notif !== null
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openCurrentNotif()
            }

            // Empty state
            Text {
                anchors.centerIn: parent
                visible: notifCard.notif === null
                font.family: Theme.fontFamily
                font.pixelSize: Theme.popupBodySize
                color: Theme.overlay1
                text: "No recent notifications"
            }

            Row {
                id: notifRow
                anchors.fill: parent
                visible: notifCard.notif !== null
                spacing: 11

                readonly property var n: notifCard.notif
                readonly property color urgencyAccent:
                    n ? Theme.notifAccent(n.urgency) : Theme.mauve

                PagerArrow {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "\u{F0141}"   // chevron-left → older
                    enabled: root.notifIndex < root.notifCount - 1
                    onActivated: root.notifIndex++
                }

                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34

                    Image {
                        id: notifIcon
                        anchors.fill: parent
                        source: notifRow.n ? notifRow.n.iconSource : ""
                        sourceSize.width: 68
                        sourceSize.height: 68
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: notifIcon.status !== Image.Ready
                        font.family: Theme.mdiFontFamily
                        font.pixelSize: 26
                        color: notifRow.urgencyAccent
                        text: "\u{F009A}"    // bell
                        textFormat: Text.PlainText
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: notifRow.width - 2 * 24 - 34 - 3 * notifRow.spacing
                    spacing: 2

                    Row {
                        width: parent.width
                        spacing: 6

                        Text {
                            width: Math.min(implicitWidth, parent.width - agoLabel.width - parent.spacing)
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.popupCaptionSize
                            font.weight: Font.Medium
                            color: notifRow.urgencyAccent
                            text: notifRow.n ? notifRow.n.appName : ""
                            textFormat: Text.PlainText
                        }
                        Text {
                            id: agoLabel
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.popupMicroSize
                            color: Theme.overlay1
                            text: notifRow.n ? "· " + root.fmtAgo(notifRow.n.time) : ""
                        }
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupBodySize
                        font.weight: Font.DemiBold
                        color: Theme.text
                        text: notifRow.n ? notifRow.n.summary : ""
                        textFormat: Text.PlainText
                    }
                    Text {
                        width: parent.width
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupCaptionSize
                        color: Theme.subtext0
                        text: notifRow.n ? notifRow.n.body : ""
                        textFormat: Text.PlainText
                    }
                }

                PagerArrow {
                    anchors.verticalCenter: parent.verticalCenter
                    glyph: "\u{F0142}"   // chevron-right → newer
                    enabled: root.notifIndex > 0
                    onActivated: root.notifIndex--
                }
            }
        }
    }
}
