local host = require("modules.host")
local primary = host.COZY_PRIMARY_MONITOR
local secondary = host.COZY_SECONDARY_MONITOR
local primary_count = math.max(1, math.min(10, tonumber(host.COZY_PRIMARY_WORKSPACE_COUNT) or 5))
local dropterm_command = table.concat({
  "uwsm app -- kitty",
  "--class cozy-dropterm",
  "--title 'Cozy Drop-down'",
  "-o tab_bar_style=hidden",
  "-o background_opacity=0.88",
  "-o background_blur=32",
}, " ")

if primary and primary ~= "" then
  for workspace = 1, primary_count do
    hl.workspace_rule({
      workspace = tostring(workspace),
      monitor = primary,
      default = workspace == 1,
    })
  end
end

-- A named special workspace gives the drop-down terminal persistence while
-- hidden and lets Hyprland move it to whichever monitor is currently focused.
-- on_created_empty prevents duplicate Kitty windows and recreates it only if
-- the user deliberately closes the previous terminal.
hl.workspace_rule({
  workspace = "special:cozy-terminal",
  gaps_in = 0,
  gaps_out = 0,
  on_created_empty = dropterm_command,
})

if secondary and secondary ~= "" then
  for workspace = primary_count + 1, 10 do
    hl.workspace_rule({
      workspace = tostring(workspace),
      monitor = secondary,
      default = workspace == primary_count + 1,
    })
  end
elseif primary and primary ~= "" then
  -- With no secondary configured, every workspace remains usable on the
  -- primary display even when the bar intentionally shows a smaller subset.
  for workspace = primary_count + 1, 10 do
    hl.workspace_rule({
      workspace = tostring(workspace),
      monitor = primary,
    })
  end
end
