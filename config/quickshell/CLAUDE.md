# QuickShell bar

A QuickShell (Wayland/Hyprland) status bar for the DP-1 monitor, styled as a
Catppuccin Mocha "Neon" outline look: dark translucent bar, pills that carry
their module's color in border and text, and a matching translucent popup
that drops open just below its pill. The bar and popups are deliberately
translucent so a Hyprland blur layer shows through (see Managing).

Runs with `qs` (config auto-discovered via `~/.config/quickshell`), started
by Hyprland autostart. QuickShell **hot-reloads on file save** — do not
restart it to apply changes. If a reload ever wedges the scene (rare, after
structural changes), `touch shell.qml` to force another reload cycle.

**Never launch a second `qs` yourself.** A bad config does not kill
Quickshell — it keeps the last good scene and logs the error (`qs log`), then
picks up the fix on the next save. The autostart process runs as
`/usr/bin/quickshell`, so `pgrep -a qs` won't show it — check with
`pgrep -a quickshell`.

## Layout

- `shell.qml` → `Bar.qml` (the panel window + module layout),
  `NotificationOverlay.qml` (the transient toast stack) and
  `FocusBackdrop.qml` (the black layer over the wallpaper in focus mode)
- `Theme.qml` — singleton: palette, fonts, metrics, all style tokens
- `Notifs.qml` — singleton: the freedesktop notification server, do-not-disturb
  state, and the live-toast list
- `FocusMode.qml` — singleton: the off / quiet / focus mode behind the bell pill
- `Icons.qml` — singleton: shared app-icon resolution (memoizes hits; misses
  are retried since desktop entries scan in asynchronously)
- `Time.qml` — singleton: the one shared `SystemClock` (clock pills, calendar)
- `Screens.qml` — singleton: which monitor the shell lives on; every window
  but the focus backdrop (one per monitor) resolves its `screen` through
  `Screens.primary`
- `Apps.qml` — singleton: launching apps (`launch` / `launchEntry`, through
  `uwsm-app`) and finding/focusing their windows (`findWindow` / `focus`,
  loose name ↔ appId matching; `followNextActivation` jumps to the window a
  notification action raises)
- `components/` — building blocks: `BarPill` (a module pill), `BarDrawer` /
  `EdgeDrawer` (shade drawers that flow out of the bar — thin window wrappers
  around the shared `DrawerSurface`; outlines + seam painting live in
  `drawerShapes.js`), `BarTooltip`, `NotificationToast`, `Card`,
  `DrawerHeader` (badge + title + status line + controls), `ExpandHeader` (chevron row
  toggling an `ExpandArea`), `SectionLabel` (small-caps group caption),
  `ActionButton` (tinted footer button), `IconButton` (glyph button, borderless
  unless `outlined`),
  `RefreshButton` (header refresh that turns into a spinner while busy),
  `StyledSlider` (the shared slider look), `TextBox` (single-line text field),
  `ExpandArea`, `Spinner`,
  `Toggle` (header on/off switch), `ActionCard` (badge + label + detail row,
  clickable or with its own buttons), `CopyButton`, `TailscaleMark` (the
  drawn logo)
- `modules/` — one file per bar module (workspaces, clock, volume, …)

## Rules to preserve

- **Comment the why, never the what.** A comment earns its place only by
  saying something the code can't — a constraint, a gotcha, the reason behind
  a non-obvious choice. Keep them terse (a line or two, dense). Don't restate
  the mechanics the next line already shows, and don't add preamble; if a
  comment only narrates what the code does, delete it. The surviving comments
  after the `Strip unnecessary comments` commit set the bar — match that
  density, not a paragraph per function.
- **All styling flows through `Theme.qml`.** Modules declare an `accent`
  color (plus `neutral` for their inactive state) and `BarPill`/`Theme`
  decide how it renders. Never hardcode colors or metrics in modules. Reuse
  `Card` / `DrawerHeader` / `ExpandHeader` in drawers rather than restyling
  the same rectangle inline. A button in a `DrawerHeader` is an `outlined`
  `IconButton` (or `RefreshButton`) in the drawer's accent.
