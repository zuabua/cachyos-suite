# Roadmap

This roadmap is intentionally layered. A keybind or idea appearing in
`KEYBINDS.md` does not imply that it belongs in the first release.

The daily-driver implementation baseline is largely in place. Checked items
mean the feature exists and has passed focused checks; they do not imply that
all hardware, clean-install, accessibility, or long-duration validation is
complete. Those remaining checks and limitations are recorded in
[`docs/FEATURE_STATUS.md`](docs/FEATURE_STATUS.md), where visual prototypes are
kept distinct from functional and daily-driver-ready features.

Opt-in automatic Game mode, the reusable Quickshell component library, shared
command execution, secure JSON persistence, privacy-safe structured
diagnostics, shared notification delivery, and bounded Hyprland/Quickshell
communication are now implemented. Shared configuration access remains the
next architecture target, but that deeper layer is intentionally paused while
the desktop receives another user-facing polish pass. Physical
validation for games, enterprise Wi-Fi, Bluetooth pairing/removal,
Bluetooth/USB audio routing, and DDC/CI monitor brightness remains pending on
owned or authorized hardware.

## Milestone 0 — Project foundation

- [x] Choose a project name.
- [x] Create the repository structure.
- [x] Define shared colors, typography, spacing, radii, opacity, blur, and motion
      tokens.
- [x] Add a machine-local configuration template for monitors and preferences.
- [x] Create an idempotent installer with backups, validation, and a dry-run
      mode.
- [x] Document supported and optional packages.

## Milestone 1 — Daily-driver core

### Hyprland

- [x] Configure Hyprland startup through UWSM.
- [x] Bind workspaces 1–5 to the primary monitor.
- [x] Bind workspaces 6–10 to the secondary monitor.
- [x] Implement the core focus, swap, resize, workspace, application, lock, and
      screenshot bindings from `KEYBINDS.md`.
- [x] Add window rules, idle behavior, portals, authentication agent, and sane
      defaults for tearing, VRR, and XWayland.
- [x] Ensure fullscreen games and media can inhibit idle and locking correctly.
- [ ] Keep games on the primary monitor without breaking the 1–5 / 6–10
      workspace model.
- [x] Keep monitor names, modes, positions, and scaling out of shared config.

### Quickshell shell

- [x] Build a floating translucent top bar for each monitor.
- [x] Show only workspaces 1–5 on the primary bar and 6–10 on the secondary bar.
- [x] Add clock, active application, media, audio, network, Bluetooth, battery,
      notifications, and session status.
- [x] Create anchored popovers that visually grow from their bar modules.
- [x] Add volume, microphone, media, Wi-Fi, Bluetooth, calendar, notification,
      and session controls.
- [x] Support keyboard navigation, click-away dismissal, and predictable focus.
- [x] Add graceful empty, loading, disabled, and error states.

### Essential desktop features

- [x] Add an application launcher.
- [x] Add clipboard history and picker.
- [x] Add wallpaper browsing with independent per-monitor selection.
- [x] Add screenshot, annotation, and color-picking workflows.
- [x] Add brightness, volume, microphone, and media hardware-key bindings.
- [x] Add removable USB/SD discovery, automatic mounting, file-manager opening,
      safe removal, and Quick Settings controls.
- [x] Add notifications and Do Not Disturb.
- [x] Create a matching Hyprlock screen.
- [x] Create or configure a matching login greeter.

### Terminal environment

- [x] Configure Kitty.
- [x] Configure tmux with `Ctrl-a` and the bindings in `KEYBINDS.md`.
- [x] Configure Zsh with Atuin, fzf, and zoxide.
- [x] Configure Yazi.
- [x] Build a Cozy-themed LazyVim workstation with completion, LSPs,
      formatting, linting, testing, debugging, project navigation, and
      reproducible developer-tool diagnostics.

## Milestone 2 — Polish and adaptability

- [x] Add Cozy and Focus modes.
- [x] Add independent interface styles plus wallpaper-derived palettes, manual
      color schemes, and overrides.
- [x] Give each interface style a complete typography profile and propagate it
      through the shell, Kitty, GTK, Hyprlock, and future SDDM installs.
- [ ] Test contrast and blur across bright and dark wallpapers.
- [x] Add multi-monitor hot-plug behavior and a usable single-monitor fallback.
- [x] Add first-run onboarding and monitor discovery.
- [x] Add health-check, repair, and shell recovery commands.
- [x] Add update and version-aware restore commands.
- [ ] Test installation in a clean VM and on the target two-monitor machine.

