# Theming Cozy

Cozy treats color and interface character as independent choices:

- A **color scheme** supplies semantic colors used by the shell and supported
  applications. It may be selected manually or generated from a wallpaper.
- An **interface style** controls the shell's geometry, density, glass,
  borders, font families, motion timing, and bar proportions.

This makes combinations such as **Clean + Forest Study** or **Soft + an
automatic wallpaper palette** possible without duplicating either layer.

## Interface styles

Built-in packs live under `styles/`. Personal packs are copied to
`~/.config/cozy/styles/` and override a built-in pack with the same ID. Start
from an existing pack, give it a lowercase hyphenated ID, then install it:

```bash
cozy-theme style-import ./my-style.json
cozy-theme style my-style
```

The required token groups are:

- `radiusSmall`, `radiusMedium`, and `radiusLarge`
- `spaceXs`, `spaceSm`, `spaceMd`, `spaceLg`, and `spaceXl`
- `barHeight` and `barMargin`
- `barFontScale` and optional `barTextOverride`, for style-specific bar
  legibility without changing application typography or the selected palette
- `barIslandAlpha`, `barAccentAlpha`, `barIslandBorderWidth`, and
  `monochromeBar`, which control whether the bar reads as floating islands or
  as one quiet line of information
- `windowRounding`, which carries the selected interface geometry into tiled
  Hyprland windows
- `windowTopInset`, which can leave wallpaper-backed breathing room for a
  zero-reservation floating bar without creating a layer-shell background
- `animationFast` and `animationNormal`, in milliseconds
- `surfaceAlpha`, `raisedAlpha`, `frostedAlpha`, `frostedStrongAlpha`,
  `hoverAlpha`, and `borderAlpha`, as two hexadecimal alpha digits
- `borderWidth`, `fontFamily`, `monoFamily`, and `terminalFamily`
- `fontScale`, `bodyWeight`, `mediumWeight`, `strongWeight`, and
  `headingWeight`

The helper validates every field and rejects unsafe dimensions or incomplete
packs before installation. The active normalized pack is written atomically to
`~/.config/cozy/style.json`, which Quickshell watches for live changes.

Built-in typography deliberately stays within `ttf-fira-sans` and
`ttf-firacode-nerd`: Cozy uses balanced Fira Sans and FiraCode, Clean uses
Fira Sans Condensed and FiraCode Mono, Soft pairs relaxed Fira Sans weights
with the Retina terminal face, and Still uses weighted FiraCode throughout
with the explicit Medium terminal face.
Each profile also defines its own scale and semantic body, medium, strong, and
heading weights. Style rows render a live `Aa`/`01` typography sample, making
these differences visible before selection while keeping fresh installations
reproducible.

Still adds a 112% bar-only text scale and a near-black neutral override. This
keeps its wallpaper-backed labels crisp on bright OLED displays without
altering Catppuccin or another selected color scheme inside applications.
Appearance also provides Automatic, Dark text, and Light text contrast modes
for the primary and secondary floating bars. Automatic samples the top 12% of
each monitor's assigned wallpaper independently and selects the opposite text
tone; an unreadable or unavailable sample safely falls back to Still's authored
dark neutral. These modes affect the background-free Still bar only.

Applying a style regenerates typography adapters for Kitty, GTK 3/4,
Hyprlock, and future SDDM installs in addition to updating Quickshell. Running
Kitty and GTK 3 applications are prompted to refresh; existing GTK 4 and Qt
applications may still need to be restarted. Personal style files created
before these tokens existed remain compatible: missing scale and weight roles
receive conservative defaults, and `terminalFamily` falls back to
`monoFamily`.

The color schemes also include all four Catppuccin flavors: Latte, Frappé,
Macchiato, and Mocha. Each remains independent of interface style.

```bash
cozy-theme style-list
cozy-theme style-export ./current-style.json
```

## Color schemes

Built-in schemes live under `themes/`, while personal schemes are stored in
`~/.config/cozy/themes/`. A scheme defines semantic roles rather than styling
individual controls, allowing the same palette to reach the shell, terminal,
lock screen, GTK/Qt applications, Neovim, Yazi, and other generated adapters.

```bash
cozy-theme list
cozy-theme set cozy-evening
cozy-theme mode automatic
cozy-theme export ./current-colors.json
cozy-theme import ./my-colors.json
```

Palette overrides remain independent from interface styles:

```bash
cozy-theme override accent '#c98b70'
cozy-theme clear-override accent
cozy-theme clear-overrides
```

The same workflow is available under Cozy Settings → Appearance → Personalize
colors. Every role provides a native color picker and validated `#RRGGBB`
entry, marks edited values, and can restore its base-scheme value independently.
The full restore removes all overrides without altering the chosen scheme.
Core text/surface and selection contrast is checked live before an unsafe
combination becomes difficult to diagnose.
