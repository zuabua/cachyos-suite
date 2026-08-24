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

return host

