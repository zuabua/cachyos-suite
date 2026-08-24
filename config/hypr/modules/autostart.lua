hl.on("hyprland.start", function()
  hl.exec_cmd("cozy-shell")
  hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
end)

