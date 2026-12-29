-- Two Dell P2419H, 24" 1920x1080.
hl.monitor({ output = "DP-2", mode = "preferred", position = "0x0", scale = 1 })
hl.monitor({ output = "HDMI-A-3", mode = "preferred", position = "auto-right", scale = 1 })

for i = 1, 10 do
  hl.workspace_rule({ workspace = tostring(i), monitor = i <= 5 and "DP-2" or "HDMI-A-3" })
end

hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm-app -- slack.desktop")
end)
