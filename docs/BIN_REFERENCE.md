# Cozy `bin/` reference

This document explains every executable and Python module in [`bin/`](../bin/).
It is meant to answer three questions: what a file is for, who normally calls
it, and what it can change.

## How the command layer fits together

The shell UI does not run arbitrary terminal text. A controller calls one of
the narrowly scoped helpers below, the helper validates its arguments, and only
then does it call Hyprland, Quickshell, UDisks, NetworkManager, PipeWire, or
another operating-system service.

```text
Quickshell UI / keybinding / user
              |
              v
        cozy command router
              |
              v
       feature-specific helper
              |
      +-------+--------+
      |       |        |
  JSON state  IPC   system service
```

Most state belongs under `~/.config/cozy/`. Runtime history, diagnostics, and
rollback data belong under `~/.local/state/cozy-desktop/`; personal inbox data
belongs under `~/.local/share/cozy/`; temporary previews belong under the user
runtime directory. Helpers that accept secrets use standard input rather than
command-line arguments.

Use the unified `cozy` command for normal administration. Calling a direct
helper is useful for debugging and scripting, but entries marked **internal**
are implementation boundaries and may be less friendly for interactive use.

## Quick map

| Area | Files |
| --- | --- |
| Entry point and lifecycle | `cozy`, `cozy-shell`, `cozy-lifecycle`, `cozy-setup`, `cozy-nested` |
| Appearance and compositor state | `cozy-theme`, `cozy-wallpaper`, `cozy-mode`, `cozy-bar`, `cozy-display`, `cozy-input`, `cozy-window-rules` |
| Daily tools | `cozy-capture`, `cozy-terminal`, `cozy-pomodoro`, `cozy-calendar`, `cozy-clipboard`, `cozy-inbox`, `cozy-launcher`, `cozy-scene`, `cozy-morning` |
| Hardware and services | `cozy-hardware`, `cozy-brightness`, `cozy-battery`, `cozy-network`, `cozy-storage`, `cozy-notifications`, `cozy-notify` |
| Personal data protection | `cozy-protect` |
| Gaming and diagnostics | `cozy-game-auto`, `cozy-game-check`, `cozy-gpu`, `cozy-idle`, `cozy-lock-status`, `cozy-ipc`, `cozy-log`, `cozy-dev` |
| Shared Python modules | `cozy_state.py`, `cozy_ipc.py`, `cozy_notify.py`, `cozy_log.py` |

## Entry point and lifecycle

### [`cozy`](../bin/cozy) — public command router

The main human-facing CLI. It routes commands such as `cozy theme`, `cozy
storage`, and `cozy clipboard` to the matching helper. `cozy status` gathers a
read-only summary from the individual subsystems. It also implements `cozy
repair`, which restores managed links, regenerates state, reapplies the current
theme/mode/window rules, and optionally restarts the shell.

- Normal caller: the user.
- Important commands: `status [--json]`, `settings [PAGE]`, `doctor`, `repair
  [--dry-run] [--no-restart]`, plus the routed commands shown by `cozy --help`.
- Changes: only the selected subcommand changes state; `status` is read-only.

### [`cozy-shell`](../bin/cozy-shell) — Quickshell process manager

Starts the Cozy Quickshell instance through UWSM when available, finds its PID,
stops or restarts it cleanly, and opens its logs. Before startup it reapplies
the saved theme and desktop mode so the compositor and shell agree.

- Normal caller: Hyprland autostart, `cozy shell`, and repair operations.
- Commands: `start`, `foreground`, `stop`, `restart`/`reload`, `status [--json]`,
  `logs [LINE_COUNT]`.
- Talks to: `qs`, UWSM, `cozy-theme`, and `cozy-mode`.

### [`cozy-lifecycle`](../bin/cozy-lifecycle) — versions, backups, and updates

Owns Cozy's version/migration record, state snapshots, rollback, guarded Git
fast-forward updates, and privacy-conscious support bundles. A rollback creates
an additional safety snapshot before restoring anything.

- Normal caller: `cozy version`, `cozy backup`, `cozy rollback`, `cozy update`,
  and `cozy support-bundle`.
