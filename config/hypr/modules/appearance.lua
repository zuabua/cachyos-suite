local border_theme = {
  active = "rgba(d08b68ee)",
  secondary = "rgba(9caf88dd)",
  inactive = "rgba(5f515088)",
}

local config_home = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
local theme_chunk = loadfile(config_home .. "/cozy/generated/hyprland-colors.lua")
if theme_chunk then
  local ok, generated = pcall(theme_chunk)
  if ok and type(generated) == "table" then
    border_theme = generated
  end
end

local interface_style = { rounding = 12, top_inset = 40 }
local style_chunk = loadfile(config_home .. "/cozy/generated/hyprland-style.lua")
if style_chunk then
  local ok, generated = pcall(style_chunk)
  if ok and type(generated) == "table" and type(generated.rounding) == "number"
      and type(generated.top_inset) == "number" then
    interface_style = generated
  end
end

hl.config({
  general = {
    gaps_in = 4,
    gaps_out = { top = 8 + interface_style.top_inset, right = 8, bottom = 8, left = 8 },
    border_size = 2,
    resize_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
    col = {
      active_border = {
        -- Lit from the top-left corner, fading along the glass edge.
        colors = { border_theme.active, border_theme.inactive },
        angle = 50,
      },
      inactive_border = border_theme.inactive,
    },
  },
  decoration = {
    rounding = interface_style.rounding,
    rounding_power = 2.4,
    active_opacity = 1.0,
    inactive_opacity = 0.96,
    shadow = {
      enabled = true,
      range = 18,
      render_power = 3,
      color = 0x80000000,
      color_inactive = 0x40000000,
    },
    blur = {
      enabled = true,
      size = 7,
      passes = 3,
      vibrancy = 0.2,
      popups = true,
    },
  },
  animations = { enabled = true },
  dwindle = { preserve_split = true },
  misc = {
    disable_hyprland_logo = true,
    force_default_wallpaper = 0,
  },
})

hl.curve("expoOut", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("smoothInOut", { type = "bezier", points = { { 0.45, 0.05 }, { 0.55, 0.95 } } })

hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, bezier = "expoOut", style = "popin 94%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1, bezier = "expoOut", style = "popin 96%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2, bezier = "expoOut" })

hl.animation({ leaf = "fade", enabled = true, speed = 2, bezier = "expoOut" })
hl.animation({ leaf = "fadeShadow", enabled = true, speed = 2, bezier = "expoOut" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 3, bezier = "smoothInOut" })

hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "smoothInOut" })

hl.animation({ leaf = "workspaces", enabled = false })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2, bezier = "expoOut", style = "slidefadevert -50%" })

hl.animation({ leaf = "layers", enabled = true, speed = 1, bezier = "expoOut", style = "fade" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 1, bezier = "expoOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1, bezier = "expoOut", style = "fade" })

-- The island animates itself out of the clock; a compositor fade would fight it.
hl.layer_rule({
  name = "cozy-island-motion",
  match = { namespace = "cozy-island" },
  no_anim = true,
})

-- Frost only the glass itself: the threshold sits above the scrim and shadow.
hl.layer_rule({
  name = "cozy-glass",
  match = { namespace = "cozy-(bar|island|overview|launcher-flat|clipboard-flat|wallpapers-flat|inbox-flat|keybinds-flat|settings-flat)" },
  blur = true,
  blur_popups = true,
  ignore_alpha = 0.6,
})
