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
The independent interface-style and color-scheme layers are documented in
[docs/THEMING.md](docs/THEMING.md).
Every command helper and internal Python module under `bin/` is explained in
[docs/BIN_REFERENCE.md](docs/BIN_REFERENCE.md).
The complete create, connect, backup, restore, recovery, and removal procedures
for encrypted B2 backups are in
[docs/BACKUP_CLI.md](docs/BACKUP_CLI.md).

For isolated visual development inside an existing Wayland session, run
`./bin/cozy-nested`. This opens the experimental desktop in a nested Hyprland
window without linking or replacing the current user's configuration.

## Current status

The first development slice now contains a bootstrap installer, Hyprland 0.55+
Lua configuration, a two-monitor Quickshell shell, integrated desktop tools,
independent Cozy/Clean/Soft/Still interface styles, and an automatic/manual global
color selector spanning the shell, terminal, editor, and GTK/Qt desktop
applications, plus a matching blurred Hyprlock
screen. The lock layout and PAM path have been
validated in an isolated compositor; real-session unlock and a clean target-VM
installation still need user testing.

The current release-readiness pass also adds battery time estimates and critical
warnings, fullscreen toast suppression, safe display-layout previews, versioned
state snapshots and rollback, guarded updates, privacy-conscious support
bundles, and Intel/AMD/NVIDIA plus gaming-readiness diagnostics.

The launcher is also a command palette: its fuzzy search spans applications,
Cozy Settings pages, safe desktop actions, arithmetic results, and recent files.
Recent files are read on demand from the desktop history, restricted to existing
non-hidden files in standard personal folders, and are not copied into Cozy's
own launcher history. Launch failures remain in the palette with a concise
reason and retry path instead of disappearing silently.

Cozy Settings includes live Audio, Connectivity, Input, and Keyboard sections.
The recovery-first `cozy protect` backend provides encrypted Backblaze B2
snapshots with explicit sources and selective home-relative or alternate-root
restores. Its Backup Settings page now creates or reconnects repositories,
accepts private recovery records, displays sanitized destination/history/source
status, manages explicit sources, runs backups and checks, and disconnects
locally without touching remote snapshots. Its snapshot browser supports
searchable exact file/subfolder selection, `$HOME` or alternate-root restore,
and reviewed fail/skip/replace collision policies. Hourly, daily, or weekly
session scheduling catches up after sleep/offline periods, aggregate progress
remains path-free, and scheduled outcomes use privacy-safe notifications.
Retention policies require an exact dry-run review and preview-bound first
confirmation before automatic post-backup cleanup is enabled. Complete the
disposable [trust test](docs/BACKUP_TRUST_TEST.md) before protecting real data.
Keyboard layout, pointer sensitivity, natural scrolling, and tap-to-click remain
machine-local; audio uses PipeWire directly, while Wi-Fi and Bluetooth hand off
to the established connection and pairing flows. Saved Wi-Fi profiles can be
reviewed and deliberately forgotten with a timed confirmation, and connection
failures remain inline with an actionable reason. Bluetooth pairing presents
PIN/passkey and authorization requests inside the shell, while paired-device
removal uses the same deliberate confirmation pattern.

Bar modules can be shown or hidden independently on primary and secondary
displays from Cozy Settings → Appearance. The layout updates live, persists
across shell restarts, and retains a fixed Cozy ordering to keep the bar calm.