- Direct commands: `version`, `backup [LABEL]`, `list [--json]`, `rollback ID`,
  `migrate`, `update check|apply`, `support-bundle [DESTINATION]`.
- State: `~/.local/state/cozy-desktop/migration.json` and `snapshots/`.
- Important boundary: it updates this Git checkout, not system packages.

### [`cozy-setup`](../bin/cozy-setup) — onboarding preferences

Reads live monitor information and writes the machine-local monitor, workspace,
and idle preferences used by onboarding and Cozy Settings. It keeps
hardware-specific choices in `host.env`, outside shared configuration.

- Normal caller: the onboarding and Displays/Power settings pages.
- Commands: `status`, `save`, `save-display`, `save-workspaces`, `dismiss`,
  `reset`. The save commands expose typed options through `--help`.
- State: `~/.config/cozy/onboarding.json` and `~/.config/cozy/host.env`.
- Talks to: the bounded Hyprland IPC layer when discovering/reloading displays.

### [`cozy-nested`](../bin/cozy-nested) — isolated development session

Launches a nested Hyprland compositor in a window, waits for its Wayland socket,
then starts a separate Cozy Shell against it. This is for visual development
without replacing the live desktop configuration.

- Normal caller: a developer running `./bin/cozy-nested`.
- State: temporary nested-session configuration and runtime sockets only.
- Talks to: Hyprland, Kitty, and `cozy-shell`.

## Appearance and compositor state

### [`cozy-theme`](../bin/cozy-theme) — theme and style engine

Applies the interface style and color scheme, validates imported themes,
generates wallpaper-derived palettes, and writes adapters for Quickshell,
Hyprland, Kitty, tmux, fzf, Powerlevel10k, Yazi, Neovim, GTK, Hyprlock, icons,
and SDDM. It then asks supported live clients to reload.

- Normal caller: Appearance settings, wallpaper changes, startup, and repair.
- Commands: `list`, `status`, `apply`, `mode manual|automatic`,
  `set THEME`, `regenerate [IMAGE]`, `wallpaper-changed MONITOR
  IMAGE`, color `override`/`clear-override`/`clear-overrides`, and theme
  import/export commands.
- State: `~/.config/cozy/{theme,palette,style}.json`, personal `themes/`,
  and generated adapters under `~/.config/cozy/generated/`.

### [`cozy-wallpaper`](../bin/cozy-wallpaper) — wallpaper catalog and assignment

Lists supported files in `~/Pictures/Wallpapers`, stores one selection per
monitor, removes assignments whose files disappeared, measures the top strip
for bar contrast, and informs the automatic theme engine after a change.

- Normal caller: the wallpaper drawer and Appearance settings.
- Commands: `list`, `selections`, `reconcile`, `contrast`, `set MONITOR FILE`,
  `clear MONITOR`, `open`.
- State: `~/.config/cozy/wallpapers.json`.
- Talks to: ImageMagick for contrast and `cozy-theme` for automatic palettes.

### [`cozy-mode`](../bin/cozy-mode) — Cozy, Focus, and Game modes

Persists the selected desktop mode and applies its gaps, animation, blur,
shadow, rounding, tearing, bar visibility, and Quiet-mode behavior. `run`
temporarily enters Game mode around a command and restores the previous mode
even when that command exits unsuccessfully.

- Normal caller: mode tiles, keybindings, game automation, startup, and repair.
- Commands: `get`, `set cozy|focus|game`, `toggle-focus`, `toggle-game`, `run
  COMMAND...`, `apply`.
- State: `~/.config/cozy/mode.json`; reads `style.json` for authored geometry.
- Talks to: Hyprland, the shell IPC boundary, and `cozy-notifications`.

### [`cozy-bar`](../bin/cozy-bar) — bar layout preferences

Validates the fixed set of available bar modules, stores separate primary and
secondary layouts, and stores Automatic/Dark/Light contrast choices for each
bar. State migrations keep older layout files usable.

- Normal caller: Appearance settings and the shell.
- Commands: `status`, `replace --primary CSV --secondary CSV`, `contrast
  primary|secondary auto|dark|light`, `reset`.
- State: `~/.config/cozy/bar.json` through the secure shared state library.

### [`cozy-display`](../bin/cozy-display) — reversible display preview

