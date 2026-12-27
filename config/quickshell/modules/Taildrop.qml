import Quickshell
import Quickshell.Io
import QtCore
import QtQuick
import qs

// Taildrop, Tailscale's file sharing: sends files to one device at a time, and
// moves incoming ones from tailscaled's inbox to the downloads folder (nothing
// else on Linux collects them), with a notification to open them.
Scope {
    id: root

    // Receiving only makes sense while connected.
    property bool active: false

    readonly property string downloads: StandardPaths.writableLocation(StandardPaths.DownloadLocation)
        .toString().replace(/^file:\/\//, "")

    readonly property string icon: "org.gnome.Nautilus"

    // The device being picked for or sent to, as described by the pill.
    property var target: null
    property var outgoing: []
    readonly property bool sending: sender.running
    property var arrived: []

    onActiveChanged: receiver.running = active

    function pick(peer: var) {
        if (sending) return;
        target = peer;
        picker.exec(["zenity", "--file-selection", "--multiple", "--separator=\n",
            "--title=Send to " + peer.name]);
    }

    function send(peer: var, files: var) {
        if (sending) return;
        target = peer;
        outgoing = files;
        sender.cancelled = false;
        sender.exec(["tailscale", "file", "cp", "--update-interval=0", ...files, peer.ip + ":"]);
    }

    function cancel() {
        sender.cancelled = true;
        sender.running = false;
    }

    function baseName(path: string): string {
        return path.slice(path.lastIndexOf("/") + 1);
    }

    // Bodies are markup, and notify-send expands backslashes in them.
    function toBody(s: string): string {
        return s.replace(/\\/g, "\\\\").replace(/&/g, "&amp;").replace(/</g, "&lt;");
    }

    function list(files: var): string {
        const names = files.slice(0, 4).map(f => toBody(baseName(f)));
        if (files.length > 4) names.push("and " + (files.length - 4) + " more");
        return names.join(", ");
    }

    // "…wrote NAME as PATH (N bytes)". Takes PATH, since a name conflict
    // renames the file.
    function collect(line: string) {
        const at = line.indexOf(" as " + downloads + "/");
        const match = at < 0 ? null : line.slice(at + 4).match(/^(.+) \(\d+ bytes\)$/);
        if (!match) return;
        arrived = [...arrived, match[1]];
        burst.restart();
    }

    Process {
        id: picker
        stdout: StdioCollector {
            onStreamFinished: {
                const files = text.split("\n").filter(Boolean);
                if (files.length > 0)
                    root.send(root.target, files);
            }
        }
    }

    Process {
        id: sender
        property bool cancelled: false
        stderr: StdioCollector { id: senderError }
        onExited: code => {
            if (cancelled) return;
            // Even with progress off, tailscale writes terminal codes.
            const reason = senderError.text.replace(/\x1b\[[0-9;]*[A-Za-z]/g, "").trim().split("\n").pop();
            Quickshell.execDetached(code === 0
                ? ["notify-send", "-a", "Taildrop", "-i", root.icon, "--",
                    "Sent to " + root.target.name, root.list(root.outgoing)]
                : ["notify-send", "-a", "Taildrop", "-i", root.icon, "-u", "critical", "--",
                    "Couldn't send to " + root.target.name, [root.list(root.outgoing), root.toBody(reason)].filter(Boolean).join("<br>")]);
        }
    }

    Process {
        id: receiver
        command: ["tailscale", "file", "get", "--loop", "--verbose", "--conflict=rename", root.downloads]
        stdout: SplitParser {
            onRead: line => root.collect(line)
        }
        onExited: if (root.active) retry.start()
    }

    Timer {
        id: retry
        interval: 10 * 1000
        onTriggered: receiver.running = root.active
    }

    // Files sent together arrive one by one; this makes them one notification.
    Timer {
        id: burst
        interval: 1500
        onTriggered: {
            notice.createObject(root, { files: root.arrived });
            root.arrived = [];
        }
    }

    // Lives as long as its toast: notify-send waits to print the chosen action.
    Component {
        id: notice

        Process {
            id: toast
            required property var files
            readonly property bool single: files.length === 1

            running: true
            command: ["notify-send", "-a", "Taildrop", "-i", root.icon,
                ...(single ? ["-A", "default=Open", "-A", "folder=Show in folder"]
                           : ["-A", "default=Show in folder"]),
                "--", single ? "File received" : files.length + " files received", root.list(files)]
            // Only the first: given several, nautilus opens the parent folder.
            stdout: SplitParser {
                onRead: action => Apps.launch(toast.single && action === "default"
                    ? ["xdg-open", toast.files[0]]
                    : ["nautilus", "--select", toast.files[0]])
            }
            onExited: destroy()
        }
    }
}