- **Launch apps through `Apps.launch`** (or `Apps.launchEntry`), never a bare
  `Quickshell.execDetached` — it goes via `uwsm-app`, so the app gets its own
  systemd scope instead of living in the shell's. Plain commands (`wpctl`,
  `systemctl`, session actions) still use `execDetached`.
- **Fonts live only in `Theme.qml`.** Text is Iosevka; icon glyphs are pinned
  per origin: Material Design Icons for supplementary-plane codepoints
  (U+F0000+), Symbols Nerd Font for BMP private-use ones.
- **Write icon characters as `\u{...}` escapes, never as literals** —
  private-use literals silently corrupt when files pass through tooling.
- **Pill widths must stay even integers** (see `BarPill.implicitWidth`), and
  every visible item in the bar's right row needs an integer width. This keeps
  the popup centered on its pill: xdg popups are placed in whole pixels, so a
  fractional or odd-width pill shifts the popup by a pixel.
- **New popups are drawers** — reuse `BarDrawer` (drops below its pill) or
  `EdgeDrawer` (top-right corner). They flow out of the bar rather than
  floating below it: their top edge meets the bar and they open like a shade.
  Each takes a `required` `accent` (the launching module's colour), painted as
  a neon seam trim (crisp core + soft glow) along that top edge — this both
  masks the faint blur-mismatch line where two translucent surfaces meet and
  makes the drawer read as the pill's colour flowing out. Every instance must
  pass `accent`. A click anywhere outside the drawer — including on the bar
  or the launching pill — dismisses it via `HyprlandFocusGrab`; the grab
  holds only the drawer itself. It also gives the drawer the keyboard, so Esc
  closes it (`DrawerSurface`'s `Shortcut`). Shape + seam tokens live in `Theme`
  (`drawer*`), the seam painting in `components/drawerShapes.js`.
- **Notifications are transient toasts, not a panel.** `Notifs` runs the
  freedesktop server (no on-disk persistence, no control-center) and feeds a
  *local* `ListModel` to `NotificationOverlay`; drive the toast Repeater from
  that, never straight from the server's `trackedNotifications` — removing a
  non-tail entry there rebuilds every delegate and flashes the just-closed
  toast. The overlay is a **fixed-size** masked layer surface that never
  resizes as toasts come and go: they reflow *within* it (resizing the surface
  per toast visibly jitters the stack). A toast slides in from the right,
  auto-dismisses after its lifetime (the sender's expiry, else the
  `Notifs`-configured default), and on close collapses its own height so the
  rest slide up. Each toast holds a `RetainableLock` on its notification: a
  closed one (sender close, or a non-resident action invoke) is freed at
  once, and the lock keeps it alive until the exit animation ends. Past
  `Theme.notifMaxVisible` the oldest expire early; while a corner `EdgeDrawer`
  or the mode menu is out the stack hides and its timers pause
  (`Notifs.hold`), since they share the top-right corner. **Every toast expires, urgency included** — Chrome maps a web
  notification's `requireInteraction` to `urgency=critical`, so exempting
  critical left half the stack immortal; urgency shows in colour only, via
  `Theme.notifAccent`. Left-click on the card invokes the sender's *default*
  action; any other actions render as accent chips below the body. Alongside the toasts, `Notifs` also keeps a
  bounded in-memory `historyModel` ring (field copies of the last ~20, newest
  first — the live objects are freed once untracked) that the mode menu's
  "Recent" pager (`RecentNotifications`) reads; it is not persisted and clears on reload.
- **Focus mode's only state is the `focus` tag on Hyprland's windows**, so it
  survives a reload of either side: `hypr/conf/focusmode.lua` tags and hides,
  `FocusMode` reads the tags back and calls it through `hyprctl eval`. Don't
  mirror the picked windows in QML. Hidden windows can't be activated, so
  `Apps.focus` shows one before jumping to it. It holds do-not-disturb on, so change that
  only through `Notifs.setDnd`, which does nothing meanwhile.
- **Popups have no drop shadow, by design** — depth comes from the translucent
  fill plus the border under the Hyprland blur. Don't add one: `MultiEffect`
  / `DropShadow` resample the whole surface and fatten the 1px border. The
  transparent margins around the drawer body are only breathing room for the
  seam glow and the blur, not shadow space.
- **Motion uses the Material 3 expressive tokens in `Theme`**:
  `curveSpring` for spatial moves, `curveDecel` / `curveAccel` for entries /
  exits, `curveFade` for fade-ins, and the `*Duration` tokens (hover, state,
  spring, drawer open/close). Use the tokens, not literal curves.
- **Never add a new inline `component` to a file that is already loaded.**
  On hot reload this Quickshell/Qt (6.12) fails with "`X` is not a type"
  even for an empty one; editing or removing existing inline components is
  fine. Put the new component in its own file (as `AudioDeviceCard.qml`).
- Behaviors that must keep working: module actions (clicks, wheel scrolling),
  the calendar drawer (wheel over the pill or the calendar shifts months,
  middle click resets to the current month), locale-aware date via `LC_TIME`,
  and the custom scripts in `~/.local/bin` (`check-updates`, `claude-usage`,
  `codex-usage`, `pkgs`, `yubikey-touch-requester`). The YubiKey pill reads
  `yubikey-touch-detector`'s socket directly; the script only names who
  asked for the touch and snapshots their process chains for the drawer.
- **The Tailscale pill reads `tailscale status --json`**, polled only while
  its drawer is open. Otherwise it's re-read when `tailscale debug watch-ipn`
  prints anything, with peer updates turned off, so only this machine's own
  state wakes it; never parse the watch itself, its format is unstable. It
  hides where the binary is missing (bootstrap leaves Tailscale out).
  Switching on/off needs `sudo tailscale set --operator=$USER` once per
  machine; `up` must stay free of flags, or Tailscale demands every
  non-default setting be repeated.
  `Taildrop` keeps `tailscale file get --loop` running to move incoming files
  to the downloads folder; test it without a second device by `curl -T`-ing a
  file to this machine's own `PeerAPIURL` + `/v0/put/<name>`.
- **The agent usage pill (`AgentUsage`) is Omarchy's agents panel in
  small**: one robot glyph for every coding agent, a `UsageCollector` per
  agent running its `~/.local/bin/<agent>-usage` script, which prints one
  JSON record (the shape is in `claude-usage`'s docstring). Adding an agent
  means a script printing that record, plus a `UsageCollector` in the pill.
  No collector ever renews a login itself:
  - `claude-usage` asks the undocumented `api/oauth/usage` endpoint (what
    Claude Code's `/usage` reads) with the token in
    `~/.claude/.credentials.json`, and never refreshes it: that would rotate
    the refresh token out from under Claude Code. A lapsed token shows as
    `paused` until Claude Code renews it. The endpoint 429s readily, so keep
    polls ≥ 5 min; the script caches in `~/.cache/claude-usage/` and honours
    `Retry-After`.
  - `codex-usage` starts a private `codex -s read-only -a on-request
    app-server` and asks it `account/rateLimits/read` over JSON-RPC (stdio),
    so Codex reads and renews its own login. `codex app-server proxy` to the
    running daemon doesn't answer plain JSON lines, so don't swap to it. Each
    start syncs Codex's plugin list; the script reuses an answer under 60 s
    old (cache in `~/.cache/codex-usage/`).

## Managing

- IPC endpoints (also handy for keybinds and for testing, below): every popup
  exposes a `toggle` on its module's target —
  `qs ipc call bluetooth toggle`, `qs ipc call updates toggle`,
  `qs ipc call audio toggle`, `qs ipc call mpris toggle`,
  `qs ipc call calendar toggle`, `qs ipc call power toggle`,
  `qs ipc call focus toggle` (the notification / focus mode menu),
  `qs ipc call brain toggle` (the Claude-in-`~/MyBrain` launcher, plus the
  active tasks from `brain work list --active`),
  `qs ipc call yubikey toggle` (only while a touch request is showing),
  `qs ipc call units toggle` (only while a unit has failed),
  `qs ipc call pkgs toggle` (only while a package in `~/.dotfiles/pkgs`
  needs a hand), `qs ipc call agents toggle` (the agent usage drawer;
  only while Claude Code or Codex is signed in),
  `qs ipc call tailscale toggle` (only where Tailscale is installed),
  `qs ipc call battery toggle` (the power profile picker; only where
  tlp-pd or power-profiles-daemon runs; switching with the charger is TLP's
  job, see `etc/tlp.d`),
  `qs ipc call tray menu <index>` (the nth tray icon's menu drawer) — plus
  `qs ipc call bluetooth connect <name>|disconnect <name>`,
  `qs ipc call battery profile power-saver|balanced|performance` (what a click in
  the picker does),
  `qs ipc call tailscale up|down|refresh`, `qs ipc call tailscale ssh <name>`,
  `qs ipc call tailscale send <name> <path>` (an empty path opens the picker),
  `qs ipc call focus off|quiet|focus` (`focus` opens the window picker; while
  the mode is on, it shows or hides one more window),
  `qs ipc call mpris playpause|next|previous`, `qs ipc call units refresh`,
  `qs ipc call agents refresh` (forces every agent's usage check),
  `qs ipc call brain refresh` (runs `brain sync`, then relists the tasks),
  `qs ipc call brain vault notes|work` (opens that vault in Obsidian),
  `qs ipc call pkgs refresh` (the `pkgs` script calls it after a build or
  drop) and `qs ipc call updates refresh` (wired to a pacman hook,
  `etc/pacman.d/hooks/99-refresh_updates.hook`, for instant update-count
  refreshes). Notifications expose
  `qs ipc call notifs dismissAll|dismissLast|activateLast|toggleDnd` and
  `qs ipc call notifs dnd <on|off>` — all but `dnd` are bound to keys in
  Hyprland (`conf/keybindings.lua`).
- **Testing interactive changes is a do → screenshot → undo cycle** — never
  just eyeball the code. Save the file (it hot-reloads; give it a second),
  drive the state you want to inspect, capture it, then reverse the action so
  the bar is left exactly as the user had it. For popups this is:
  1. **Do** — open it via IPC, e.g. `qs ipc call audio toggle`. Prefer IPC
     over faking a click; it's the same code path and works headless.
  2. **Wait** — the open spring and size-morph run ~350ms, so `sleep 0.5`
     before capturing or you'll photograph a mid-animation frame.
  3. **Screenshot** — `grim -o DP-1 out.png`, then Read the PNG. Capture the
     whole DP-1 output, not a region: popups are xdg-popups that extend past
     their pill. hyprshot hangs on its clipboard step, and nothing can be
     captured while hyprlock is up.
  4. **Undo** — `qs ipc call audio toggle` again to close it. Leave no popup
     open behind you. (Tooltips and other hover-only states have no IPC
     toggle — reverse those by whatever means opened them.)
- **No mouse manipulation from here.** Claude cannot move the cursor, hover,
  click, or otherwise drive the pointer — anything that only surfaces on hover
  (tooltips, the toast close ×, hover chips) can't be captured headless. When a
  change can only be verified by mousing over something, stop and ping the
  operator to drive it and confirm, rather than guessing from the code.
- Blur is configured in Hyprland, not here. The bar is a layer surface with
  namespace `quickshell`; its popups/tooltips are xdg-popups of that same
  layer (not their own surfaces), so `blur` alone won't reach them:
  `layerrule = blur, quickshell` + `layerrule = blurpopups, quickshell`, plus
  an `ignorealpha` below the surface alpha to spare the transparent margins.
  Re-derive the live namespace with `hyprctl layers`.
