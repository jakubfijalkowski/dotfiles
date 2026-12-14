import Quickshell
import Quickshell.Io
import QtQuick
import qs

// One agent's plan usage, from its ~/.local/bin collector (claude-usage,
// codex-usage: one JSON record each, shape in their docstrings). Polls every
// 15 min, 5 min near a limit.
Scope {
    id: root

    required property string name
    // Nerd Font mark: the drawer badge, and the pill's tag while critical.
    required property string mark
    required property string script
    required property string usagePage

    // {plan, status, detail, note?, stale, fetchedAt, retrySoon, limits: [{key, label, percent, resetsAt}]}
    property var record: null
    readonly property string status: record ? record.status : ""
    readonly property bool present: record !== null && status !== "signed-out"
    // Windows can reset between polls; an elapsed one is an untouched allowance.
    readonly property var limits: (record ? record.limits : []).map(l =>
        l.resetsAt && new Date(l.resetsAt) <= Time.now ? Object.assign({}, l, { percent: 0, resetsAt: "" }) : l)
    readonly property real peak: Math.max(0, ...limits.map(l => l.percent))
    // Below this the pill is a bare glyph.
    readonly property real alertAt: 90
    readonly property bool critical: peak >= alertAt
    // A model-scoped window joins only when it is the one running out.
    readonly property var shown: limits.filter(l => l.key === "session" || l.key === "weekly" || l.percent >= alertAt)
    // Numbers that may no longer describe the account.
    readonly property bool dimmed: !record || record.stale || (status !== "" && limits.length === 0)
    readonly property bool loading: collector.running

    function run(force: bool) {
        if (collector.running) return;
        collector.command = [Quickshell.env("HOME") + "/.local/bin/" + script].concat(force ? ["--force"] : []);
        collector.running = true;
    }

    function runIfOlder(ttlMs: int) {
        if (!record || Date.now() - record.fetchedAt > ttlMs)
            run(false);
    }

    Process {
        id: collector
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.record = JSON.parse(text.trim());
                } catch (e) {
                    console.warn(root.script + ": bad output:", text);
                }
            }
        }
    }

    // A lapsed Claude token costs claude-usage no request (it only rereads the
    // login), so poll it often to pick up Claude Code renewing it.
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
}
