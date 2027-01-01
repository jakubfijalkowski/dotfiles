import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.components

// Starts Claude Code in ~/MyBrain, in one of the modes below: the prompt opens
// the session, an empty one starts it bare. Active work tasks open through
// `brain work open`, which syncs the task and makes the brain read-only.
BarPill {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/MyBrain"
    readonly property var modes: [
        { label: "Brain", glyph: "\u{F12CA}", prompt: "" },   // chat-processing-outline
        { label: "Inbox", glyph: "\u{F02FB}", prompt: "Process my inbox." },   // inbox-arrow-down
        { label: "Scan", glyph: "\u{F0437}",   // radar
          prompt: "Scan all inbound connections since the last scan and file anything that matters." },
        { label: "Todoist", glyph: "\u{F0756}", prompt: "Organize My Todoist" },   // format-list-checks
    ]
    readonly property var vaults: [
        { name: "notes", glyph: "\u{F0EBF}" },   // notebook-outline
        { name: "work", glyph: "\u{F0814}" },   // briefcase-outline
    ]

    property var tasks: []
    property bool tasksFailed: false
    property string syncError: ""
    readonly property bool syncing: syncProcess.running
    property string createError: ""
    readonly property bool creating: taskCreator.running
    signal taskCreated()

    function start(command: var) {
        Apps.launch(command);
        drawer.open = false;
    }

    function run(command: var) {
        start(["xdg-terminal-exec", "--dir=" + dir, "--", ...command]);
    }

    function launch(mode: var) {
        run(["claude", ...(mode.prompt ? [mode.prompt] : [])]);
    }

    function openTask(name: string) {
        run(["uv", "run", "brain", "work", "open", name]);
    }

    // Makes the task here rather than in the terminal, so a refused name shows
    // up in the drawer.
    function createTask(name: string) {
        if (creating || name.trim() === "") return;
        createError = "";
        taskCreator.name = name.trim();
        taskCreator.running = true;
    }

    // A window already on the folder would only be marked urgent, not raised.
    function browseTask(name: string) {
        start(["nautilus", "--new-window", dir + "/work/" + name]);
    }

    // Obsidian only asks for focus when the vault already has a window.
    function openVault(name: string) {
        Apps.followNextActivation();
        start(["obsidian", "obsidian://open?vault=" + encodeURIComponent(name)]);
    }

    function refreshTasks() {
        if (!taskList.running)
            taskList.running = true;
    }

    function sync() {
        if (syncing) return;
        syncError = "";
        syncProcess.running = true;
    }

    // One "<vault>: ok|skipped|failed (message)" line per vault; a sync that
    // couldn't start prints none.
    function parseSync(text: string) {
        const lines = text.split("\n").map(l => l.match(/^(.+?): (ok|skipped|failed)\b/)).filter(m => m);
        const missed = lines.filter(m => m[2] !== "ok").map(m => m[1]);
        if (lines.length === 0)
            syncError = "Sync failed";
        else if (missed.length > 0)
            syncError = "Not synced: " + missed.join(", ");
        refreshTasks();
    }

    function parseTasks(text: string) {
        try {
            tasks = JSON.parse(text).map(t => t.name);
            tasksFailed = false;
        } catch (e) {
            // A failed run prints nothing: keep the last good list.
            tasksFailed = true;
        }
    }

    accent: Theme.maroon
    highlighted: drawer.open
    text: "\u{F09D1}"   // brain
    fontFamily: Theme.mdiFontFamily
    fontPixelSize: Theme.iconFontSize
    tooltipText: drawer.open ? "" : "Claude in ~/MyBrain"

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            drawer.toggle();
    }

    // Listed up front too, so the first open doesn't grow the drawer.
    Component.onCompleted: refreshTasks()

    Process {
        id: taskList
        workingDirectory: root.dir
        command: ["uv", "run", "brain", "work", "list", "--active", "--json"]
        stdout: StdioCollector {
            onStreamFinished: root.parseTasks(text)
        }
    }

    Process {
        id: taskCreator
        property string name: ""
        workingDirectory: root.dir
        command: ["uv", "run", "brain", "work", "new", "--", name]
        stderr: StdioCollector { id: creatorError }
        onExited: code => {
            if (code !== 0) {
                // "brain: <reason>: `<command to run instead>`"
                const reason = creatorError.text.trim().split("\n").pop();
                root.createError = reason.replace(/^brain: /, "").replace(/: `.*`$/, "") || "Couldn't start the task";
                return;
            }
            root.taskCreated();
            root.refreshTasks();
            root.openTask(name);
        }
    }

    Process {
        id: syncProcess
        workingDirectory: root.dir
        command: ["uv", "run", "brain", "sync"]
        stdout: StdioCollector {
            onStreamFinished: root.parseSync(text)
        }
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        onOpenChanged: if (open) root.refreshTasks()

        BrainLauncher {
            brain: root
        }
    }

    IpcHandler {
        target: "brain"
        function toggle(): void { drawer.toggle(); }
        function refresh(): void { root.sync(); }
        function vault(name: string): void { root.openVault(name); }
    }
}
