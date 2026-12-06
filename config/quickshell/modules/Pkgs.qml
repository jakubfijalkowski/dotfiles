import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components

// Our own and forked packages (~/.dotfiles/pkgs): runs `pkgs check --json`
// hourly and counts the ones that need a hand (a fork the AUR moved past or
// dropped, an unbuilt edit, someone else's build installed over ours).
// Hidden when none. Refresh via: qs ipc call pkgs refresh
BarPill {
    id: root

    // [{ name, kind, status, src, repo, installed, ours, base, aur }]
    property var packages: []
    property string error: ""
    readonly property var pending: packages.filter(p => p.status !== "ok" && p.status !== "unknown")

    // The check hits the AUR, so the drawer reuses a fresh-enough result.
    readonly property int refreshTtlMs: 5 * 60 * 1000
    property double lastChecked: 0

    visible: pending.length > 0 || drawer.shown
    accent: Theme.pink
    highlighted: drawer.open
    contentWidth: content.implicitWidth
    // drawer already shows this in full
    tooltipText: drawer.open ? "" : summary(pending)

    function summary(list: var): string {
        const count = (...states) => list.filter(p => states.includes(p.status)).length;
        const parts = [];
        const sync = count("behind", "gone");
        if (sync > 0) parts.push(sync + (sync === 1 ? " fork to sync" : " forks to sync"));
        if (count("unbuilt") > 0) parts.push(count("unbuilt") + " to build");
        if (count("stock") > 0) parts.push(count("stock") + " to install");
        return parts.join(" · ");
    }

    function refresh() {
        if (!checkProcess.running)
            checkProcess.running = true;
    }

    function parse(text: string) {
        lastChecked = Date.now();
        // A failed run prints nothing: keep the last good list.
        if (text.trim() === "") { error = "pkgs check failed"; return; }
        try {
            const r = JSON.parse(text);
            packages = r.packages ?? [];
            error = r.error ?? "";
        } catch (e) {
            console.warn("pkgs: bad output:", text);
            error = "pkgs check failed";
        }
    }

    Row {
        id: content
        anchors.centerIn: parent

        Text {
            anchors.baseline: countLabel.baseline
            font.family: Theme.mdiFontFamily
            font.pixelSize: Theme.iconFontSize
            color: root.fg
            textFormat: Text.PlainText
            text: "\u{F04C1}"   // source-fork

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }

        Text {
            id: countLabel
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: root.fg
            textFormat: Text.PlainText
            text: " " + root.pending.length

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }

    Process {
        id: checkProcess
        command: [Quickshell.env("HOME") + "/.local/bin/pkgs", "check", "--json"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        onOpenChanged: if (open && Date.now() - root.lastChecked > root.refreshTtlMs) root.refresh()

        PkgsList {
            packages: root.packages
            error: root.error
            loading: checkProcess.running
            summary: root.summary(root.pending)
            onCloseRequested: drawer.open = false
        }
    }

    IpcHandler {
        target: "pkgs"
        function toggle(): void { if (root.visible) drawer.toggle(); }
        function refresh(): void { root.refresh(); }
    }
}
