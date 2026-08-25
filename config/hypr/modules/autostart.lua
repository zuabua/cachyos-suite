hl.on("hyprland.start", function()
  -- The nested development launcher starts Quickshell itself after discovering
  -- the child compositor's socket and Wayland display.
  if os.getenv("COZY_NESTED") == "1" then
    return
  end

  local project_root = os.getenv("COZY_PROJECT_ROOT")
  if project_root and project_root ~= "" then
    hl.exec_cmd(string.format("%q", project_root .. "/bin/cozy-shell"))
  else
    hl.exec_cmd("cozy-shell")
  end

  hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
end)
