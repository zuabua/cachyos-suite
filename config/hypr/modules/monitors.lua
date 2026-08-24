local host = require("modules.host")

local function add_monitor(prefix)
  local output = host[prefix .. "_MONITOR"]
  if not output or output == "" then
    return
  end

  hl.monitor({
    output = output,
    mode = host[prefix .. "_MODE"] or "preferred",
    position = host[prefix .. "_POSITION"] or "auto",
    scale = tonumber(host[prefix .. "_SCALE"]) or host[prefix .. "_SCALE"] or 1,
  })
end

add_monitor("COZY_PRIMARY")
add_monitor("COZY_SECONDARY")

-- Safe fallback for the VM, hot-plugged displays, and an unconfigured first run.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

