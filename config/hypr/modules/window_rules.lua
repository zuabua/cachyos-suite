-- Frosting is deliberately opt-in. Work surfaces can borrow color and depth
-- from the wallpaper, while browsers, video players, games, and unknown apps
-- remain fully opaque unless explicitly added here.

-- Kitty already renders only its background at 92% opacity, preserving crisp
-- text. This rule ensures Hyprland blurs what is visible through that surface
-- without multiplying another whole-window opacity on top.
hl.window_rule({
  name = "cozy-frosted-kitty",
  match = { class = "kitty" },
  opacity = "1.0 override 0.96 override 1.0 override",
  no_blur = false,
})

hl.window_rule({
  name = "cozy-dropterm",
  match = { class = "cozy-dropterm" },
  float = true,
  size = { "monitor_w * 0.82", "monitor_h * 0.68" },
  center = true,
  workspace = "special:cozy-terminal silent",
  persistent_size = true,
  animation = "popin 90%",
  opacity = "1.0 override 0.97 override 1.0 override",
  rounding = 16,
  no_blur = false,
})

local frosted_apps = {
  { name = "thunar", class = "(thunar|Thunar)" },
  { name = "pavucontrol", class = "(pavucontrol|org\\.pulseaudio\\.pavucontrol)" },
  { name = "blueman", class = "(blueman-manager|Blueman-manager)" },
  { name = "network-connections", class = "(nm-connection-editor|org\\.gnome\\.nm-connection-editor)" },
}

for _, app in ipairs(frosted_apps) do
  hl.window_rule({
    name = "cozy-frosted-" .. app.name,
    match = { class = app.class },
    opacity = "0.96 override 0.92 override 1.0 override",
    no_blur = false,
  })
end

local opaque_media = {
  { name = "firefox", class = "(firefox|Firefox)" },
  { name = "vlc", class = "(vlc|VLC)" },
  { name = "mpv", class = "(mpv|MPV)" },
  { name = "celluloid", class = "(io\\.github\\.celluloid_player\\.Celluloid|Celluloid)" },
}

for _, app in ipairs(opaque_media) do
  hl.window_rule({
    name = "cozy-opaque-" .. app.name,
    match = { class = app.class },
    opacity = "1.0 override 1.0 override 1.0 override",
    no_blur = true,
    opaque = true,
  })
end

-- The Quick Settings window-placement page writes opt-in per-application
-- rules here. A missing file is the normal first-run state.
local config_home = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
local generated_rules = config_home .. "/cozy/generated/window-rules.lua"
local generated_chunk = loadfile(generated_rules)
if generated_chunk then
  local ok, error_message = pcall(generated_chunk)
  if not ok then
    print("cozy: could not load generated window rules: " .. tostring(error_message))
  end
end
