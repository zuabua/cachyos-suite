local host = require("modules.host")
local primary = host.COZY_PRIMARY_MONITOR
local secondary = host.COZY_SECONDARY_MONITOR

if primary and primary ~= "" then
  for workspace = 1, 5 do
    hl.workspace_rule({
      workspace = tostring(workspace),
      monitor = primary,
      default = workspace == 1,
    })
  end
end

if secondary and secondary ~= "" then
  for workspace = 6, 10 do
    hl.workspace_rule({
      workspace = tostring(workspace),
      monitor = secondary,
      default = workspace == 6,
    })
  end
end

