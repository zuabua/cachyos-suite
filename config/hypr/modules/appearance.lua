hl.config({
  general = {
    gaps_in = 6,
    gaps_out = 14,
    border_size = 2,
    resize_on_border = true,
    allow_tearing = false,
    layout = "dwindle",
    col = {
      active_border = {
        colors = { "rgba(d08b68ee)", "rgba(9caf88dd)" },
        angle = 45,
      },
      inactive_border = "rgba(675d5a88)",
    },
  },
  decoration = {
    rounding = 14,
    rounding_power = 2.4,
    active_opacity = 1.0,
    inactive_opacity = 0.96,
    shadow = {
      enabled = true,
      range = 18,
      render_power = 3,
      color = 0x66120f12,
    },
    blur = {
      enabled = true,
      size = 8,
      passes = 3,
      vibrancy = 0.12,
    },
  },
  animations = { enabled = true },
  dwindle = { preserve_split = true },
  misc = {
    disable_hyprland_logo = true,
    force_default_wallpaper = 0,
  },
})

hl.curve("cozyEase", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("cozySpring", {
  type = "spring",
  mass = 1,
  stiffness = 150,
  dampening = 20,
})

hl.animation({ leaf = "global", enabled = true, speed = 7, bezier = "cozyEase" })
hl.animation({ leaf = "windows", enabled = true, speed = 5, spring = "cozySpring" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 5, spring = "cozySpring", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7, bezier = "cozyEase", style = "popin 96%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, spring = "cozySpring", style = "slide" })
hl.animation({ leaf = "layers", enabled = true, speed = 6, bezier = "cozyEase" })
hl.animation({ leaf = "fade", enabled = true, speed = 7, bezier = "cozyEase" })

hl.layer_rule({
  name = "cozy-shell-glass",
  match = { namespace = "cozy-shell" },
  blur = true,
  blur_popups = true,
  ignore_alpha = 0.18,
})
