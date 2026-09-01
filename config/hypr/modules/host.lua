local host = {}
local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local file = io.open(config_home .. "/cozy/host.env", "r")

if file then
  for line in file:lines() do
    local key, value = line:match("^([%w_]+)=(.*)$")
    if key then
      host[key] = value
    end
  end
  file:close()
end

-- Launchers may override machine values for isolated development sessions.
local override_keys = {
  "COZY_PRIMARY_MONITOR",
  "COZY_SECONDARY_MONITOR",
  "COZY_PRIMARY_MODE",
  "COZY_SECONDARY_MODE",
  "COZY_PRIMARY_POSITION",
  "COZY_SECONDARY_POSITION",
  "COZY_PRIMARY_SCALE",
  "COZY_SECONDARY_SCALE",
  "COZY_PRIMARY_WORKSPACE_COUNT",
  "COZY_SINGLE_MONITOR_WORKSPACE_COUNT",
}

for _, key in ipairs(override_keys) do
  local value = os.getenv(key)
  if value ~= nil then
    host[key] = value
  end
end

return host
