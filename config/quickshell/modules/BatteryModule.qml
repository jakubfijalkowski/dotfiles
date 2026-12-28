import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import qs
import qs.components

// Battery pill: the power profile and the battery's level, each only where
// there is one. Coloured while not on balanced. Click opens the profile picker
// (or: qs ipc call battery toggle).
BarPill {
    id: root

    readonly property var profiles: [
        {
            profile: PowerProfile.PowerSaver,
            name: "power-saver",
            label: "Power saver",
            detail: "Longest battery life, slower",
            glyph: "\u{F0F86}",   // speedometer-slow
            accent: Theme.teal
        },
        {
            profile: PowerProfile.Balanced,
            name: "balanced",
            label: "Balanced",
            detail: "Fast when needed, quiet otherwise",
            glyph: "\u{F0F85}",   // speedometer-medium
            accent: Theme.sapphire
        },
        {
            profile: PowerProfile.Performance,
            name: "performance",
            label: "Performance",
            detail: "Fastest, but hotter and louder",
            glyph: "\u{F04C5}",   // speedometer
            accent: Theme.peach
        }
    ]
    readonly property var current: profiles.find(p => p.profile === PowerProfiles.profile)

    // Without power-profiles-daemon `profile` still reads Balanced; only this
    // tells the two apart.
    readonly property bool hasProfiles: PowerProfiles.hasPerformanceProfile

    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: (battery?.isLaptopBattery && battery.isPresent) ?? false
    readonly property real level: battery?.percentage ?? 0
    readonly property int batteryState: battery?.state ?? UPowerDeviceState.Unknown
    readonly property bool onAc: !UPower.onBattery

    // By tens, from empty to full.
    readonly property string batteryGlyph: (onAc
        ? ["\u{F089F}", "\u{F089C}", "\u{F0086}", "\u{F0087}", "\u{F0088}", "\u{F089D}",
           "\u{F0089}", "\u{F089E}", "\u{F008A}", "\u{F008B}", "\u{F0085}"]    // battery-charging-*
        : ["\u{F008E}", "\u{F007A}", "\u{F007B}", "\u{F007C}", "\u{F007D}", "\u{F007E}",
           "\u{F007F}", "\u{F0080}", "\u{F0081}", "\u{F0082}", "\u{F0079}"]    // battery-*
        )[Math.round(level * 10)]
    readonly property string batteryText: {
        const percent = Math.round(level * 100) + "%";
        if (!onAc) return percent;
        switch (batteryState) {
        case UPowerDeviceState.Charging: return percent + ", charging";
        case UPowerDeviceState.FullyCharged: return percent + ", full";
        // Held below full by a charge limit.
        default: return percent + ", plugged in";
        }
    }

    visible: hasProfiles || hasBattery
    contentWidth: content.implicitWidth
    accent: current.accent
    neutral: !drawer.open && PowerProfiles.profile === PowerProfile.Balanced
    highlighted: drawer.open
    tooltipText: drawer.open ? "" : [
        hasBattery ? "Battery: " + batteryText : "",
        hasProfiles ? "Power profile: " + current.label : ""
    ].filter(Boolean).join("\n")

    function pick(profile: int) {
        PowerProfiles.profile = profile;
        drawer.open = false;
    }

    function toggle() {
        if (hasProfiles)
            drawer.toggle();
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7

        Repeater {
            model: [root.hasProfiles ? root.current.glyph : "", root.hasBattery ? root.batteryGlyph : ""].filter(Boolean)

            Text {
                required property string modelData

                font.family: Theme.mdiFontFamily
                font.pixelSize: Theme.iconFontSize
                color: root.fg
                textFormat: Text.PlainText
                text: modelData
            }
        }
    }

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            root.toggle();
    }

    BarDrawer {
        id: drawer
        anchorItem: root
        accent: root.accent

        PowerProfileList {
            profiles: root.profiles
            current: root.current
            onPicked: profile => root.pick(profile)
        }
    }

    IpcHandler {
        target: "battery"
        function toggle(): void { root.toggle(); }
        // By power-profiles-daemon's names: power-saver, balanced, performance.
        function profile(name: string): void {
            const entry = root.profiles.find(p => p.name === name);
            if (entry) root.pick(entry.profile);
        }
    }
}