Calculates monitor positions from each output's independently selected mode and
scale, writes a temporary host configuration, reloads Hyprland, and starts a
15-second watchdog. `confirm` keeps the preview; `revert` or timeout restores
the exact previous file.

- Normal caller: Cozy Settings → Displays.
- Commands: `preview --primary NAME [--secondary NAME] [--placement ...]
  [--primary-mode MODE] [--secondary-mode MODE] [--primary-scale N]
  [--secondary-scale N] [--dry-run]`, `confirm TOKEN`, `revert [TOKEN]`,
  `watchdog TOKEN`.
- State: private files under `$XDG_RUNTIME_DIR/cozy-display-$UID/`; confirmed
  changes remain in `~/.config/cozy/host.env`.

### [`cozy-input`](../bin/cozy-input) — keyboard and pointer preferences

Reports Hyprland input devices and reads/writes the machine-local keyboard
layout, pointer sensitivity, mouse-acceleration, natural-scrolling, and
tap-to-click values.

- Normal caller: Input and Keyboard settings.
- Commands: `status`; `save --layout LAYOUT --sensitivity N
  [--acceleration|--no-acceleration]
  [--natural-scroll|--no-natural-scroll]
  [--tap-to-click|--no-tap-to-click]`.
- State: `~/.config/cozy/host.env`.

### [`cozy-window-rules`](../bin/cozy-window-rules) — application placement

Turns the currently focused application's class into an escaped Hyprland rule,
assigns it to workspace 1–10, and can attach manual or automatic Game-mode
behavior. It generates Lua consumed by the compositor and reloads Hyprland.

- Normal caller: Applications/Gaming settings.
- Commands: `status`, `apply`, `assign-active WORKSPACE [--follow] [--game]
  [--auto-game]`, `remove ID`, `set-auto-game ID on|off`.
- State: `~/.config/cozy/window-rules.json` and generated
  `~/.config/cozy/generated/window-rules.lua`.

## Daily tools

### [`cozy-capture`](../bin/cozy-capture) — screenshots, color, and OCR

Captures all displays or a selected region, copies or saves PNGs, opens Swappy
for annotation, picks a screen color, and performs English/Japanese/mixed or
vertical-Japanese OCR. Temporary OCR images are deleted on exit.

- Normal caller: screenshot/OCR keybindings and launcher actions.
- Commands: `full-copy`, `region-copy`, `region-save`, `annotate`, `color`,
  `ocr`/`ocr-english`/`ocr-japanese`/`ocr-vertical`, `ocr-file MODE IMAGE`,
  `ocr-status`.
- Talks to: grim, slurp, wl-copy, Swappy, hyprpicker, ImageMagick, Tesseract,
  and the private-notification boundary.

### [`cozy-terminal`](../bin/cozy-terminal) — drop-down terminal controller

Shows, hides, or toggles the named `special:cozy-terminal` workspace and reports
the Kitty drop-down window's PID/visibility. It does not itself launch arbitrary
commands.

- Normal caller: the `F12` binding and `cozy terminal`.
- Commands: `toggle`, `show`, `hide`, `status`.
- Talks to: Hyprland only.

### [`cozy-scene`](../bin/cozy-scene) — saved window layouts

Saves the focused workspace under a name and reopens it on whichever workspace
is focused later. `save --all` instead saves workspaces 1–10 and returns each
window to its own workspace. Opening starts only what is missing and never closes or moves a window that was
already open. With `--all`, places are stored as a primary/secondary screen plus a workspace
slot, and folders relative to home, so a scene also works on another machine.
Terminals return to their folder and tmux session; running programs, browser
tabs, and exact tiling splits are not captured. Hidden special workspaces are
ignored.

- Normal caller: the launcher (`Super+R`) and `cozy scene`.
- Commands: `list`, `save NAME [--all] [--replace] [--notify]`, `open NAME [--notify]`,
  `delete NAME`, `path NAME`.
- State: `~/.config/cozy/scenes/NAME.json`; replacing or deleting one keeps a
  `.json.bak`.
  Give a window a `"command"` list to choose exactly what it runs, for example
  `["firefox", "--new-window", "https://example.com"]`. That command is executed
  as you, so only open scene files you trust.
