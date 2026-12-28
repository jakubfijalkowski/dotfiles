hl.config({
  input = {
    kb_layout = "pl",
    follow_mouse = 2,
    -- With click-to-focus (follow_mouse = 2), the click that focuses a window
    -- only focuses it and is not passed on to the app.
    swallow_focus_click = true,
    -- Touchpads only: the content follows the fingers. Mouse wheels keep the
    -- traditional direction.
    touchpad = {
      natural_scroll = true,
    },
  },
})
