import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components

// Coding-agent plan usage, one bar icon for every agent as Omarchy's agents
// panel has it: a UsageCollector per agent (Claude, Codex), a bare robot glyph
// until any limit reaches 90%, then red with that agent's mark and its
// session · weekly percent. Hidden while no agent is signed in.
// Refresh via: qs ipc call agents refresh
BarPill {
    id: root

    UsageCollector {
        id: claude
        name: "Claude"
        mark: "\u{EC82}"   // cod-claude
        script: "claude-usage"
        usagePage: "https://claude.ai/settings/usage"
    }

    UsageCollector {
        id: codex
        name: "Codex"
        mark: "\u{EC81}"   // cod-openai
        script: "codex-usage"
        usagePage: "https://chatgpt.com/settings/usage"
    }

    readonly property var agents: [claude, codex]
    readonly property var present: agents.filter(a => a.present)
    readonly property var critical: present.filter(a => a.critical)
    readonly property bool dimmed: present.every(a => a.dimmed)
    // Alternating icon / text runs, so each agent's mark keeps its own font.
    // (No flatMap in this V4.)
    readonly property var runs: critical.reduce((out, a, i) => out.concat([
        { icon: true, text: a.mark },
        { icon: false, text: " " + a.shown.map(l => percentText(l)).join(" · ") + (i < critical.length - 1 ? "  " : "") }
    ]), [])

    // Drawer opens reuse an answer this fresh rather than probe again.
    readonly property int refreshTtlMs: 5 * 60 * 1000

    function agentAccent(agent: var): color {
        return agent.critical ? Theme.red : Theme.peach;
    }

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

    function refresh(force: bool) {
        agents.forEach(a => a.run(force));
    }

    visible: present.length > 0 || drawer.shown
    accent: critical.length > 0 ? Theme.red : Theme.peach
    neutral: dimmed
    highlighted: drawer.open
    contentWidth: content.implicitWidth
    tooltipText: {
        if (drawer.open) return "";
        return present.map(a => [a.name].concat(
            a.limits.map(l => l.label + " " + percentText(l) + (l.resetsAt ? " · " + resetText(l.resetsAt, Time.now) : "")),
            a.record.detail ? [a.record.detail] : []
        ).join("\n")).join("\n\n");
    }

    Row {
        id: content
        anchors.centerIn: parent

        Text {
            anchors.baseline: lead.baseline
            font.family: Theme.mdiFontFamily
            font.pixelSize: Theme.iconFontSize
            color: root.fg
            textFormat: Text.PlainText
            text: "\u{F167A}"   // robot-outline

            Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
        }

        Text {
            id: lead
            visible: root.critical.length > 0
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            textFormat: Text.PlainText
            text: " "
        }

        Repeater {
            model: root.runs

            Text {
                required property var modelData

                anchors.baseline: lead.baseline
                font.family: modelData.icon ? Theme.iconFontFamily : Theme.fontFamily
                font.pixelSize: modelData.icon ? Theme.iconFontSize : Theme.fontSize
                color: root.fg
                textFormat: Text.PlainText
                text: modelData.text

                Behavior on color { ColorAnimation { duration: Theme.transitionDuration; easing.type: Easing.InOutQuad } }
            }
        }
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        onOpenChanged: {
            if (open)
                root.agents.forEach(a => a.runIfOlder(root.refreshTtlMs));
        }

        AgentUsageList {
            usage: root
            onRefreshRequested: root.refresh(true)
            onCloseRequested: drawer.open = false
        }
    }

    IpcHandler {
        target: "agents"
        function toggle(): void { if (root.visible) drawer.toggle(); }
        function refresh(): void { root.refresh(true); }
    }
}
