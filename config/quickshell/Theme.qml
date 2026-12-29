pragma Singleton
import Quickshell
import QtQuick

// Shared look & feel for the bar and its popups — "Neon" style:
// dark crust bar, outlined pills that carry each module's color in
// their border and text, matching outlined popup surfaces.
Singleton {
    id: root

    // Catppuccin Mocha
    readonly property color rosewater: "#f5e0dc"
    readonly property color flamingo: "#f2cdcd"
    readonly property color pink: "#f5c2e7"
    readonly property color mauve: "#cba6f7"
    readonly property color red: "#f38ba8"
    // Catppuccin Latte red — harsher than Mocha red, for hard-error states.
    readonly property color reallyRed: "#d20f39"
    readonly property color maroon: "#eba0ac"
    readonly property color peach: "#fab387"
    readonly property color yellow: "#f9e2af"
    readonly property color green: "#a6e3a1"
    readonly property color teal: "#94e2d5"
    readonly property color sky: "#89dceb"
    readonly property color sapphire: "#74c7ec"
    readonly property color blue: "#89b4fa"
    readonly property color lavender: "#b4befe"
    readonly property color text: "#cdd6f4"
    readonly property color subtext1: "#bac2de"
    readonly property color subtext0: "#a6adc8"
    readonly property color overlay2: "#9399b2"
    readonly property color overlay1: "#7f849c"
    readonly property color overlay0: "#6c7086"
    readonly property color surface2: "#585b70"
    readonly property color surface1: "#45475a"
    readonly property color surface0: "#313244"
    readonly property color base: "#1e1e2e"
    readonly property color mantle: "#181825"
    readonly property color crust: "#11111b"

    function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }

    // Fonts — the single source of truth. Text is Iosevka; icon glyphs are
    // pinned per origin (MDI / Symbols Nerd Font).
    readonly property string fontFamily: "Iosevka"
    readonly property string iconFontFamily: "Symbols Nerd Font"
    readonly property string mdiFontFamily: "Material Design Icons"
    readonly property int fontSize: 14        // px
    readonly property int iconFontSize: 15    // px
    readonly property int powerIconFontSize: 17  // px

    // Type scale for drawer/popup text. Icon glyph sizes stay local to their control.
    readonly property int popupTitleSize: 15
    readonly property int popupBodySize: 12
    readonly property int popupCaptionSize: 11
    readonly property int popupMicroSize: 10

    // Bar metrics (px)
    readonly property int barHeight: 30
    readonly property int pillHeight: 26
    readonly property int pillPaddingH: 13
    readonly property int moduleSpacing: 5

    // Motion — Material 3 expressive. Curves are in `easing.bezierCurve` form
    // (two control points + the end point).
    readonly property var curveDecel: [0.05, 0.7, 0.1, 1.0, 1, 1]     // emphasized decelerate: entries
    readonly property var curveAccel: [0.3, 0.0, 0.8, 0.15, 1, 1]     // emphasized accelerate: exits
    readonly property var curveFade: [0.34, 0.80, 0.34, 1.00, 1, 1]   // soft decelerate: fade-ins
    readonly property var curveSpring: [0.42, 1.67, 0.21, 0.90, 1, 1] // overshoot: spatial moves
    readonly property int transitionDuration: 300   // pill colour state
    readonly property int stateDuration: 200        // on/off state inside drawers
    readonly property int hoverDuration: 150        // hover tints
    readonly property int springDuration: 350
    readonly property int pulseDuration: 800        // half an attention pulse (in or out)
    readonly property int drawerOpenDuration: 300
    readonly property int drawerCloseDuration: 220

    // Bar surface — translucent so a Hyprland blur layer shows through
    readonly property color barBg: alpha(crust, 0.40)
    readonly property color barBorder: alpha(surface0, 0.9)

    // Covers the wallpaper in focus mode.
    readonly property color blackout: "#000000"

    // Module pills: outline style — accent lives in border and text
    readonly property real pillRadius: 7
    function pillBg(accent: color, neutral: bool): color {
        return neutral ? alpha(surface0, 0.35) : alpha(accent, 0.1);
    }
    function pillFg(accent: color, neutral: bool): color {
        return neutral ? text : accent;
    }
    function pillBorder(accent: color, neutral: bool): color {
        return neutral ? alpha(overlay0, 0.5) : alpha(accent, 0.75);
    }

    // Workspace buttons
    readonly property color wsIdleBg: pillBg(text, true)
    readonly property color wsActiveBg: alpha(lavender, 0.12)
    readonly property color wsActiveFg: lavender
    readonly property color wsActiveBorder: alpha(lavender, 0.75)
    readonly property real wsRadius: 6

    // Popup / tooltip surfaces — same translucent crust as the bar, set off by a border.
    readonly property color popupBg: barBg
    readonly property color popupBorder: surface1
    readonly property real popupRadius: 12
    readonly property int tooltipTopGap: 6   // clearance between the bar and the tooltip body

    // Cards inside popups
    readonly property color cardBg: alpha(surface0, 0.25)
    readonly property color cardHoverBg: alpha(surface1, 0.45)
    readonly property color cardBorder: alpha(overlay0, 0.55)
    readonly property real cardRadius: 8
    readonly property color divider: alpha(overlay0, 0.25)
    readonly property color meterTrack: alpha(surface2, 0.45)

    // Small tinted chips inside popups (badges, toggles, tags).
    function chipBg(tint: color, active: bool): color {
        return active ? alpha(tint, 0.1) : alpha(surface0, 0.35);
    }
    function chipFg(tint: color, active: bool): color {
        return active ? tint : subtext0;
    }
    function chipBorder(tint: color, active: bool): color {
        return active ? alpha(tint, 0.75) : alpha(overlay0, 0.5);
    }

    // Drawer shape + neon seam trim (BarDrawer / EdgeDrawer)
    readonly property int drawerFlareRadius: 1    // concave fillet at the bar
    readonly property int drawerBottomRadius: 8   // convex free corners
    readonly property int drawerSideMargin: 10    // blur breathing room, sides
    readonly property int drawerBottomMargin: 16  // blur breathing room, below
    readonly property real drawerSeamLine: 1.5    // crisp accent core height
    readonly property real drawerSeamLineAlpha: 0.6
    readonly property real drawerSeamGlow: 4      // soft glow bleed height
    readonly property real drawerSeamGlowAlpha: 0.28

    // Calendar drawer (continuous Monday-first month strip)
    readonly property int calDayCellWidth: 34
    readonly property int calCellHeight: 28
    readonly property int calWeekColWidth: 30
    readonly property int calCellSpacing: 2
    readonly property int calMonthGap: 10
    readonly property real calCellRadius: 6
    readonly property color calHeaderFg: subtext0
    readonly property color calWeekNumFg: overlay0
    readonly property color calDayFg: text
    readonly property color calAdjacentFg: overlay0
    readonly property color calWeekendBg: alpha(surface2, 0.22)
    function calTodayBg(accent: color): color { return alpha(accent, 0.20); }
    function calTodayBorder(accent: color): color { return alpha(accent, 0.85); }

    // Notification toasts — transient popups stacked top-right below the bar.
    readonly property int notifWidth: 380
    readonly property int notifGap: 8          // between stacked toasts
    readonly property int notifEdgeGap: 8      // inset from the bar / screen edge
    readonly property int notifPadding: 13
    readonly property int notifIconSize: 30
    // Older toasts are expired early past this many, so a burst can't run the
    // stack off the screen.
    readonly property int notifMaxVisible: 5
    // Accent per freedesktop urgency (Low=0, Normal=1, Critical=2).
    function notifAccent(urgency: int): color {
        switch (urgency) {
            case 2: return red;       // Critical
            case 0: return overlay2;  // Low
            default: return mauve;    // Normal
        }
    }

    // The clock follows LC_TIME.
    readonly property var dateLocale: {
        const lc = Quickshell.env("LC_TIME") || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "";
        return lc ? Qt.locale(lc.split(".")[0]) : Qt.locale();
    }
}
