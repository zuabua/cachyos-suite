-- Cozy desktop entrypoint for Hyprland 0.55+.
-- Machine-specific values live in ~/.config/cozy/host.env.

require("modules.monitors")
require("modules.appearance")
require("modules.window_rules")
require("modules.input")
require("modules.workspaces")
require("modules.bindings")
require("modules.autostart")
