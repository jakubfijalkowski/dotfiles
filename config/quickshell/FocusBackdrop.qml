import Quickshell
import Quickshell.Wayland
import QtQuick
import qs

// Blacks out the wallpaper on every monitor during focus mode; Hyprland makes
// the hidden windows above it transparent. The namespace differs from the bar's
// to escape its no_anim layer rule, so this one fades.
Variants {
    model: Quickshell.screens

    PanelWindow {
        required property var modelData

        screen: modelData
        visible: FocusMode.focused
        color: Theme.blackout

        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "quickshell-focus"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
    }
}
