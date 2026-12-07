-- ALT avoids collisions with the parent compositor in a nested session.
local mod = os.getenv("COZY_MOD") or "SUPER"
local nested = os.getenv("COZY_NESTED") == "1"
local project_root = os.getenv("COZY_PROJECT_ROOT")
local helper_root

if project_root and project_root ~= "" then
  helper_root = project_root .. "/bin"
else
  helper_root = (os.getenv("HOME") or "") .. "/.local/bin"
end

local function helper(name, action)
  return string.format("%q", helper_root .. "/" .. name) .. " " .. action
end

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

local direction_names = {
  l = "left",
  d = "down",
  u = "up",
  r = "right",
}

for key, direction in pairs(directions) do
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ direction = direction }), {
    description = "Focus " .. direction_names[direction],
  })
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.swap({ direction = direction }), {
    description = "Swap window " .. direction_names[direction],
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
hl.bind(mod .. " + R", hl.dsp.exec_cmd("cozy-ipc shell launcher toggle"), { description = "Open application launcher" })
hl.bind(mod .. " + TAB", hl.dsp.exec_cmd("cozy-ipc shell overview toggle"), { description = "Show all workspaces" })
hl.bind(mod .. " + V", hl.dsp.exec_cmd("cozy-ipc shell clipboard toggle"), { description = "Open clipboard history" })
hl.bind(mod .. " + W", hl.dsp.exec_cmd("cozy-ipc shell wallpaper toggle"), { description = "Open wallpaper picker" })
hl.bind(mod .. " + period", hl.dsp.exec_cmd("rofimoji --selector fuzzel --action type --typer wtype"), { description = "Open emoji picker" })
hl.bind(mod .. " + F1", hl.dsp.exec_cmd("cozy-ipc shell keybinds toggle"), { description = "Open keybind search" })
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("cozy-ipc shell inbox toggle"), { description = "Open universal inbox capture" })
hl.bind(mod .. " + N", hl.dsp.exec_cmd("cozy-ipc shell notifications toggle"), { description = "Toggle Quiet mode" })
hl.bind(mod .. " + C", hl.dsp.window.close(), { description = "Close window" })
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Fullscreen" })
hl.bind(mod .. " + SHIFT + V", hl.dsp.window.float(), { description = "Toggle floating" })
hl.bind(mod .. " + G", hl.dsp.window.center(), { description = "Center floating window" })
hl.bind(mod .. " + SHIFT + G", hl.dsp.window.pin(), { description = "Pin floating window" })

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window with pointer" })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window with pointer" })

hl.bind("CTRL + ALT + L", hl.dsp.exec_cmd(helper("cozy-idle", "lock")), { description = "Lock session" })
hl.bind("F12", hl.dsp.workspace.toggle_special("cozy-terminal"), { description = "Toggle drop-down terminal" })
hl.bind(mod .. " + F12", hl.dsp.exec_cmd("cozy-mode toggle-game"), { description = "Toggle Game mode" })

hl.bind("PRINT", hl.dsp.exec_cmd(helper("cozy-capture", "full-copy")), { description = "Copy a screenshot of all displays" })
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd(helper("cozy-capture", "annotate")), { description = "Capture and annotate a region" })
hl.bind(mod .. " + P", hl.dsp.exec_cmd(helper("cozy-capture", "region-copy")), { description = "Copy a region screenshot" })
hl.bind(mod .. " + CTRL + P", hl.dsp.exec_cmd(helper("cozy-capture", "region-save")), { description = "Save a region screenshot" })
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd(helper("cozy-capture", "color")), { description = "Pick and copy a screen color" })
hl.bind(mod .. " + SHIFT + O", hl.dsp.exec_cmd(helper("cozy-capture", "ocr")), { description = "Copy Japanese and English text from a screen region" })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(helper("cozy-hardware", "volume-up")), { locked = true, repeating = true, description = "Raise output volume" })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(helper("cozy-hardware", "volume-down")), { locked = true, repeating = true, description = "Lower output volume" })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(helper("cozy-hardware", "volume-mute")), { locked = true, description = "Toggle output mute" })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(helper("cozy-hardware", "microphone-mute")), { locked = true, description = "Toggle microphone mute" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(helper("cozy-hardware", "media-toggle")), { locked = true, description = "Toggle media playback" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(helper("cozy-hardware", "media-toggle")), { locked = true, description = "Toggle media playback" })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(helper("cozy-hardware", "media-next")), { locked = true, description = "Play next media track" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(helper("cozy-hardware", "media-previous")), { locked = true, description = "Play previous media track" })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(helper("cozy-hardware", "brightness-up")), { locked = true, repeating = true, description = "Raise display brightness" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(helper("cozy-hardware", "brightness-down")), { locked = true, repeating = true, description = "Lower display brightness" })

if nested then
  hl.bind(mod .. " + ESCAPE", hl.dsp.exit(), {
    description = "Exit nested Cozy session",
  })
end