- Talks to: Hyprland, `/proc`, tmux, and the notification boundary.

### [`cozy-pomodoro`](../bin/cozy-pomodoro) — focus timer

Implements the persistent 25-minute work / 5-minute break state machine. The UI
polls `status`; `tick` advances an expired phase and sends the completion
notification. File locking prevents overlapping updates.

- Normal caller: timer UI and `cozy timer`.
- Commands: `status`, `start`, `pause`, `toggle`, `reset`, `select work|break`,
  `tick`.
- State: `~/.config/cozy/pomodoro.json` and its lock file. Each finished focus
  session is also added to `~/.config/cozy/focus-log.json` (per day, kept for 60
  days) so the morning greeting can report yesterday's total.

### [`cozy-morning`](../bin/cozy-morning) — the daily greeting

Answers the clock's question "is there a greeting to show?" at most once per
day (a day starts at 04:00). The answer carries the greeting, yesterday's focus
total, and today's weather when a town has been chosen.

- Normal caller: the shell at startup and after unlocking (`cozy-idle lock`).
- Commands: `check [--force]`, `status`, `enable on|off`, `place TOWN|off`.
- State: `~/.config/cozy/morning.json`.
- Network: none until `place` is used. `place` looks the town up once at
  open-meteo.com; each greeting then requests the forecast for that position
  rounded to two decimals. A failed lookup just leaves the weather out.

### [`cozy-calendar`](../bin/cozy-calendar) — local agenda reader

Reads one or more local `.ics` files/directories, unfolds and parses iCalendar
content, expands bounded common recurrence rules, applies time zones, and
returns events for a requested local date. It does not synchronize accounts.

- Normal caller: clock/calendar popover and `cozy calendar`.
- Commands: `events YYYY-MM-DD`, `status`, `configure PATH...`, `clear`.
- State: `~/.config/cozy/calendar.json`; default sources are under
  `~/.local/share/{cozy/calendars,calendars}`.

### [`cozy-clipboard`](../bin/cozy-clipboard) — clipboard history boundary

Lists, restores, deletes, and clears cliphist entries; stores new clipboard
content only when privacy rules permit it; and creates private on-demand image
previews. Focused applications are matched against a configurable exclusion
list so password managers can bypass history.

- Normal caller: clipboard watcher, picker, and privacy settings.
- Commands: `list`, `copy ID`, `delete ID`, `clear`, `store` (content on stdin),
  `preview ID`, `preview-clear`, `status`, `privacy on|off`, `exclude
  add|remove|reset [APPLICATION]`.
- State: `~/.config/cozy/clipboard.json`; previews live only under
  `$XDG_RUNTIME_DIR/cozy-clipboard-$UID/`.

### [`cozy-inbox`](../bin/cozy-inbox) — private quick capture

Accepts a bounded text item over standard input, classifies it as a note, link,
or snippet, and stores it in a private SQLite database. It can list, delete,
clear, count, or export captures as Markdown.

- Normal caller: the universal inbox drawer and `cozy inbox`.
- Commands: `add [--kind auto|note|link|snippet]`, `list [--limit N]`, `delete
  ID`, `clear`, `status`, `export`.
- State: `~/.local/share/cozy/inbox.sqlite3` with private permissions.

### [`cozy-launcher`](../bin/cozy-launcher) — launcher history and safe actions

Stores bounded successful application-use counts, reads recent files from XBEL
without copying their paths into Cozy history, evaluates a restricted arithmetic
AST, and executes only explicitly typed launcher result kinds. It keeps failed
launches visible to the UI with concise errors.

- Normal caller: launcher controller.
- Commands: `status`, `record APPLICATION_ID`, `clear`, `recent [--limit N]`,
  `calculate EXPRESSION`, `execute [--detach] KIND VALUES...`.
- State: `~/.local/state/cozy-desktop/launcher.json`; reads desktop entries and
  `~/.local/share/recently-used.xbel` on demand.

## Hardware and system services

### [`cozy-hardware`](../bin/cozy-hardware) — hardware-key dispatcher

A deliberately small dispatcher for volume, microphone, brightness, and media
keys. It adjusts PipeWire/backlight/player state and asks Quickshell to display
the matching OSD.

