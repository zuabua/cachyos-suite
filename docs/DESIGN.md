# Experience and Visual Direction

## Design promise

The environment should feel cozy enough to live in every day and polished
enough that routine actions feel effortless. It should be atmospheric without
reducing clarity, and expressive without becoming visually noisy.

It must also have a recognizable identity. The result should not resemble a
default Quickshell example with a warm palette applied to it. Distinction should
come from a small set of consistent visual and interaction motifs rather than
arbitrary decoration or novelty in every component.

## Signature identity

The suite will develop a few recurring signature elements during prototyping:

- Bar modules and their popovers visually connect as one expanding surface.
- Layered translucent surfaces use warmth, depth, and controlled blur rather
  than generic flat glass panels.
- Workspace state has a distinctive but quiet visual treatment shared across
  both monitors.
- Motion uses a recognizable expansion and settling behavior.
- Status changes use local, tactile feedback rather than generic notifications.
- Empty and disconnected states receive deliberate illustrations, wording, or
  micro-interactions instead of looking unfinished.

These are directions, not final forms. We will choose the actual motif after
seeing the first bar prototype at real size. Once selected, it should recur
through the launcher, notifications, wallpaper picker, lock screen, settings,
and custom tools without overwhelming their function.

Uniqueness is not permission to compromise readability, predictable controls,
accessibility, or performance. If a flourish becomes tiring during normal use,
it does not belong in the core experience.

## Visual character

The initial direction is a warm evening workspace:

- Deep charcoal or brown-black surfaces rather than pure black.
- Warm off-white text rather than pure white.
- Muted terracotta or amber as the primary accent.
- Sage, dusty rose, and soft blue as restrained semantic accents.
- Translucent surfaces that allow the wallpaper to contribute atmosphere.
- Background blur strong enough to separate content without producing frosted
  white haze.
- Thin luminous borders and soft shadows for separation.
- Rounded geometry, with tighter radii on small controls and larger radii on
  panels.

The exact palette remains configurable. All styling must come from shared
tokens rather than values scattered throughout components.

## Transparency and blur

Transparency and blur are part of the identity, not optional decoration.
They must follow several constraints:

- Text and icons retain sufficient contrast over every supported wallpaper.
- Popovers are more opaque than the bar when they contain dense controls.
- Menus may use layered opacity to create depth, but nested glass panels should
  be avoided.
- Blur and animation can be reduced or disabled for performance and
  accessibility.
- Lock and login screens may use stronger blur to obscure private desktop
  content.

## Motion

- Popovers should appear to expand from their triggering module.
- Use short fades, small translations, and gentle scale changes.
- Closing should be slightly faster than opening.
- Repeated actions such as volume adjustment must respond immediately.
- Workspace transitions should communicate direction without becoming a delay.
- Reduced-motion mode must remain visually complete.

## Bar behavior

The default is a floating top bar composed of visually related islands.

Primary monitor:

```text
[ workspaces 1–5 ]  [ active app / media ]       [ system status · clock ]
```

Secondary monitor:

```text
[ workspaces 6–10 ]                              [ media · clock ]
```

The final module arrangement can change after real-world use. Information
density should stay low: details belong in popovers, not permanently in the
bar.

## Interaction rules

- Every mouse action should have a discoverable keyboard equivalent where
  practical.
- Clicking a status module opens an anchored extension of that module.
- Only one major popover is open per screen at a time.
- Clicking outside closes a popover without affecting the underlying window.
- Escape always closes the active shell surface.
- Focus should return to the previously focused application after dismissal.
- Destructive session actions require confirmation.
- Disabled controls explain why they are unavailable.
- Feedback should be quiet and local rather than relying on unnecessary toast
  notifications.

## Modes

### Cozy mode

The normal daily-driver presentation: gaps, blur, transparency, shadows,
animations, and the complete bar.

### Focus mode

A calmer presentation with reduced bar content, suppressed non-urgent
notifications, and less visual movement. Focus mode is not a performance or
gaming mode.

### Game mode

A performance-aware presentation that lets games own the primary display. It
may reduce blur, shadows, animations, and nonessential shell updates; suppress
non-urgent notifications; and hide distracting bar content. It must preserve
workspace and monitor behavior, must not weaken session security, and must
restore the previous mode reliably when the game exits.

Game mode should activate predictably through an explicit toggle or narrowly
defined application rules. Automatic detection must remain overridable so an
ordinary fullscreen video or presentation is not mistaken for a game.

## Gaming experience

- Fullscreen and borderless-windowed games should both behave intentionally.
- VRR and tearing policy should be configured per hardware and per game where
  necessary, not forced globally without testing.
- Games default to the primary monitor; communication, music, and monitoring
  can remain visible on the secondary monitor.
- Idle locking must respect legitimate game inhibition while still recovering
  when a game exits unexpectedly.
- Controller use must not require navigating the desktop with a mouse first.
- The bar and popovers must avoid stealing focus from a running game.
- Performance changes need visible state, reversible behavior, and a safe
  fallback.

## Keybind policy

`KEYBINDS.md` records established muscle memory and candidate tooling. During
implementation:

- Preserve core navigation and workspace bindings where possible.
- Avoid adding a binding merely because it appears in the reference.
- Check for conflicts across Hyprland, Quickshell, Kitty, tmux, and Neovim.
- Prefer discoverable shell actions for infrequent operations.
- Require confirmation for session exit; `Super+M` must not immediately end the
  session.
- Keep the reference updated when an implemented binding intentionally differs.

## Quality bar

A component is not complete merely because it displays data. Before inclusion
in the daily-driver milestone, it should handle loading, empty, disconnected,
disabled, and failure states; behave correctly on both monitors; support the
expected keyboard and pointer interactions; and match the shared visual and
motion system.

## Product identity

This project is intended to grow beyond a rice into a desktop suite. New tools
should feel native to the environment rather than like scripts placed behind a
pretty button. They should reuse the design system, interaction rules,
configuration model, error handling, and shell services.

The suite should remain composable. A user should be able to run a tool from the
terminal, bind it directly in Hyprland, or surface it through Quickshell without
duplicating its underlying logic. UI components display and control state; they
should not be the only place where that state can be accessed.

Features must earn permanent inclusion through repeated usefulness. Optional
domains—such as gaming profiles or security-lab workflows—should be installable
modules rather than hidden assumptions in the core desktop.