### Gaming

- [x] Add an explicit Game mode distinct from Cozy and Focus modes.
- [x] Reduce or disable expensive compositor effects while a game is active.
- [x] Suppress non-urgent notifications while preserving critical feedback.
- [ ] Validate VRR, tearing, direct scanout, fullscreen, cursor capture, and
      XWayland behavior on the target GPU and monitors.
- [ ] Handle games that change resolution or misbehave after focus loss.
- [ ] Integrate `game-performance` or GameMode only when it provides a verified
      benefit on the target system.
- [x] Restore every changed setting when a game exits or crashes.
- [x] Add opt-in per-game automatic activation outside the core Hyprland
      configuration, with prior-mode restoration and manual override.
- [x] Document per-game exceptions without placing them in the core config.

## Milestone 3 — Personal tooling

Candidates from `KEYBINDS.md`, to be designed and implemented individually:

- [x] Searchable keybind drawer.
- [x] Drop-down terminal.
- [x] Pomodoro integration.
- [x] Universal inbox capture.
- [x] Complete the graphical encrypted Backblaze B2 backup experience; the
      recovery-first Restic backend, complete lifecycle CLI guide, deliberate
      snapshot cleanup, real B2 backup/restore validation, and the graphical
      setup/connection/source/overview plus selective snapshot/restore browser
      are complete. Session-aware hourly/daily/weekly catch-up scheduling,
      aggregate path-free progress, single-operation locking, and privacy-safe
      notifications and preview-bound retention cleanup are also complete.
- [ ] HTB target and VPN tools.
- [x] OCR capture with Japanese and mixed Japanese/English recognition,
      including consideration for vertical Japanese text.
- [ ] Reverse-shell payload picker.
- [x] Game-mode shell controls and per-game profiles beyond the core gaming
      support in Milestone 2.
- [x] Configurable bar module layout.

The remaining candidates should be implemented only when their workflow is
clear. They should reuse the shell's components and state services instead of
becoming unrelated scripts and windows.

## Milestone 4 — Desktop suite

Evolve the project from a configured desktop into a coherent package:

- [x] Define a single suite command with discoverable subcommands, consistent
      output, shell completion, and machine-readable JSON where useful.
- [x] Centralize non-streaming Quickshell helper execution, JSON/text parsing,
      busy state, stderr cleanup, and consistent fallback errors.
- [x] Establish secure shared JSON persistence with atomic replacement,
      private permissions, locking, normalization, and versioned migrations;
      adopt it in low-risk helpers before sensitive stores.
- [x] Add a bounded, fixed-schema diagnostic event log with private storage,
      aggregate status, safe support-bundle inclusion, and low-risk adopters.
- [x] Centralize local desktop-notification delivery, validation, timeouts,
      fixed failure reasons, and explicit history/transient/private policy.
- [x] Centralize allowlisted Hyprland JSON queries, reloads, and Quickshell IPC
      calls with typed responses, timeouts, response limits, and private errors.
- [ ] Create the remaining shared configuration library.
- [x] Establish reusable Quickshell primitives for Settings pages, action
      buttons, empty states, feedback text, and timed confirmations.
- [x] Consolidate higher-order drawers, popovers, forms, lists, and status
      pills on the shared primitives.
- [ ] Define a stable interface for adding optional tools and bar modules.
- [x] Add a settings application for supported preferences while preserving
      editable configuration files.
- [x] Add diagnostics, dependency checks, logs, repair commands, and a support
      bundle that excludes private data by default.
- [ ] Package releases with versioned migrations and rollback guidance.
- [ ] Support selectable installation profiles such as core, workstation,
      gaming, and security tooling.
- [ ] Write contributor documentation and architectural decision records.
- [ ] Decide later whether distribution should use an Arch package, a package
      repository, or only the bootstrap installer.

Custom tooling should be promoted into this milestone only after it proves
useful in everyday use. The suite should not become a grab bag of features.

## First implementation slice — complete

The first working slice included:

1. Repository and installer skeleton.
2. Machine-local monitor configuration.
3. Hyprland workspaces and core movement bindings.
4. Shared Quickshell design tokens.
5. A two-monitor bar with workspace groups, clock, and audio status.
6. One highly polished anchored audio/media popover.
7. A matching minimal lock screen.

This slice established the architecture and interaction quality used by the
current shell.