- Normal caller: Hyprland media-key bindings.
- Commands: `volume-up`, `volume-down`, `volume-mute`, `microphone-mute`,
  `brightness-up`, `brightness-down`, `media-toggle`, `media-next`,
  `media-previous`.
- Talks to: `wpctl`, `brightnessctl`, `playerctl`, and `cozy-ipc`.

### [`cozy-brightness`](../bin/cozy-brightness) — external DDC/CI brightness

Discovers DDC-capable monitors, parses machine-readable `ddcutil` output,
normalizes each monitor's real VCP range, and derives a short EDID identity.
Before writing, it re-discovers the bus and verifies that identity to avoid
changing the wrong hot-plugged display.

- Normal caller: Quick Settings and Display settings.
- Commands: `status`, `set BUS FINGERPRINT PERCENTAGE`.
- Talks to: `ddcutil`; stores no persistent brightness value.

### [`cozy-battery`](../bin/cozy-battery) — warning-state tracker

Converts live percentage/charging/time values into normal, low, and critical
bands, remembers which band has already alerted, and sends one notification per
transition instead of repeating every poll.

- Normal caller: the battery controller.
- Commands: `status`, `reset`, `check PERCENTAGE charging|discharging|full|unknown
  [SECONDS_REMAINING]`.
- State: `~/.local/state/cozy-desktop/battery.json`.

### [`cozy-network`](../bin/cozy-network) — saved Wi-Fi and enterprise auth

Reports Wi-Fi/radio/device state and saved NetworkManager profiles, deletes a
validated profile UUID, and constructs supported 802.1X enterprise connections
from bounded JSON read on standard input. Passwords and private-key secrets
never appear in process arguments or output.

- Normal caller: Connectivity settings and Quick Settings.
- Commands: `status`, `forget UUID`, `enterprise-validate`,
  `enterprise-connect` (the latter two read one JSON request from stdin).
- Talks to: libnm through PyGObject and `nmcli` for profile inspection/removal.

### [`cozy-storage`](../bin/cozy-storage) — removable storage and phones

Builds a validated inventory of genuinely removable USB/MMC filesystems and
Gio/GVfs MTP phones. It mounts, opens in Thunar, unlocks encrypted media using a
passphrase from stdin, safely unmounts/locks/powers off devices, and identifies
bounded application names when removal is busy. The daemon watches additions
for automount and actionable notifications.

- Normal caller: Storage Quick Settings and session autostart.
- Commands: `status`, `list`, `automount on|off|toggle`, `mount DEVICE`, `open
  DEVICE`, `unlock DEVICE [--open]`, `eject DEVICE`, `open-phone OPAQUE_ID`,
  `daemon`.
- State: `~/.config/cozy/storage.json` (automount preference only).
- Talks to: lsblk, UDisks, Gio/GVfs, Thunar, `fuser`, and notifications.
- Safety boundary: device IDs and MTP URIs are re-resolved from live inventory;
  secrets are bounded stdin bytes and are never persisted or logged.

### [`cozy-notifications`](../bin/cozy-notifications) — Quiet mode and history

Stores the shell notification history, Quiet-mode preference, retention period,
and maximum history size. It uses a lock plus atomic replacement so the shell
and mode helper cannot overwrite one another.

- Normal caller: notification controller, Focus/Game mode, and `cozy
  notifications`.
- Commands: `get`, `set on|off`, `toggle`, `status`, `configure --max-history N
  --retention-days N`, `history get|replace JSON|clear`.
- State: `~/.config/cozy/notifications.json` and its lock file.

### [`cozy-notify`](../bin/cozy-notify) — validated notification CLI

A small stdin-only CLI over the shared notification library. It accepts one
bounded JSON request, validates policy hints and lengths, calls `notify-send`
with a timeout, suppresses backend text, and returns only fixed failure reasons.

- Normal caller: other Cozy helpers; usable by trusted local scripts.
- Commands: `send` (JSON on stdin), `status`.
- Diagnostics: records only delivery outcome/status, never notification text.

### [`cozy-protect`](../bin/cozy-protect) — encrypted Backblaze B2 backups

