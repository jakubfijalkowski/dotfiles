import Quickshell
import QtQuick
import qs
import qs.components

// Tailscale drawer: on/off switch, this machine, then the other devices with
// buttons to copy their address, send them files and ssh in.
Column {
    id: root

    // The Tailscale pill: its state, peers, taildrop, setUp(), login() and ssh().
    required property var tailscale

    readonly property int listWidth: 320
    readonly property color accent: tailscale.accent

    signal closeRequested()

    function osIcon(os: string): string {
        switch (os) {
        case "linux": return "\u{F033D}";
        case "macOS": return "\u{F0035}";    // apple
        case "windows": return "\u{F05B3}";
        case "android": return "\u{F0032}";
        case "iOS": return "\u{F011C}";      // cellphone
        default: return "\u{F0379}";         // monitor
        }
    }

    function ago(ms: double): string {
        const minutes = Math.floor((Time.now.getTime() - ms) / 60000);
        const count = (n, unit) => n + " " + unit + (n === 1 ? "" : "s") + " ago";
        if (minutes < 1) return "just now";
        if (minutes < 60) return count(minutes, "minute");
        if (minutes < 24 * 60) return count(Math.floor(minutes / 60), "hour");
        return count(Math.floor(minutes / (24 * 60)), "day");
    }

    spacing: 6

    DrawerHeader {
        width: root.listWidth
        tint: root.accent
        active: root.tailscale.connected
        title: "Tailscale"
        subtitle: {
            const ts = root.tailscale;
            if (!ts.connected || ts.switching) return ts.stateText;
            return ts.peers.length === 0 ? "No other devices"
                : ts.onlineCount + " of " + ts.peers.length + " devices online";
        }
        badgeContent: TailscaleMark {
            anchors.centerIn: parent
            color: Theme.chipFg(root.accent, root.tailscale.connected)
            lit: root.tailscale.connected
        }

        Toggle {
            visible: root.tailscale.backend !== "" && !root.tailscale.needsLogin
            tint: root.accent
            checked: root.tailscale.wanted
            onToggled: root.tailscale.setUp(!checked)
        }
    }

    Repeater {
        model: [root.tailscale.switchError, ...root.tailscale.health].filter(Boolean)

        Text {
            required property string modelData
            required property int index

            width: root.listWidth
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.popupCaptionSize
            color: index === 0 && root.tailscale.switchError !== "" ? Theme.red : Theme.yellow
            textFormat: Text.PlainText
            text: modelData
        }
    }

    ActionButton {
        visible: root.tailscale.needsLogin
        width: root.listWidth
        label: "Log in"
        tint: root.accent
        glyph: "\u{F0342}"   // login
        onActivated: root.tailscale.login()
    }

    SectionLabel {
        visible: root.tailscale.connected
        topPadding: 4
        text: "This device"
    }

    ActionCard {
        readonly property var node: root.tailscale.self

        visible: node !== null
        width: root.listWidth
        accent: root.accent
        glyph: root.osIcon(node?.os ?? "")
        label: node?.name ?? ""
        detail: node?.ip ?? ""

        CopyButton { value: root.tailscale.self?.ip ?? "" }
    }

    SectionLabel {
        visible: root.tailscale.peers.length > 0
        topPadding: 4
        text: "Devices"
    }

    Repeater {
        // Every poll parses new objects; matching them by id keeps the cards,
        // so hover and the copy tick survive it.
        model: ScriptModel {
            values: root.tailscale.peers
            objectProp: "id"
        }

        ActionCard {
            id: peerCard
            required property var modelData
            readonly property var drop: root.tailscale.taildrop
            readonly property bool inTransfer: drop.sending && drop.target.id === modelData.id

            width: root.listWidth
            accent: Theme.green
            active: modelData.online
            glyph: root.osIcon(modelData.os)
            label: modelData.name
            detail: {
                const p = modelData;
                if (inTransfer) return "Sending…";
                if (p.online) return [p.ip, p.path].filter(Boolean).join(" · ");
                return p.lastSeen > 0 ? "Seen " + root.ago(p.lastSeen) : "Offline";
            }

            CopyButton { value: peerCard.modelData.ip }
            IconButton {
                visible: !peerCard.inTransfer
                enabled: peerCard.modelData.takesFiles && !peerCard.drop.sending
                glyph: "\u{F048A}"   // send
                onActivated: {
                    peerCard.drop.pick(peerCard.modelData);
                    root.closeRequested();
                }
            }
            IconButton {
                visible: peerCard.inTransfer
                glyph: "\u{F0156}"   // close
                tint: Theme.red
                onActivated: peerCard.drop.cancel()
            }
            IconButton {
                // Phones run no ssh server.
                visible: !["android", "iOS", "tvOS"].includes(peerCard.modelData.os)
                enabled: peerCard.modelData.online
                glyph: "\u{F018D}"   // console
                tint: enabled ? Theme.green : Theme.subtext1
                outlined: true
                onActivated: root.tailscale.ssh(peerCard.modelData)
            }
        }
    }

    ActionButton {
        width: root.listWidth
        label: "Admin console"
        tint: root.accent
        glyph: "\u{F03CC}"   // open-in-new
        onActivated: {
            Apps.launch(["xdg-open", "https://login.tailscale.com/admin/machines"]);
            root.closeRequested();
        }
    }
}
