import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import qs
import qs.components

// Updates drawer: count header, a scrollable list of pending updates (name +
// old→new version, AUR tagged), and footer buttons to upgrade all or just the
// official repos. Fetched lazily on open, or by the header's refresh button.
Column {
    id: root

    signal opened()
    signal closeRequested()
    // A refresh asked for by hand is done, so the pill should recount.
    signal refreshed()

    readonly property int listWidth: 420
    readonly property int rowHeight: 32
    readonly property int rowSpacing: 4
    // The drawer never grows past this many rows — the rest scrolls.
    readonly property int maxRows: 10

    property bool loading: false
    property int aurCount: 0

    // Fetching hits the network, so reuse a fresh-enough result instead of
    // refetching on every open.
    readonly property int refreshTtlMs: 5 * 60 * 1000
    property double lastFetched: 0
    property bool forced: false

    ListModel { id: updatesModel }

    // checkupdates = repo diffs, yay -Qua = AUR diffs; both print
    // "name old -> new". A sentinel line separates them so AUR entries can be tagged.
    Process {
        id: listProc
        command: ["sh", "-c", "checkupdates 2>/dev/null; echo '@@AUR@@'; yay -Qua 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.populate(text)
        }
        onRunningChanged: root.loading = running
    }

    function refresh(force: bool) {
        if (listProc.running)
            return;
        if (!force && lastFetched > 0 && Date.now() - lastFetched < refreshTtlMs)
            return;
        forced = force;
        listProc.running = true;
    }

    function populate(text: string) {
        lastFetched = Date.now();
        const re = /^(\S+)\s+(\S+)\s*->\s*(\S+)/;
        const rows = [];
        let aur = false;
        for (const line of text.split("\n")) {
            const t = line.trim();
            if (t === "@@AUR@@") { aur = true; continue; }
            const m = re.exec(t);
            if (m)
                rows.push({ name: m[1], oldVer: m[2], newVer: m[3], aur: aur });
        }
        // AUR first, then alphabetical.
        rows.sort((a, b) => (b.aur - a.aur) || a.name.localeCompare(b.name));
        updatesModel.clear();
        for (const r of rows)
            updatesModel.append(r);
        root.aurCount = rows.filter(r => r.aur).length;
        if (forced)
            refreshed();
    }

    onOpened: refresh(false)

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: "\u{F303}"   // nf-linux-archlinux, as on the bar pill
        glyphFamily: Theme.iconFontFamily
        tint: Theme.yellow
        title: "Updates"
        subtitle: {
            if (updatesModel.count === 0)
                return root.loading ? "Checking…" : "Up to date";
            let s = updatesModel.count + " available";
            if (root.aurCount > 0)
                s += " · " + root.aurCount + " from AUR";
            return s;
        }

        RefreshButton {
            visible: root.lastFetched > 0
            busy: root.loading
            tint: Theme.yellow
            onActivated: root.refresh(true)
        }
    }

    // Loading placeholder (only before the first result arrives)
    Item {
        visible: root.loading && root.lastFetched === 0
        width: root.listWidth
        height: 2 * root.rowHeight

        Spinner {
            anchors.centerIn: parent
            color: Theme.yellow
        }
    }

    // Scrollable list — capped at maxRows, the rest scrolls.
    ListView {
        id: list
        readonly property bool scrollActive: contentHeight > height + 0.5
        // Gutter reserved on the right so the scrollbar sits beside the rows.
        readonly property int gutter: 14

        visible: updatesModel.count > 0
        width: root.listWidth
        height: {
            const n = Math.min(updatesModel.count, root.maxRows);
            return n * root.rowHeight + Math.max(0, n - 1) * root.rowSpacing;
        }
        clip: true
        spacing: root.rowSpacing
        model: updatesModel
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {
            id: vbar
            policy: list.scrollActive ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            width: 6
            contentItem: Rectangle {
                radius: width / 2
                color: Theme.alpha(Theme.overlay0, vbar.pressed ? 0.9 : 0.55)
            }
        }

        delegate: Rectangle {
            id: row
            required property string name
            required property string oldVer
            required property string newVer
            required property bool aur

            // Leave the gutter free for the scrollbar when it's showing.
            width: list.width - (list.scrollActive ? list.gutter : 0)
            height: root.rowHeight
            radius: Theme.cardRadius
            color: rowMouse.containsMouse ? Theme.cardHoverBg : Theme.cardBg
            border.width: 1
            border.color: Theme.cardBorder

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.InOutQuad } }

            // Name + optional AUR tag; the name elides so the tag stays visible.
            Row {
                id: nameGroup
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: versions.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    id: pkgName
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth,
                        nameGroup.width - (aurChip.visible ? aurChip.width + nameGroup.spacing : 0))
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupBodySize
                    color: Theme.text
                    elide: Text.ElideRight
                    text: row.name
                }

                Rectangle {
                    id: aurChip
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.aur
                    width: aurText.implicitWidth + 10
                    height: 16
                    radius: 4
                    color: Theme.chipBg(Theme.mauve, true)
                    border.width: 1
                    border.color: Theme.chipBorder(Theme.mauve, true)

                    Text {
                        id: aurText
                        anchors.centerIn: parent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.popupMicroSize
                        font.weight: Font.DemiBold
                        color: Theme.mauve
                        text: "AUR"
                    }
                }
            }

            Row {
                id: versions
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupCaptionSize
                    color: Theme.subtext0
                    text: row.oldVer
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupCaptionSize
                    color: Theme.overlay1
                    text: "→"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.popupCaptionSize
                    font.weight: Font.DemiBold
                    color: Theme.yellow
                    text: row.newVer
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
            }
        }
    }

    Row {
        width: root.listWidth
        spacing: 6

        ActionButton {
            width: (root.listWidth - parent.spacing) / 2
            label: "Update all"
            tint: Theme.yellow
            // nf-md-download
            glyph: "\u{F0552}"
            onActivated: {
                Apps.launch(["xdg-terminal-exec", "--", "yay", "-Syu", "--devel"]);
                root.closeRequested();
            }
        }

        ActionButton {
            width: (root.listWidth - parent.spacing) / 2
            label: "Update official"
            tint: Theme.sapphire
            // nf-md-package_variant
            glyph: "\u{F03D9}"
            onActivated: {
                Apps.launch(["xdg-terminal-exec", "--", "sudo", "pacman", "-Syu"]);
                root.closeRequested();
            }
        }
    }
}
