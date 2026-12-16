-- Starts the Omarchy shell with the matching loading screen. Loaded by
-- ~/.config/hypr/hyprland.lua before Omarchy's defaults, whose autostart runs
-- omarchy-launch-shell by name.
local launch = "/usr/local/share/omarchy-gatekeeper/loading/launch-shell"
local file = io.open(launch)
if file then
  file:close()
  local exec_cmd = hl.exec_cmd
  hl.exec_cmd = function(command, ...)
    if command == "omarchy-launch-shell" then command = launch end
    return exec_cmd(command, ...)
  end
end
