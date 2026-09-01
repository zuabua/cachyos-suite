hl.on("hyprland.start", function()
  -- The nested development launcher starts Quickshell itself after discovering
  -- the child compositor's socket and Wayland display.
  if os.getenv("COZY_NESTED") == "1" then
    return
  end

  local project_root = os.getenv("COZY_PROJECT_ROOT")
  local helper_root
  if project_root and project_root ~= "" then
    helper_root = project_root .. "/bin"
    hl.exec_cmd(string.format("%q", project_root .. "/bin/cozy-shell"))
  else
    local home = os.getenv("HOME")
    helper_root = home .. "/.local/bin"
    hl.exec_cmd(string.format("%q", home .. "/.local/bin/cozy-shell"))
  end

  hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
  hl.exec_cmd("uwsm app -s b -- wl-paste --type text --watch cozy-clipboard store")
  hl.exec_cmd("uwsm app -s b -- wl-paste --type image --watch cozy-clipboard store")
  hl.exec_cmd(string.format("uwsm app -s b -- %q daemon", helper_root .. "/cozy-idle"))
  hl.exec_cmd(string.format("uwsm app -s b -- %q daemon", helper_root .. "/cozy-storage"))
  hl.exec_cmd(string.format("uwsm app -s b -- %q daemon", helper_root .. "/cozy-protect"))
end)
