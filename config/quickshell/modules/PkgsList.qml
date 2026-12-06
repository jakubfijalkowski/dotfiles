import Quickshell
import QtQuick
import qs
import qs.components

// Custom-packages drawer: a card per package in ~/.dotfiles/pkgs, the ones
// needing a hand first. Clicking one acts on it in a terminal: a fork the AUR
// moved past (or dropped) opens Claude on /pkgs-sync, an unbuilt edit runs
// `pkgs build`, someone else's build installed over ours runs `pkgs install`.
Column {
    id: root

    // [{ name, kind, status, src, repo, installed, ours, base, aur }]
    property var packages: []
    property string error: ""
    property bool loading: false
    property string summary: ""

    signal closeRequested()

    readonly property int listWidth: 400
    readonly property string home: Quickshell.env("HOME")
    readonly property var rank: ({ behind: 0, gone: 0, unbuilt: 1, stock: 2, unknown: 3, ok: 4 })
    readonly property var sorted: [...packages].sort((a, b) =>
        (rank[a.status] - rank[b.status]) || a.name.localeCompare(b.name))
    readonly property int syncCount: packages.filter(p => p.status === "behind" || p.status === "gone").length
    readonly property int buildCount: packages.filter(p => p.status === "unbuilt").length

    // The skill is a project skill, so Claude must start in the dotfiles.
    function sync(name: string) {
        Apps.launch(["xdg-terminal-exec", "--dir=" + home + "/.dotfiles", "--",
            "claude", ("/pkgs-sync " + name).trim()]);
        closeRequested();
    }

    // Both need a YubiKey touch; --hold keeps the outcome on screen.
    function run(args: var) {
        Apps.launch(["xdg-terminal-exec", "--hold", "--", home + "/.local/bin/pkgs", ...args]);
        closeRequested();
    }

    function act(p: var) {
        if (p.status === "behind" || p.status === "gone") sync(p.name);
        else if (p.status === "unbuilt") run(["build", p.name]);
        else if (p.status === "stock") run(["install", p.name]);
    }

    function actionable(p: var): bool {
        return ["behind", "gone", "unbuilt", "stock"].includes(p.status);
    }

    function tint(p: var): color {
        switch (p.status) {
        case "behind": case "gone": return Theme.pink;
        case "unbuilt": return Theme.yellow;
        case "stock": return Theme.peach;
        }
        return Theme.subtext0;
    }

    function glyph(p: var): string {
        switch (p.status) {
        case "behind": case "gone": return "\u{F167A}";   // robot-outline
        case "unbuilt": return "\u{F08EA}";               // hammer
        case "stock": return "\u{F03D4}";                 // package-down
        case "unknown": return "\u{F0164}";               // cloud-off-outline
        }
        return "\u{F05E1}";                               // check-circle-outline
    }

    function detail(p: var): string {
        switch (p.status) {
        case "behind":
            return p.aur === p.base ? "AUR changed the PKGBUILD of " + p.base
                                    : "AUR moved " + p.base + " → " + p.aur;
        case "gone": return "Gone from the AUR (fork of " + p.base + ")";
        case "unbuilt": return (p.repo ? "Built " + p.repo : "Never built") + ", source " + p.src;
        case "stock":
            return "The installed " + p.installed + " is not our build"
                + (p.installed === p.repo ? "" : " (ours: " + p.repo + ")");
        case "unknown": return p.src + " · AUR unreachable";
        }
        if (!p.installed) return p.src + " · not installed";
        if (!p.ours) return p.src + " · update ready";
        return p.src;
    }

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        glyph: "\u{F04C1}"   // source-fork
        tint: Theme.pink
        title: "Packages"
        subtitle: {
            if (root.packages.length === 0)
                return root.loading ? "Checking…" : "Nothing in pkgs/";
            return root.summary || root.packages.length + " packages, all in order";
        }

        Spinner {
            visible: root.loading
            color: Theme.pink
        }
    }

    Repeater {
        model: root.sorted

        // Card insets its children, so the click area lives beside it.
        Item {
            id: pkgCard
            required property var modelData
            readonly property bool actionable: root.actionable(modelData)
            readonly property color tint: root.tint(modelData)

            width: root.listWidth
            height: card.height

            Card {
                id: card
                width: parent.width
                padding: 10
                color: pkgCard.actionable && cardMouse.containsMouse ? Theme.cardHoverBg : Theme.cardBg

                Item {
                    width: parent.width
                    height: info.implicitHeight

                    Column {
                        id: info
                        anchors.left: parent.left
                        anchors.right: actionGlyph.left
                        anchors.rightMargin: 8
                        spacing: 2

                        Row {
                            width: parent.width
                            spacing: 6

                            Text {
                                width: Math.min(implicitWidth, parent.width - kindChip.width - parent.spacing)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.popupBodySize
                                font.weight: Font.DemiBold
                                color: Theme.text
                                textFormat: Text.PlainText
                                text: pkgCard.modelData.name
                            }

                            Rectangle {
                                id: kindChip
                                readonly property bool fork: pkgCard.modelData.kind === "fork"
                                anchors.verticalCenter: parent.verticalCenter
                                width: kindText.implicitWidth + 10
                                height: 16
                                radius: 4
                                color: Theme.chipBg(Theme.pink, fork)
                                border.width: 1
                                border.color: Theme.chipBorder(Theme.pink, fork)

                                Text {
                                    id: kindText
                                    anchors.centerIn: parent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.popupMicroSize
                                    font.weight: Font.DemiBold
                                    color: Theme.chipFg(Theme.pink, kindChip.fork)
                                    text: kindChip.fork ? "fork" : "own"
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.popupCaptionSize
                            color: pkgCard.actionable ? pkgCard.tint : Theme.subtext0
                            textFormat: Text.PlainText
                            text: root.detail(pkgCard.modelData)
                        }
                    }

                    Text {
                        id: actionGlyph
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Theme.mdiFontFamily
                        font.pixelSize: 16
                        color: pkgCard.actionable ? pkgCard.tint : Theme.overlay1
                        textFormat: Text.PlainText
                        text: root.glyph(pkgCard.modelData)
                    }
                }

            }

            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: pkgCard.actionable
                cursorShape: Qt.PointingHandCursor
                onClicked: root.act(pkgCard.modelData)
            }
        }
    }

    Text {
        visible: root.error !== ""
        width: root.listWidth
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.popupCaptionSize
        color: Theme.overlay1
        textFormat: Text.PlainText
        text: root.error + ": fork status unknown"
    }

    Row {
        visible: root.syncCount > 0 || root.buildCount > 0
        width: root.listWidth
        spacing: 6

        ActionButton {
            visible: root.syncCount > 0
            width: root.buildCount > 0 ? (root.listWidth - parent.spacing) / 2 : root.listWidth
            label: root.syncCount > 1 ? "Sync all with Claude" : "Sync with Claude"
            tint: Theme.pink
            glyph: "\u{F167A}"   // robot-outline
            onActivated: root.sync("")
        }

        ActionButton {
            visible: root.buildCount > 0
            width: root.syncCount > 0 ? (root.listWidth - parent.spacing) / 2 : root.listWidth
            label: root.buildCount > 1 ? "Build all" : "Build"
            tint: Theme.yellow
            glyph: "\u{F08EA}"   // hammer
            onActivated: root.run(["build"])
        }
    }
}
