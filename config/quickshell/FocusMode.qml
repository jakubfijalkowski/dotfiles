pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick
import qs

// The notification / focus mode: "off", "quiet" (no notifications) or "focus"
// (that, and only the picked windows visible). Hyprland does the hiding and
// holds the picked windows, as tags: see hypr/conf/focusmode.lua.
Singleton {
    id: root

    readonly property var windows: Hyprland.toplevels.values
        .filter(t => (t.lastIpcObject?.tags ?? []).includes("focus"))
    readonly property bool focused: windows.length > 0
    readonly property string mode: focused ? "focus" : Notifs.dnd ? "quiet" : "off"

    // Also on startup, when the bar comes back to windows already picked.
    onFocusedChanged: if (focused) Notifs.dnd = true

    function off(): void {
        Notifs.dnd = false;
        run("clear()");
    }
    function quiet(): void {
        Notifs.dnd = true;
        run("clear()");
    }
    // Click a window to show it, or to hide it again.
    function pick(): void { run("pick()"); }
    function hide(window): void { run("toggle('" + addressOf(window) + "')"); }
    // Jump to a window, showing it first if it is hidden.
    function show(window): void { run("show('" + addressOf(window) + "')"); }

    function addressOf(window): string {
        return "0x" + String(window.address).replace(/^0x/, "");
    }
    function run(call: string): void {
        Quickshell.execDetached(["hyprctl", "eval", "require('conf/focusmode')." + call]);
    }

    // Not on load too: Quickshell fetches the windows itself and keeps them over
    // a hot reload, where the reply would reach the old scene mid-teardown.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "focusmode")
                Hyprland.refreshToplevels();
        }
    }
}
