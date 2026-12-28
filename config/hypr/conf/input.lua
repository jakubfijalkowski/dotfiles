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
      -- Half the default scroll speed.
      scroll_factor = 0.5,
      -- Press with one finger for left click, two for right, three for middle,
      -- wherever they are on the pad (no right-click corner).
      clickfinger_behavior = true,
    },
  },
  gestures = {
    -- Finger travel for a full workspace swipe; twice the default, so half the speed.
    workspace_swipe_distance = 600,
  },
})

-- Three-finger horizontal swipe: previous/next workspace on the current monitor.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
