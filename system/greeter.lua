-- Hyprland for the login screen, after Omarchy's (default/splash/greeter.lua).
local here = os.getenv("GATEKEEPER_DIR") or "/usr/local/share/omarchy-gatekeeper"
local stock = "/usr/share/omarchy/default/splash/ui/greeter.qml"

hl.config({
  input = {
    kb_layout = os.getenv("OMARCHY_SPLASH_XKBLAYOUT") or "us",
    kb_variant = os.getenv("OMARCHY_SPLASH_XKBVARIANT") or "",
    kb_options = "",
    touchpad = { tap_to_click = true },
  },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(000000)",
    force_default_wallpaper = 0,
    disable_watchdog_warning = true,
  },
  animations = { enabled = false },
  cursor = { inactive_timeout = 3, hide_on_key_press = true },
  ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Keep the boot splash's last frame up until the login window is drawn.
if hl.get_config("misc.startup_hold_layer") ~= nil then
  hl.config({ misc = { startup_hold_layer = "overlay:omarchy-splash" } })
end

-- The desktop's scale for each monitor, as lines of "name scale" that the sync
-- writes. Data, not Lua: the file is the user's, not root's.
local file = io.open("/var/lib/omarchy-gatekeeper/scales", "r")
if file then
  for line in file:lines() do
    local name, scale = line:match("^([%w%-]+) (%d+%.?%d*)$")
    scale = tonumber(scale)
    if name and scale and scale >= 0.5 and scale <= 4 then
      hl.monitor({ output = name, mode = "preferred", position = "auto", scale = scale })
    end
  end
  file:close()
end

-- Omarchy's screen takes over if this one fails to load or crashes. A login
-- that goes through exits with 0.
hl.on("hyprland.start", function()
  hl.exec_cmd("quickshell --path " .. here .. "/login/greeter.qml || quickshell --path " .. stock .. "; hyprctl dispatch 'hl.dsp.exit()'")
end)
