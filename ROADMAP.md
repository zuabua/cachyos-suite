# Roadmap

This roadmap is intentionally layered. A keybind or idea appearing in
`KEYBINDS.md` does not imply that it belongs in the first release.

Visual design currently comes before deep system integration. Every interface
added during this phase must also be recorded in
[`docs/FEATURE_STATUS.md`](docs/FEATURE_STATUS.md), where visual prototypes are
kept distinct from functional and daily-driver-ready features.

## Milestone 0 — Project foundation

- [ ] Choose a project name.
- [ ] Create the repository structure.
- [ ] Define shared colors, typography, spacing, radii, opacity, blur, and motion
      tokens.
- [ ] Add a machine-local configuration template for monitors and preferences.
- [ ] Create an idempotent installer with backups, validation, and a dry-run
      mode.
- [ ] Document supported and optional packages.

## Milestone 1 — Daily-driver core

### Hyprland

- [ ] Configure Hyprland startup through UWSM.
- [ ] Bind workspaces 1–5 to the primary monitor.
- [ ] Bind workspaces 6–10 to the secondary monitor.
- [ ] Implement the core focus, swap, resize, workspace, application, lock, and
      screenshot bindings from `KEYBINDS.md`.
- [ ] Add window rules, idle behavior, portals, authentication agent, and sane
      defaults for tearing, VRR, and XWayland.
- [ ] Ensure fullscreen games can inhibit idle and locking correctly.
- [ ] Keep games on the primary monitor without breaking the 1–5 / 6–10
      workspace model.
- [ ] Keep monitor names, modes, positions, and scaling out of shared config.

### Quickshell shell

- [ ] Build a floating translucent top bar for each monitor.
- [ ] Show only workspaces 1–5 on the primary bar and 6–10 on the secondary bar.
- [ ] Add clock, active application, media, audio, network, Bluetooth, battery,
      notifications, and session status.
- [ ] Create anchored popovers that visually grow from their bar modules.
- [ ] Add volume, microphone, media, Wi-Fi, Bluetooth, calendar, notification,
      and session controls.
- [ ] Support keyboard navigation, click-away dismissal, and predictable focus.
- [ ] Add graceful empty, loading, disabled, and error states.

### Essential desktop features

- [ ] Add an application launcher.
- [ ] Add clipboard history and picker.
- [ ] Add wallpaper browsing with independent per-monitor selection.
- [ ] Add screenshot, annotation, and color-picking workflows.
- [ ] Add brightness, volume, microphone, and media hardware-key bindings.
- [ ] Add notifications and Do Not Disturb.
- [ ] Create a matching Hyprlock screen.
- [ ] Create or configure a matching login greeter.

### Terminal environment

- [ ] Configure Kitty.
- [ ] Configure tmux with `Ctrl-a` and the bindings in `KEYBINDS.md`.
- [ ] Configure Zsh with Atuin, fzf, and zoxide.
- [ ] Configure Yazi.
- [ ] Install and lightly theme LazyVim without fighting its defaults.

## Milestone 2 — Polish and adaptability

- [ ] Add Cozy and Focus modes.
- [ ] Add wallpaper-derived palette generation with manual overrides.
- [ ] Test contrast and blur across bright and dark wallpapers.
- [ ] Add multi-monitor hot-plug behavior and a usable single-monitor fallback.
- [ ] Add first-run onboarding and monitor discovery.
- [ ] Add update, health-check, and restore commands.
- [ ] Test installation in a clean VM and on the target two-monitor machine.

### Gaming

- [ ] Add an explicit Game mode distinct from Cozy and Focus modes.
- [ ] Reduce or disable expensive compositor effects while a game is active.
- [ ] Suppress non-urgent notifications while preserving critical feedback.
- [ ] Validate VRR, tearing, direct scanout, fullscreen, cursor capture, and
      XWayland behavior on the target GPU and monitors.
- [ ] Handle games that change resolution or misbehave after focus loss.
- [ ] Integrate `game-performance` or GameMode only when it provides a verified
      benefit on the target system.
- [ ] Restore every changed setting when a game exits or crashes.
- [ ] Document per-game exceptions without placing them in the core config.

## Milestone 3 — Personal tooling

Candidates from `KEYBINDS.md`, to be designed and implemented individually:

- [ ] Searchable keybind drawer.
- [ ] Drop-down terminal.
- [ ] Pomodoro integration.
- [ ] Universal inbox capture.
- [ ] HTB target and VPN tools.
- [ ] OCR capture.
- [ ] Reverse-shell payload picker.
- [ ] Game-mode shell controls and per-game profiles beyond the core gaming
      support in Milestone 2.
- [ ] Configurable bar module layout.

These are deferred until the shell is stable. They should reuse the shell's
components and state services instead of becoming unrelated scripts and
windows.

## Milestone 4 — Desktop suite

Evolve the project from a configured desktop into a coherent package:

- [ ] Define a single suite command with discoverable subcommands, consistent
      output, shell completion, and machine-readable JSON where useful.
- [ ] Create shared libraries for configuration, state, notifications, logging,
      process execution, and Hyprland/Quickshell communication.
- [ ] Create a reusable Quickshell component library for drawers, popovers,
      forms, lists, confirmations, and status pills.
- [ ] Define a stable interface for adding optional tools and bar modules.
- [ ] Add a settings application for supported preferences while preserving
      editable configuration files.
- [ ] Add diagnostics, dependency checks, logs, repair commands, and a support
      bundle that excludes private data by default.
- [ ] Package releases with versioned migrations and rollback guidance.
- [ ] Support selectable installation profiles such as core, workstation,
      gaming, and security tooling.
- [ ] Write contributor documentation and architectural decision records.
- [ ] Decide later whether distribution should use an Arch package, a package
      repository, or only the bootstrap installer.

Custom tooling should be promoted into this milestone only after it proves
useful in everyday use. The suite should not become a grab bag of features.

## First implementation slice

The first working slice will include:

1. Repository and installer skeleton.
2. Machine-local monitor configuration.
3. Hyprland workspaces and core movement bindings.
4. Shared Quickshell design tokens.
5. A two-monitor bar with workspace groups, clock, and audio status.
6. One highly polished anchored audio/media popover.
7. A matching minimal lock screen.

This slice establishes architecture and interaction quality before the shell
grows wider.
