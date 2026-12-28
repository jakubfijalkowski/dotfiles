-- Per-machine overrides: loads conf/hosts/<hostname>.lua if there is one.
-- Only a missing file is skipped; errors inside it are reported as usual.
local file = io.open("/etc/hostname")
local hostname = file and file:read("l")
if file then
  file:close()
end

local module = hostname and "conf/hosts/" .. hostname
if module and package.searchpath(module, package.path) then
  require(module)
end