Provides the recovery-first backend for explicitly selected personal data. It
uses Restic through Backblaze's HTTPS S3-compatible endpoint, stores the B2
application key and repository password in Secret Service, and keeps only
non-secret destination metadata plus home-relative source paths in Cozy state.
New repositories require a separately saved `0600` recovery record; the
generated repository password is never printed or placed in command arguments.

- Normal caller: the `cozy protect` CLI, Backup Settings page, session watcher,
  and restore browser.
- Commands: `status`, `setup --interactive --recovery-file FILE`, `connect
  --interactive|--recovery-file FILE`, `source
  list|add|remove`, `run`, `snapshots`, `files SNAPSHOT`, `restore SNAPSHOT
  --to-home|--target-root DIR --all|--include PATH`, `check [--read-data]`, `clear
  plan|apply --confirm BUCKET/PATH`, `schedule status|set
  off|hourly|daily|weekly`, `retention status|set|preview|apply|disable`,
  aggregate `progress`, the session-owned `daemon`, and the local-only
  `reset --confirm`.
- State: `~/.config/cozy/protect.json` contains no credentials and begins with
  zero sources; credentials live in the desktop keyring.
- Safety: setup secrets use no-echo interactive prompts or bounded JSON on
  standard input from a trusted UI, missing sources are never created, an
  all-missing source set cannot create an empty snapshot, backend failures
  never echo Restic output, and restores stage privately before applying an
  explicit fail/skip/replace conflict policy. Reset clears local state/keyring
  entries but never deletes the remote repository or recovery records. Clear
  removes only Cozy-tagged snapshots, prunes, verifies, and preserves the
  repository itself. A private aggregate operation record plus a nonblocking
  runtime lock prevent overlapping mutations without storing paths; the session
  watcher catches up missed scheduled intervals and emits content-bounded
  notifications. Retention edits revoke prior cleanup approval; manual apply
  requires the exact repository identity and a token bound to the dry-run
  keep/remove set. Approved cleanup runs only after successful scheduled
  backups. See [BACKUP_CLI.md](BACKUP_CLI.md) for every lifecycle and recovery
  flow, and [BACKUP_TRUST_TEST.md](BACKUP_TRUST_TEST.md) for the pre-data drill.

## Gaming, power, diagnostics, and development

### [`cozy-game-auto`](../bin/cozy-game-auto) — automatic Game mode watcher

Matches live Hyprland client classes against window rules explicitly marked for
automatic Game mode. It remembers the previous Cozy/Focus mode, restores it
when the last game closes, and lets a manual user choice win for the remainder
of the current game session.

- Normal caller: Hyprland autostart watcher and Gaming settings.
- Commands: `status`, `reconcile`, `set-enabled on|off`, `manual cozy|focus|game`.
- State: `~/.config/cozy/game-auto.json`; reads `window-rules.json` and
  `mode.json`.

### [`cozy-game-check`](../bin/cozy-game-check) — gaming readiness report

Reports the session type, CachyOS kernel, current desktop mode, monitor/VRR
state, XWayland, and availability of GameMode, Gamescope, Steam, and Wine. It is
diagnostic only.

- Normal caller: System/Gaming settings, Doctor, and support work.
- Commands: `status [--json]`.

### [`cozy-gpu`](../bin/cozy-gpu) — GPU diagnostics and NVIDIA setup

Detects Intel/AMD/NVIDIA PCI display controllers and checks DRM render nodes,
Vulkan, video acceleration, NVIDIA DRM parameters, and `nvidia-smi`.
`setup` is intentionally NVIDIA-only and delegates driver selection to
CachyOS's `chwd` with sudo.

- Normal caller: System settings, Doctor, and explicit administrator action.
- Commands: `status [--json]`, `setup`.
- Changes: `status` is read-only; `setup` can install/change system drivers and
  requires authentication and a reboot.

### [`cozy-idle`](../bin/cozy-idle) — idle, lock, DPMS, and suspend policy

Validates the machine-local timeout sequence, generates Hypridle configuration,
starts/restarts the user service, honors desktop/game/fullscreen inhibitors,
dims/restores brightness, controls DPMS, locks before suspend, and records a
small bounded power-event trace for recovery diagnostics.

- Normal caller: Hyprland autostart, Hypridle callbacks, Power settings, and
  Doctor.
