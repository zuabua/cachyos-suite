local host = require("modules.host")

local function bool_value(value, fallback)
  if value == nil or value == "" then return fallback end
  return value == "true"
end

hl.config({
  input = {
    kb_layout = host.COZY_KB_LAYOUT or "dk",
    follow_mouse = 1,
    sensitivity = tonumber(host.COZY_POINTER_SENSITIVITY) or 0,
    accel_profile = bool_value(host.COZY_POINTER_ACCELERATION, true) and "adaptive" or "flat",
    touchpad = {
      natural_scroll = bool_value(host.COZY_TOUCHPAD_NATURAL_SCROLL, true),
      tap_to_click = bool_value(host.COZY_TOUCHPAD_TAP_TO_CLICK, true),
    },
  },
})

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("TERMINAL", "kitty")
-- Qt's GTK platform bridge gives widget-based Qt applications the same dark
-- palette, fonts, and icons as GTK without imposing a separate theme engine.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
