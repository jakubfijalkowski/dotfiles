import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components

// Claude plan usage from ~/.local/bin/claude-usage (the endpoint Claude Code's
// /usage reads, cached; see the script): a bare robot glyph until a limit
// reaches 90%, then red with session · weekly percent. Polls every 15 min,
// 5 min near a limit. Hidden while signed out.
// Refresh via: qs ipc call claude refresh
BarPill {
    id: root

    // {plan, status, detail, stale, fetchedAt, retrySoon, limits: [{key, label, percent, resetsAt}]}
    property var record: null
    readonly property string status: record ? record.status : ""
    // Windows can reset between polls; an elapsed one is an untouched allowance.
    readonly property var limits: (record ? record.limits : []).map(l =>
        l.resetsAt && new Date(l.resetsAt) <= Time.now ? Object.assign({}, l, { percent: 0, resetsAt: "" }) : l)
    readonly property var session: limits.find(l => l.key === "session")
    readonly property var weekly: limits.find(l => l.key === "weekly")
    readonly property real peak: Math.max(0, ...limits.map(l => l.percent))
    // Below this the pill is a bare glyph.
    readonly property real alertAt: 90
    readonly property bool critical: peak >= alertAt
    // A model-scoped window joins only when it is the one running out.
    readonly property var shown: [session, weekly].concat(limits.filter(l => l.key === "scoped" && l.percent >= alertAt))
    // Numbers that may no longer describe the account.
    readonly property bool dimmed: !record || record.stale || (status !== "" && limits.length === 0)
    readonly property bool loading: collector.running

    // Drawer opens reuse an answer this fresh rather than probe again.
    readonly property int refreshTtlMs: 5 * 60 * 1000

    function levelColor(percent: real): color {
        return percent >= 90 ? Theme.red : percent >= 75 ? Theme.yellow : Theme.peach;
    }

    function percentText(limit: var): string {
        return limit ? Math.floor(limit.percent) + "%" : "–";
    }

    function resetText(iso: string, now: date): string {
        if (!iso) return "";
        // Windows end a hair before the minute (20:59:59.9); show it as 21:00.
        const at = new Date(Math.round(new Date(iso) / 60000) * 60000);
        const mins = Math.max(0, Math.ceil((at - now) / 60000));
        if (mins < 60) return "resets in " + mins + " min";
        if (mins < 24 * 60) return "resets in " + Math.floor(mins / 60) + "h " + (mins % 60) + "m";
        // English day names, unlike the LC_TIME clock pills.
        return "resets " + at.toLocaleString(Qt.locale("en_US"), "dddd, dd.MM.yyyy, HH:mm");
    }

    function run(force: bool) {
        if (collector.running) return;
        collector.command = [Quickshell.env("HOME") + "/.local/bin/claude-usage"].concat(force ? ["--force"] : []);
        collector.running = true;
    }

    function parse(text: string) {
        try {
            record = JSON.parse(text.trim());
        } catch (e) {
            console.warn("claude-usage: bad output:", text);
        }
    }

    visible: (record !== null && status !== "signed-out") || drawer.shown
    accent: critical ? Theme.red : Theme.peach
    neutral: dimmed
    highlighted: drawer.open
    contentWidth: content.implicitWidth
    tooltipText: {
        if (drawer.open || !record) return "";
        const lines = limits.map(l => l.label + " " + percentText(l)
            + (l.resetsAt ? " · " + resetText(l.resetsAt, Time.now) : ""));
        if (record.detail) lines.push(record.detail);
        return lines.join("\n");
    }

    Row {
        id: content
        anchors.centerIn: parent

        Text {
            anchors.baseline: usageLabel.baseline
            font.family: Theme.mdiFontFamily
            font.pixelSize: Theme.iconFontSize
            color: root.fg
            textFormat: Text.PlainText
            text: "\u{F167A}"   // robot-outline

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }

        Text {
            id: usageLabel
            visible: root.critical
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            color: root.fg
            textFormat: Text.PlainText
            text: " " + root.shown.map(l => root.percentText(l)).join(" · ")

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }

    Process {
        id: collector
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    // A lapsed token costs the script no request (it only rereads the login),
    // so poll it often to pick up Claude Code renewing it.
    Timer {
        interval: {
            if (root.record && (root.record.retrySoon || root.status === "paused")) return 60 * 1000;
            return (root.peak >= 80 ? 5 : 15) * 60 * 1000;
        }
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.run(false)
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        onOpenChanged: {
            if (open && (!root.record || Date.now() - root.record.fetchedAt > root.refreshTtlMs))
                root.run(false);
        }

        ClaudeUsageList {
            usage: root
            onRefreshRequested: root.run(true)
            onCloseRequested: drawer.open = false
        }
    }

    IpcHandler {
        target: "claude"
        function toggle(): void { if (root.visible) drawer.toggle(); }
        function refresh(): void { root.run(true); }
    }
}
