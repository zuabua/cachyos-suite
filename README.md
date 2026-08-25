# Cozy Hyprland Desktop Suite

A polished, keyboard-centric desktop environment and toolkit for CachyOS and
Hyprland. It is intended to be a dependable daily driver: calm, cohesive,
responsive, and easy to install on a fresh system.

## Vision

The desktop should feel like a warm personal workspace rather than a showcase
of disconnected widgets. Its visual identity is cozy, dark, translucent, and
gently blurred. Interaction and reliability take priority over novelty.

The long-term goal is larger than a rice or dotfile collection. The project
should become an installable desktop suite with its own shell, commands,
services, personal workflows, diagnostics, and extension points. Everything
should still be useful independently and remain understandable to its owner.

Core principles:

- Keyboard-first without making mouse interaction feel secondary.
- Smooth, connected interactions: controls expand from the element that opened
  them instead of appearing as unrelated windows.
- One visual language across the shell, launcher, notifications, lock screen,
  login screen, terminal, and editor.
- A recognizable identity built from recurring shapes, depth, motion, and
  interaction patterns—not a lightly recolored default shell.
- Transparency and blur used deliberately, with enough contrast to remain
  readable on varied wallpapers.
- Short, subtle animations that never delay routine actions.
- Safe, repeatable installation with hardware-specific settings kept separate.
- A useful first release before specialized tooling is added.
- Gaming is a first-class use case: the desktop must get out of the way of games
  without making the normal session fragile or permanently disabling polish.
- Custom tools should share common libraries, state conventions, design
  components, documentation, and command-line behavior.

## Planned stack

- CachyOS
- Hyprland via UWSM
- Quickshell for the bar, popovers, launcher, notifications, and system panels
- Hyprlock for session locking
- Hyprpaper for wallpapers
- A Quickshell-compatible greeter or SDDM for login
- Kitty, Zsh, tmux, Yazi, and LazyVim
- PipeWire, NetworkManager, and BlueZ integrations

The setup should support both focused terminal/editor work and gaming on the
primary monitor. Hardware-specific optimizations will be selected after GPU,
display, and game requirements are known rather than applied blindly.

See [ROADMAP.md](ROADMAP.md) for implementation scope,
[docs/DESIGN.md](docs/DESIGN.md) for the experience and visual direction, and
[KEYBINDS.md](KEYBINDS.md) for the existing keybind reference. Early VM setup
instructions are in [docs/INSTALLATION.md](docs/INSTALLATION.md).

For isolated visual development inside an existing Wayland session, run
`./bin/cozy-nested`. This opens the experimental desktop in a nested Hyprland
window without linking or replacing the current user's configuration.

## Current status

The first development slice now contains a bootstrap installer, Hyprland 0.55+
Lua configuration, a two-monitor Quickshell bar prototype, an audio popover,
and a minimal Hyprlock theme. It has not yet been exercised in the target VM.
