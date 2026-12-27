import Quickshell.Io
import QtQuick
import qs
import qs.components

// Tailscale pill: the logo lit while connected, plus how many other devices
// are online. Click opens the device drawer (or: qs ipc call tailscale toggle).
// Hidden where Tailscale isn't installed. Switching it on or off needs
// `sudo tailscale set --operator=$USER`, once per machine.
BarPill {
    id: root

    // `tailscale status --json`; null while tailscaled doesn't answer.
    property var record: null
    property bool installed: false

    readonly property string backend: record?.BackendState ?? ""
    readonly property bool connected: backend === "Running"
    readonly property bool needsLogin: backend === "NeedsLogin"
    readonly property var health: connected ? record.Health ?? [] : []
    readonly property var self: connected ? describe(record.Self) : null
    // Online first, then by when they were last seen.
    readonly property var peers: (connected ? Object.values(record.Peer ?? {}) : [])
        .map(describe)
        .sort((a, b) => (b.online - a.online) || (b.online ? 0 : b.lastSeen - a.lastSeen)
            || a.name.localeCompare(b.name))
    readonly property int onlineCount: peers.filter(p => p.online).length

    readonly property alias taildrop: drop

    readonly property bool switching: switcher.running
    // Where the switch should sit: the state being moved to, while moving.
    readonly property bool wanted: switching ? switcher.up : connected || backend === "Starting"
    readonly property string switchError: !switching && switcher.failed ? switcherError.text.trim() : ""

    readonly property string stateText: {
        if (switching) return switcher.up ? "Connecting…" : "Disconnecting…";
        switch (backend) {
        case "Running": return "Connected";
        case "Starting": return "Connecting…";
        case "Stopped": return "Disconnected";
        case "NeedsLogin": return "Logged out";
        case "NeedsMachineAuth": return "Waiting for approval";
        case "": return "tailscaled isn't answering";
        default: return backend;
        }
    }

    visible: installed
    accent: {
        if (installed && (backend === "" || needsLogin)) return Theme.red;
        return health.length > 0 ? Theme.yellow : Theme.green;
    }
    neutral: !drawer.open && (backend === "Stopped" || backend === "Starting")
    highlighted: drawer.open
    contentWidth: content.implicitWidth
    tooltipText: {
        if (drawer.open) return "";
        if (!connected) return "Tailscale: " + stateText;
        const online = peers.filter(p => p.online).map(p => p.name);
        return [self.name + "\t" + self.ip, ...online, ...health].join("\n");
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }
    onInstalledChanged: watcher.running = true
    Component.onCompleted: refresh()

    function describe(node: var): var {
        const host = (node.DNSName ?? "").replace(/\.$/, "");
        return {
            id: node.ID,
            // The MagicDNS label: unlike HostName it's unique, and what you'd type.
            name: host.split(".")[0] || node.HostName,
            host: host,
            ip: node.TailscaleIPs?.[0] ?? "",
            os: node.OS ?? "",
            online: node.Online ?? false,
            // ipnstate's TaildropTargetAvailable: online, ours, and able to.
            takesFiles: node.TaildropTarget === 1,
            lastSeen: new Date(node.LastSeen).getTime() || 0,
            // Only known while there's traffic.
            path: !node.Active ? ""
                : node.CurAddr ? "direct"
                : node.PeerRelay ? "peer relay"
                : node.Relay ? "via " + node.Relay : ""
        };
    }

    function refresh() {
        if (!probe.running)
            probe.running = true;
    }

    // exec replaces a switch in progress, so an `up` stuck without a network
    // can still be called off.
    function setUp(up: bool) {
        switcher.up = up;
        switcher.exec(["tailscale", up ? "up" : "down"]);
    }

    function login() {
        if (record?.AuthURL)
            Apps.launch(["xdg-open", record.AuthURL]);
        else
            Apps.launch(["xdg-terminal-exec", "--", "tailscale", "login"]);
        drawer.open = false;
    }

    // ssh exits 255 on its own errors; without the pause the terminal would
    // close before they can be read.
    function ssh(peer: var) {
        Apps.launch(["xdg-terminal-exec", "--", "sh", "-c",
            'ssh -o ConnectTimeout=10 -- "$1"; ' +
            '[ $? -ne 255 ] || { printf "\\nPress Enter to close "; read -r _; }',
            "ssh", peer.host]);
        drawer.open = false;
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7

        TailscaleMark {
            anchors.verticalCenter: parent.verticalCenter
            color: root.fg
            lit: root.connected
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.onlineCount > 0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: root.fg
            textFormat: Text.PlainText
            text: root.onlineCount

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }
    }

    Process {
        id: probe
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.record = text.trim() === "" ? null : JSON.parse(text);
                } catch (e) {
                    console.warn("tailscale: bad status output:", text);
                    root.record = null;
                }
            }
        }
        // Never fires for a missing binary.
        onExited: root.installed = true
    }

    // Only a nudge to re-read the status: the bus carries deltas in an
    // unstable debug format.
    Process {
        id: watcher
        command: ["tailscale", "debug", "watch-ipn"]
        stdout: SplitParser {
            onRead: if (!settle.running) settle.start()
        }
        onExited: rewatch.start()
    }

    Timer {
        id: settle
        interval: 300
        onTriggered: probe.running ? restart() : root.refresh()
    }

    // The watch ends with tailscaled.
    Timer {
        id: rewatch
        interval: 10 * 1000
        onTriggered: {
            watcher.running = true;
            root.refresh();
        }
    }

    // Connection paths aren't announced, so poll while they're on show.
    Timer {
        interval: (drawer.open ? 5 : 60) * 1000
        running: root.installed
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: switcher
        property bool up: false
        property bool failed: false
        stderr: StdioCollector { id: switcherError }
        onExited: code => {
            failed = code !== 0;
            root.refresh();
        }
    }

    Taildrop {
        id: drop
        active: root.connected
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        onOpenChanged: if (open) root.refresh()

        TailscaleList {
            tailscale: root
            onCloseRequested: drawer.open = false
        }
    }

    IpcHandler {
        target: "tailscale"
        function toggle(): void { if (root.visible) drawer.toggle(); }
        function refresh(): void { root.refresh(); }
        function up(): void { root.setUp(true); }
        function down(): void { root.setUp(false); }
        function ssh(name: string): void {
            const peer = root.peers.find(p => p.name === name);
            if (peer) root.ssh(peer);
        }
        // An empty path opens the file picker.
        function send(name: string, path: string): void {
            const peer = root.peers.find(p => p.name === name);
            if (!peer) return;
            if (path === "") drop.pick(peer);
            else drop.send(peer, [path]);
        }
    }
}