- Commands: `start`, `restart`, `daemon`, `generate`, `allow-idle`, `lock`,
  `dim`, `restore-brightness`, `dpms enable|disable`, `wake`, `resume`,
  `suspend`, `validate`, `status`.
- State: generated `~/.config/cozy/generated/hypridle.conf` and
  `~/.local/state/cozy-desktop/power-events.log`; reads `host.env` and mode.

### [`cozy-lock-status`](../bin/cozy-lock-status) — Hyprlock text provider

Prints a short battery line or the hostname for Hyprlock's periodically updated
labels. It has no persistent state and performs no action.

- Normal caller: Hyprlock.
- Commands: `battery`, `host`.

### [`cozy-ipc`](../bin/cozy-ipc) — communication CLI

Exposes the shared typed IPC library to shell scripts and administrators. It can
query only allowlisted Hyprland JSON resources, reload configuration, or invoke
allowlisted Quickshell targets/methods.

- Normal caller: other helpers, keybindings, settings, and diagnostics.
- Commands: `status`, `hypr activewindow|binds|clients|devices|monitors`,
  `reload [--config-only]`, `shell TARGET METHOD [ARGUMENT...]`.
- Safety boundary: four-second timeouts, response-size/type checks, and strict
  target/method/argument allowlists.

### [`cozy-log`](../bin/cozy-log) — diagnostic event viewer

Reads the bounded structured event log, displays aggregate status or recent
events, and can clear it. It does not accept arbitrary messages for recording.

- Normal caller: the user, `cozy status`, Doctor, and support bundles.
- Commands: `status [--json]`, `list [--limit N] [--json]`, `clear`.
- State: `~/.local/state/cozy-desktop/events.json`.

### [`cozy-dev`](../bin/cozy-dev) — developer workstation manager

Reports Neovim/Lazy/Mason/tool availability, installs missing system developer
packages through the setup script, synchronizes Lazy plugins/Mason tools/
Treesitter parsers, and runs their health checks.

- Normal caller: a developer using `cozy dev`.
- Commands: `status [--json]`, `setup [OPTIONS]`, `sync`, `health`.
- State: Neovim's normal data directories under `~/.local/share/nvim/`.
- Network boundary: `sync` can download third-party Neovim plugins and tools;
  unlike `status` and `health`, it is an explicit supply-changing action.

## Shared Python modules

These four files are imported by executables above. They are not standalone
commands and should not be launched directly.

### [`cozy_state.py`](../bin/cozy_state.py) — internal secure JSON storage

Provides private-directory creation, mode-`0600` files, advisory locking,
same-directory atomic replacement, file/directory `fsync`, typed reads,
normalization, and ordered schema migrations through `JsonStore`.

### [`cozy_ipc.py`](../bin/cozy_ipc.py) — internal IPC boundary

Provides typed, timeout-bounded execution for allowlisted Hyprland queries,
configuration reloads, and Quickshell calls. Backend output is capped and is not
leaked through public error messages.

### [`cozy_notify.py`](../bin/cozy_notify.py) — internal notification boundary

Defines and validates the notification request schema, maps privacy/history
policy to freedesktop hints, delivers through `notify-send` with a timeout, and
records only content-free outcomes.

### [`cozy_log.py`](../bin/cozy_log.py) — internal privacy-safe event log

Allows only reviewed component/event identifiers, severities, categorical
outcomes, integer status codes, and UTC timestamps. It rejects free-form
messages and bounds the log by age and count.

## Practical reading order

To understand the implementation without reading all 38 files at once:

1. Start with [`cozy`](../bin/cozy), which shows the public command map.
2. Read one feature helper such as [`cozy-storage`](../bin/cozy-storage) or
   [`cozy-theme`](../bin/cozy-theme).
3. Read [`cozy_state.py`](../bin/cozy_state.py) for persistence and
   [`cozy_ipc.py`](../bin/cozy_ipc.py) for system communication.
4. Follow the matching controller under `config/quickshell/components/` to see
   how the UI consumes the helper's JSON.

Every Python executable uses the standard library and local Cozy modules;
`cozy-network` and `cozy-storage` additionally import `gi`/PyGObject supplied by
the signed `python-gobject` system package. The runtime helpers do not install or
download Python packages.
