-- ALT avoids collisions with the parent compositor in a nested session.
local mod = os.getenv("COZY_MOD") or "SUPER"
local nested = os.getenv("COZY_NESTED") == "1"
local directions = {
  h = "l",
  j = "d",
  k = "u",
  l = "r",
  left = "l",
  down = "d",
  up = "u",
  right = "r",
}

for key, direction in pairs(directions) do
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }), {
    description = "Focus " .. direction,
  })
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.swap({ direction = direction }), {
    description = "Swap window " .. direction,
  })
end

local resize = {
  h = { x = -40, y = 0 },
  j = { x = 0, y = 40 },
  k = { x = 0, y = -40 },
  l = { x = 40, y = 0 },
  left = { x = -40, y = 0 },
  down = { x = 0, y = 40 },
  up = { x = 0, y = -40 },
  right = { x = 40, y = 0 },
}

for key, delta in pairs(resize) do
  hl.bind(mod .. " + CTRL + " .. key, hl.dsp.window.resize({
    x = delta.x,
    y = delta.y,
    relative = true,
  }), { repeating = true, description = "Resize window" })
end

for workspace = 1, 10 do
  local key = workspace % 10
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = workspace }), {
    description = "Open workspace " .. workspace,
  })
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({
    workspace = workspace,
    follow = false,
  }), { description = "Move window to workspace " .. workspace })
end

hl.bind(mod .. " + Q", hl.dsp.exec_cmd("kitty"), { description = "Open terminal" })
hl.bind(mod .. " + E", hl.dsp.exec_cmd("thunar"), { description = "Open files" })
hl.bind(mod .. " + C", hl.dsp.window.close(), { description = "Close window" })
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Fullscreen" })
hl.bind(mod .. " + SHIFT + V", hl.dsp.window.float(), { description = "Toggle floating" })
hl.bind(mod .. " + G", hl.dsp.window.center(), { description = "Center floating window" })
hl.bind(mod .. " + SHIFT + G", hl.dsp.window.pin(), { description = "Pin floating window" })

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("CTRL + ALT + L", hl.dsp.exec_cmd("hyprlock"), { description = "Lock session" })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 2%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"), { locked = true, repeating = true })

if nested then
  hl.bind(mod .. " + ESCAPE", hl.dsp.exit(), {
    description = "Exit nested Cozy session",
  })
end
