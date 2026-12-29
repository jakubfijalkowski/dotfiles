-- Hyprland configuration (Lua).
-- See https://wiki.hypr.land/configuring/
--
-- The configuration is split into multiple files under conf/ and pulled in
-- with require().

require("conf/monitors")
require("conf/input")
require("conf/looknfeel")
require("conf/windowrule")
require("conf/focusmode")
require("conf/keybindings")
require("conf/autostart")

-- Last, so that it can override anything above.
require("conf/host")
