-- Focus mode: once a window is tagged "focus", all untagged ones go transparent
-- over QuickShell's black backdrop. The tags are the only state, so it survives
-- a config reload. Driven by the bar (FocusMode.qml) through `hyprctl eval`.
local M = {}

local TAG = "focus"

local function tagged()
  return hl.get_windows({ tag = TAG, mapped = true })
end

local function set_tag(window, on)
  local tag = (on and "+" or "-") .. TAG
  hl.dispatch(hl.dsp.window.tag({ tag = tag, window = "address:" .. window.address }))
end

local function has_tag(window)
  for _, tag in ipairs(window.tags) do
    if tag == TAG then
      return true
    end
  end
  return false
end

-- Loaded after windowrule.lua, so that it wins over the rules there.
local hide = hl.window_rule({
  name = "focus-mode",
  enabled = #tagged() > 0,
  match = { tag = "negative:" .. TAG },

  opacity = "0 override 0 override 0 override",
  -- The pip rule's `opaque` would beat the opacity.
  opaque = false,
  border_color = "rgba(00000000)",
  no_blur = true,
  no_shadow = true,
  -- No typing or clicking into what can't be seen.
  no_focus = true,
})

-- `no_focus` doesn't take focus away from a window that already has it.
local function leave_hidden()
  local active = hl.get_active_window()
  if not active or has_tag(active) then
    return
  end
  local last
  for _, w in ipairs(tagged()) do
    -- Not one elsewhere: focusing it would switch the workspace.
    local here = w.workspace and w.workspace.visible
    if here and (not last or w.focus_history_id < last.focus_history_id) then
      last = w
    end
  end
  if last then
    hl.dispatch(hl.dsp.focus({ window = "address:" .. last.address }))
  end
end

local function apply()
  hide:set_enabled(#tagged() > 0)
  if hide:is_enabled() then
    leave_hidden()
  end
  -- Tag changes have no event of their own; this tells the bar.
  hl.dispatch(hl.dsp.event("focusmode"))
end

-- Lets the user click a window to show, or to hide if it is already shown.
-- Everything is visible meanwhile; cancelling changes nothing.
function M.pick()
  local boxes = {}
  for _, w in ipairs(hl.get_windows({ mapped = true })) do
    local ws = w.workspace
    -- slurp takes the smallest box, which may be a window under a fullscreen one.
    local covered = ws
      and ws.fullscreen_window
      and not w.floating
      and ws.fullscreen_window.address ~= w.address
    if ws and ws.visible and not w.hidden and not covered then
      boxes[#boxes + 1] =
        string.format("'%.0f,%.0f %.0fx%.0f %s'", w.at.x, w.at.y, w.size.x, w.size.y, w.address)
    end
  end
  if #boxes == 0 then
    return
  end

  hide:set_enabled(false)
  hl.exec_cmd(
    "w=$(printf '%s\\n' "
      .. table.concat(boxes, " ")
      .. " | slurp -r -f %l); hyprctl eval \"require('conf/focusmode').toggle('$w')\""
  )
end

function M.toggle(address)
  local window = address ~= "" and hl.get_window("address:" .. address)
  if window then
    set_tag(window, not has_tag(window))
  end
  apply()
end

-- Jumps to a window, showing it first if it is hidden.
function M.show(address)
  local window = hl.get_window("address:" .. address)
  if window then
    set_tag(window, true)
    apply()
    hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
  end
end

function M.clear()
  for _, w in ipairs(tagged()) do
    set_tag(w, false)
  end
  apply()
end

-- Dialogs would otherwise open unseen, and their app would look frozen. Early,
-- as `window.open` comes too late for them to get the focus.
hl.on("window.open_early", function(w)
  if hide:is_enabled() and w.floating then
    set_tag(w, true)
    apply()
  end
end)

-- By now a closed window is out of the list, so closing the last one ends it.
hl.on("window.destroy", function()
  if hide:is_enabled() then
    apply()
  end
end)

return M
