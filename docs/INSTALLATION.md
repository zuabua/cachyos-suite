# Installation and VM testing

The installer currently targets CachyOS and other Arch-based systems. It is an
early bootstrapper, not yet a release installer.

## Preview changes

```bash
./install.sh --dry-run
```

## Install dependencies and link configuration

```bash
./install.sh --install-packages
```

Existing configuration paths are moved beneath
`~/.local/state/cozy-desktop/backups/` before links are created. The installer
does not overwrite `hosts/local.env` after its first creation. Each run records
the exact paths it changes.

## Restore the previous configuration

Preview restoration of the latest non-restored installation:

```bash
./install/restore-latest.sh --dry-run
```

Apply it:

```bash
./install/restore-latest.sh
```

Restore removes links created by that installation and moves the original
paths back into place. It refuses to overwrite a path that is no longer a
symbolic link, protecting changes made after installation. Packages are left
installed because they may be used by other parts of the system.

Edit `hosts/local.env` using monitor names reported by:

```bash
hyprctl monitors all
```

Then run the environment check:

```bash
./install/doctor.sh
```

The current Hyprland configuration targets version 0.55 or newer and uses its
Lua configuration provider. Quickshell targets the 0.3 API. These requirements
will be validated and pinned after the first clean VM installation.

## Wallpapers

The installer creates `~/Pictures/Wallpapers`. Add JPG, PNG, WebP, AVIF, or BMP
images there, then press `Super+W` to open the wallpaper picker. Selections are
stored per monitor in `~/.config/cozy/wallpapers.json` and restored on login.

## Themes

Open **Cozy Settings → Appearance** to choose an interface style independently
from a color scheme. **Cozy** preserves the original warm glass treatment,
**Clean** uses tighter geometry and quieter surfaces, and **Soft** provides
airier spacing and fuller curves. **Still** uses opaque flat planes,
near-square geometry, heavier monospaced typography, restrained motion, and a
monochrome bar without floating islands. Each style controls shell radii,
density, glass strength, borders, typography families, scale and semantic
weights, motion timing, bar
proportions, and bar emphasis without replacing the selected colors. The
matching **Quiet Forest** color scheme is inspired by fog green, charcoal,
parchment, muted gold, and signal blue.

When Still is active, **Appearance → Floating bar contrast** can use Automatic,
Dark text, or Light text independently for the primary and secondary display.
Automatic samples the wallpaper behind each bar, while the fixed modes provide
a reliable correction for photographs whose average brightness is misleading.

Quick Settings → **Color scheme** chooses a preset or enables **Follow primary
wallpaper**. Automatic mode derives a restrained palette from the primary
monitor's selected wallpaper; changing that wallpaper regenerates the palette.
The active colors are shared by Quickshell, Hyprland window
borders, Kitty, tmux, Hyprlock, fzf, Powerlevel10k, Yazi, Neovim, GTK 3/4,
and Qt Widgets applications. GTK applications use opaque Cozy surfaces and a
small palette-aware folder overlay on Breeze Dark; folder surfaces follow the
active theme accent while their Documents, Downloads, Music, and other glyphs
remain distinct.
Existing Kitty, tmux, and GTK 3 sessions refresh when the theme changes;
restart a shell, Yazi, Neovim, or an already-open GTK 4/Qt application to pick
up its new colors. The Qt bridge environment is loaded for new login sessions.
Interface-style typography is also generated for Kitty, GTK 3/4, Hyprlock,
and future SDDM installs, so changing style affects more than the shell alone.

The same controls are available from the terminal:

```bash
cozy-theme list
cozy-theme set forest-study
cozy-theme mode automatic
cozy-theme style-list
cozy-theme style clean
cozy-theme override accent '#c98b70'
cozy-theme clear-overrides
```

Theme state and generated application adapters live under
`~/.config/cozy/`. Built-in presets remain in the repository's `themes/`
directory, while imported personal themes are stored in
`~/.config/cozy/themes/`. The active interface style is stored separately in
`~/.config/cozy/style.json`; built-in style packs live under `styles/`, and
personal packs can be installed with `cozy-theme style-import FILE`.
See [`THEMING.md`](THEMING.md) for the style-pack and color-scheme formats.

## Screenshots and colors

The installer creates `~/Pictures/Screenshots` and configures the capture tools.
Use `Print` for a full-display clipboard capture, `Super+P` to copy a selected
region, `Super+Ctrl+P` to save one, `Shift+Print` to annotate one in Swappy, and
`Super+Shift+C` to copy a color from the screen. `Super+Shift+O` selects a
region, recognizes mixed Japanese and English text, and copies only the result;
the temporary screenshot is deleted. English-only, Japanese-only, and vertical
Japanese modes are searchable from the application launcher or available as
`cozy capture ocr-english|ocr-japanese|ocr-vertical`.

OCR uses Tesseract with the `eng`, `jpn`, and `jpn_vert` trained-data packages.
Check the installed models with `cozy capture ocr-status`. Vertical mode is
separate because it uses the vertical Japanese model and page segmentation.

## Emoji picker

Press `Super+.` to open the searchable emoji picker. Selecting an emoji types
it directly into the window that was focused when the picker opened. The
picker uses rofimoji with its native Wayland fuzzel selector and wtype typer.

## Clipboard history and privacy

Press `Super+V` to open the clipboard history picker. Use the arrow keys to
select an entry, `Enter` to copy it, `Delete` to remove only that entry, and
`Ctrl+Delete` twice within four seconds to clear the complete history. Image
entries show an on-demand preview; its decoded temporary file is private to
the user and removed when the picker closes.

Clipboard privacy is enabled by default for common password-manager window
classes. Manage exclusions under **Cozy Settings → Applications**, including
the one-click focused-app action, or from the terminal:

```bash
cozy clipboard status
cozy clipboard privacy on
cozy clipboard exclude add com.example.vault
cozy clipboard exclude remove com.example.vault
cozy clipboard exclude reset
```

The exclusion applies to future copies while that application is focused; it
does not inspect or delete existing history. Browser extensions share the
browser's application class, so excluding their password fields also requires
excluding the whole browser.

## Universal Inbox

Press `Super+Space` to catch a note, link, command, or code snippet without
leaving the current task. `Enter` adds a line and `Ctrl+Enter` saves. The four
most recent captures stay in the drawer for quick copying or deletion, and the
clear action requires a second click within four seconds.

Captures stay local in the private database
`~/.local/share/cozy/inbox.sqlite3`. The drawer passes text over standard input
instead of command-line arguments, and general status and support output report
only the capture count. Terminal access is available through:

```bash
cozy inbox list
cozy inbox export
cozy inbox delete ID
cozy inbox clear
```

## Lock screen

Press `Ctrl+Alt+L` or use **Lock** in the quick-settings session controls. The
installer exposes the matching configuration at
`~/.config/hypr/hyprlock.conf` through the shared Hyprland configuration link
and installs `cozy-lock-status` for its battery and hostname labels.

The layout and PAM prompt can be rendered safely in a nested compositor, but a
real-session unlock must be tested by the signed-in user. Hyprlock never needs
the user's password during installation.

## Idle and power management

Hypridle stages inactivity rather than suspending abruptly: the internal
display dims after 5 minutes, the session locks after 10, displays power off
after 11, and the system suspends after 30. Activity restores brightness and
display power. Firefox and other media applications can inhibit these stages
through Wayland or D-Bus, while Cozy Game mode defers them explicitly. The
session is always locked before an external or automatic suspend.

Timings are machine-local in `hosts/local.env`:

```bash
COZY_IDLE_DIM_SECONDS=300
COZY_IDLE_LOCK_SECONDS=600
COZY_IDLE_DPMS_SECONDS=660
COZY_IDLE_SUSPEND_SECONDS=1800
COZY_IDLE_SUSPEND_ENABLED=true
```

After changing them, restart the session or Hypridle. Set suspend to `false`
for a machine that should only lock and power off its displays.

Workspace allocation is also machine-local. Cozy keeps workspaces 1–10
available, assigns the first group to the primary display and the remainder to
the optional secondary display, and independently limits how many pills appear
when only one display is connected. Configure these values under **Cozy
Settings → Displays**; the defaults are a 5/5 split and five visible pills.

## Login greeter

The matching login theme targets SDDM with Qt 6. Installing it writes to system
paths, so it is kept as an explicit step rather than part of the user-level
bootstrap. Preview the changes first:

```bash
./install/install-greeter.sh --dry-run
```

Then install and select the theme:

```bash
./install/install-greeter.sh
```

Existing Cozy theme and configuration paths are backed up beneath
`/var/lib/cozy-desktop/greeter-backups/`. The script enables `sddm.service`,
sets the system's default boot target to `graphical.target`, and verifies that
the **Hyprland (uwsm-managed)** session is installed. It does not start or
restart SDDM, so the current session is not interrupted; the greeter takes
effect after the next reboot. The installer snapshots the currently active
Cozy palette, so re-run it after a theme change when you also want the login
screen to match.

## Terminal environment

The bootstrap links the Kitty, tmux, Zsh, Atuin, Yazi, and Neovim
configurations. Zsh uses `Ctrl-R` and `Ctrl-Up` for Atuin while leaving plain Up
on local shell history; fzf provides `Ctrl-T` and `Alt-C`. The authored
Powerlevel10k layout is stored at `config/zsh/p10k.zsh` and linked to
`~/.p10k.zsh`, so its exact layout follows the repository to a new machine.
Fresh installations reserve `~/.nvm` so the official Node/NVM installer and
its documented source command agree. Existing NVM installations under
`~/.config/nvm` remain supported and are not moved; restart Zsh to load either
location automatically.
Running `p10k configure` updates that managed file through the link. A generated
color overlay makes the layout follow the active Cozy palette. The same palette
controls command highlighting, shell completion, and `ls`/eza file-type colors.
Run `y` instead of `yazi` when you want the shell to follow the directory
selected in Yazi.

LazyVim stays close to its upstream defaults while adding a Cozy dashboard,
shared palette, rounded floating surfaces, project navigation, completion,
formatting, linting, tests, and debugging. The maintained language foundation
covers Shell, C/C++, Lua, Python, TypeScript/JavaScript, QML, JSON, YAML, TOML,
Markdown, and Git-aware editing.

Set up the complete developer workstation with:

```bash
./install/dev-setup.sh --install-packages --sync-editor
```

The package step prompts for `sudo`; the editor tools are installed per-user by
Mason. `cozy dev status`, `cozy dev sync`, and `cozy dev health` provide a
repeatable status, update, and diagnostics path. An internet connection is
required for the initial editor sync.

## First-run setup

On a fresh machine, the first Cozy session opens a setup card on the focused
monitor. It discovers connected displays, lets you assign primary and optional
secondary outputs, and offers independent resolution, refresh-rate, scale, and
placement controls. Display changes use the same 15-second keep-or-revert
preview as Cozy Settings. The wizard also opens the wallpaper picker and saves
the staged idle timings. Press **Skip for now** to leave the existing machine
configuration unchanged. Run `cozy-setup reset` if you want to open the wizard
again later.

The unified `cozy` command also exposes the other controls, for example
`cozy theme status`, `cozy mode get`, and `cozy idle status`. The direct
helpers such as `cozy-setup` remain available too.

## Desktop control and recovery

Use `cozy status` for a compact view of the current mode, shell, theme, idle
timings, and onboarding state. `cozy status --json` provides the same state for
scripts.

Cozy also keeps a small private diagnostic event log for low-risk system
transitions. Records contain only fixed event identifiers, severity, categorical
outcomes, numeric status codes, and timestamps—never command arguments, output,
paths, application names, percentages, or stored content. Inspect or clear it
with:

```bash
cozy log status
cozy log list --limit 20
cozy log clear
```

The file is private to the user, retains at most 256 events for 14 days, and is
pruned automatically.

Hyprland queries and shell actions share one bounded communication helper.
Read current availability, inspect an allowlisted compositor resource, or call
an allowlisted shell action with:

```bash
cozy ipc status
cozy ipc hypr monitors
cozy ipc shell settings open appearance
```

Calls time out after four seconds, Hyprland JSON is type-checked and capped at
2 MiB, and failures never echo compositor responses, window titles, or shell
arguments into errors or diagnostics. Ordinary successful hotkey/OSD calls are
not logged.

The shell can be managed without manually finding Quickshell processes:

```bash
cozy shell status
cozy shell restart
cozy shell logs
```

The persistent drop-down terminal is toggled with `F12`. It can also be
controlled explicitly with `cozy terminal show`, `cozy terminal hide`, and
`cozy terminal status`.

The clock popover includes a persistent 25-minute focus timer and 5-minute
break timer. Its state survives shell reloads and suspend, and completed
intervals send a desktop notification. The same controls are available from
the terminal:

```bash
cozy timer status
cozy timer toggle
cozy timer reset
cozy timer select work
cozy timer select break
```

### Local calendar agenda

The agenda reads standard local `.ics`/`.ical` files without requiring a
calendar account or desktop PIM service. Configure one file or one or more
directories with:

```bash
cozy calendar configure ~/Documents/calendar.ics
cozy calendar configure ~/.local/share/vdirsyncer/calendars
cozy calendar status
cozy calendar events 2026-08-29
```

Directories are scanned recursively. If no explicit source is configured,
Cozy checks `~/.local/share/cozy/calendars/` and
`~/.local/share/calendars/`. `cozy calendar clear` removes the explicit source
list. You can alternatively set a colon-separated `COZY_CALENDAR_PATHS` in
`hosts/local.env`; the environment setting takes precedence.

The built-in reader handles timed and all-day events, folded content lines,
UTC and IANA time zones, exclusions and additional recurrence dates, and
common daily, weekly, monthly, and yearly recurrence rules. Unsupported or
malformed data is shown as a source warning while other valid events remain
available. CalDAV synchronization is intentionally separate: any synchronizer
that writes local iCalendar files can feed the agenda.

### Notification history

Notification history is retained across shell reloads and logins for seven
days, up to 80 entries by default. Applications are grouped in the center and
live notification actions are available both in the center and directly on
toasts. Restored entries do not expose stale actions after their originating
application connection is gone.

Notifications carrying the standard transient hint bypass disk persistence.
Applications or local helpers can also set the `x-cozy-private` hint to keep a
notification in memory only. Raw in-memory image data is never written into
the history file.

Inspect, clear, or tune retention from the CLI:

```bash
cozy notifications status
cozy notifications history clear
cozy notifications configure --max-history 80 --retention-days 7
```

History is stored in `~/.config/cozy/notifications.json`. Limits may be set
from 1–500 entries and 1–365 days.

Local Cozy tools deliver alerts through one validated boundary. Battery
warnings remain in history, timer-completion alerts are transient, and
capture/OCR feedback is memory-only because it may contain a saved path or an
OCR error. Check backend availability with `cozy notify status`. Scripts can
send a bounded request over stdin without placing its content in the
`cozy-notify` command line:

```bash
printf '%s\n' '{"summary":"Build complete","body":"The task finished.","transient":true}' \
  | cozy notify send
```

Delivery has a five-second timeout and reports only fixed failure reasons and
status codes. Notification text is never copied into Cozy diagnostic events.

The notification center is keyboard navigable. Use Up/Down (or `J`/`K`) to
move, Left/Right to collapse or expand application groups, Enter for the first
live action, `1`/`2` for a specific inline action, Delete to dismiss, and `Q`
to toggle Quiet mode. Ctrl+Delete starts a four-second clear-all confirmation;
repeat it to confirm, or press Escape to cancel. The pointer **clear all**
control uses the same two-step confirmation.

Run `cozy doctor` for read-only diagnostics. `cozy repair` restores the
suite-managed links, regenerates the theme and idle configuration, reapplies
the saved desktop mode, and restarts the shell. Use `cozy repair --dry-run` to
preview those actions or `cozy repair --no-restart` to leave Quickshell alone.

## Cozy Settings

Open Quick Settings and select the gear in its header, launch **Cozy Settings**
from the application launcher, or run:

```sh
cozy settings
cozy settings applications
cozy settings power
```

The large centered settings overlay keeps detailed preferences out of the
small Quick Settings popover. Its searchable sidebar currently provides live
pages for Appearance, Displays, Applications, Power, Notifications, Gaming,
and System diagnostics. Changes apply immediately and use the same controllers
and persisted state as the bar and command-line tools.

Under **Appearance**, the primary and secondary bars can independently show or
hide Launcher, Workspaces, Clock, Media, Quick Settings, Notifications, Audio,
and Battery. A single-display session uses the primary layout. Changes are
stored in `~/.config/cozy/bar.json`; inspect or restore them with:

```sh
cozy bar status
cozy bar reset
```

Quick Settings remains the home for immediate Wi-Fi, Bluetooth, Focus, Gaming,
theme, and brightness actions. Default application workspace rules have moved
to **Cozy Settings → Applications**.

## Saved Wi-Fi networks

Open the Wi-Fi detail page from Quick Settings or choose **Choose or manage
networks** under **Cozy Settings → Connectivity**. The collapsed saved-network
section includes profiles that are currently out of range. It marks the active
profile and whether inactive profiles reconnect automatically.

Select **forget** twice within four seconds to delete a profile. Forgetting the
active profile also disconnects it; no live profile is removed during
installation or diagnostics. The read-only list is available from a terminal:

```sh
cozy network status
```

`cozy network forget UUID` is available for explicit scripted administration.
The status output contains profile names and identifiers but never passwords.
Authentication, timeout, network-loss, and missing-secret failures appear
inline in the Wi-Fi page with a suggested recovery action.

## Bluetooth pairing and removal

Open Bluetooth details from Quick Settings or **Cozy Settings → Connectivity**.
Selecting a new device starts a temporary BlueZ `KeyboardDisplay` agent for
that pairing only. The panel can confirm a displayed passkey, accept a PIN or
numeric passkey, show a code that must be typed on the other device, authorize
a requested service, or cancel the exchange. Authentication rejection,
timeouts, missing devices, blocked devices, and adapter-off states remain
visible with a recovery suggestion. Nearby devices keep a stable order while
the page is open. Pairing has a visible 30-second deadline, and Cozy reports
success only after the resulting connection remains active for a short
verification period; a brief connect-then-disconnect is reported as a failure.

The collapsed paired-device section is separate from ordinary connect and
disconnect actions. Select **remove** twice within four seconds to forget a
device. Removing a connected device also disconnects it and says so during
confirmation. Installation and diagnostics never pair with or remove devices;
physical confirmation should be tested only with hardware you own.

## Removable storage and phones

The Storage tile in Quick Settings appears beside the other immediate hardware
controls. Open its detail page to inspect attached USB filesystems and SD cards,
open them in Thunar, safely remove them, or disable automatic mounting. Internal
NVMe/SATA system partitions never appear in this list and cannot be passed to
the storage actions.

Android phones and media players using MTP appear in a separate **Phones**
section. Cozy discovers them through Gio's typed GVfs volume monitor, assigns an
opaque session ID, and re-resolves that ID before every action. **Browse** mounts
the live MTP volume when needed and opens its validated `mtp://` location
explicitly in Thunar. If access is unavailable, unlock the phone, select **File
transfer**, approve the computer on the device, and retry. Cancellation,
permission rejection, backend restart, and disconnection receive separate
feedback. Phone URIs are never accepted directly from the command line.

Automatic mounting is enabled by default. A session watcher mounts ordinary
new media through UDisks and sends a notification with **Open** and **Safely
remove** actions. Safe removal always unmounts first and then requests hardware
power-off when the reader supports it; a busy filesystem stays mounted and
shows a recovery message instead. When available, that message identifies up to
three applications holding the filesystem without exposing paths, filenames,
command arguments, or process IDs. Inspect or control the same flow with:

Locked LUKS and BitLocker volumes show **Unlock** instead of an unusable Open
action. Cozy accepts the passphrase in a masked field, clears it immediately on
submission, and sends it to UDisks only over stdin through a key-file descriptor.
After unlocking, Cozy mounts the cleartext mapper and opens it in Thunar. Safe
removal reverses that sequence by unmounting, locking the encrypted container,
and then requesting hardware power-off. Passphrases are never accepted as
command arguments or written to state, output, notifications, or logs.

```sh
cozy storage status
cozy storage automount off
cozy storage automount on
cozy storage open /dev/sdX1
cozy storage unlock /dev/sdX1 --open  # reads one passphrase line from stdin
cozy storage eject /dev/sdX1
cozy storage open-phone OPAQUE_ID
```

Only devices present in the live removable-media inventory are accepted.
Fresh installations include UDisks, GVfs, Thunar volume integration, Tumbler
image thumbnails, and Ristretto as the default image viewer. Xarchiver and the
Thunar archive plugin add Create Archive, Extract Here, and Extract To actions
for common archive formats.
Fresh installations include `gvfs-mtp`, `libmtp` through its dependencies, and
Thunar. The phone must expose MTP/File transfer; charge-only and PTP/camera modes
do not appear as browseable phones.

## Application launcher ranking

The launcher accepts partial words, multiple words, and ordered-character fuzzy
matches—for example, `frfx` finds Firefox. Exact and prefix matches remain
strongest. When the search is empty, recently and frequently launched apps
gently rise above the alphabetical list; usage is only a tie-breaker during a
search and cannot outweigh a substantially better text match.

Launcher history stores only the desktop-entry ID, launch count, and last-used
timestamp under `~/.local/state/cozy-desktop/launcher.json`. It never stores
search queries. Inspect or reset it with:

```sh
cozy launcher status
cozy launcher clear
```

Launcher execution is observable rather than fire-and-forget. If an
application was removed, a recent file moved, a command is missing, or an
opener returns an error, the launcher stays available and shows a compact
reason below the category row. Press `Enter` to retry the same selection, use
the arrows to choose another result, or press `Escape` to close. Successful
launches remain quiet, and failed applications are not added to usage history.

## Desktop modes

Use the Focus and Gaming quick-setting tiles to switch presentation modes.

### Default application workspaces

Open **Cozy Settings → Applications**. The page identifies the application that
was focused before the overlay opened; select workspace 1–10 to make future
windows from that app open there. **Follow app** changes to that workspace when
the app opens. Leave it off to place the window quietly in the background.

**Game options** makes the matching window opaque, confines its pointer, and
marks it eligible for tearing while Gaming mode is active. This is opt-in
because tearing support is experimental and is useful mainly for fullscreen
games. Remove a saved rule from the same page at any time.

The equivalent command-line interface is:

```sh
cozy windows status
cozy windows assign-active 3
cozy windows assign-active 3 --follow --game
cozy windows remove <rule-id>
```

Rules are stored in `~/.config/cozy/window-rules.json`; generated Hyprland Lua
lives under `~/.config/cozy/generated/`.

### NVIDIA graphics

The installer checks PCI display controllers. On a machine with NVIDIA
graphics, `./install.sh --install-packages` asks CachyOS Hardware Detection
(`chwd --autoconfigure`) to select the driver profile appropriate to the GPU and
installed kernel. Intel- and AMD-only machines skip this step and receive no
NVIDIA-specific settings. An already loaded NVIDIA DRM driver is also left
alone. This follows the current [CachyOS Hardware Detection guidance](https://wiki.cachyos.org/features/chwd/chwd/)
instead of hard-coding a kernel-specific NVIDIA package.

Inspect graphics state or repeat hardware setup with:

```sh
cozy gpu status
cozy gpu setup
cozy doctor
```

Reboot after installing an NVIDIA profile. The doctor then verifies that
`nvidia_drm` loaded and reports its DRM modeset/fbdev state.

### Backups, updates, and removal

Create and inspect rollback points with `cozy backup before-change` and
`cozy backup list`. Restore one with `cozy rollback SNAPSHOT_ID`; rollback
creates an extra safety snapshot first. `cozy update check` refuses a dirty
project tree, while `cozy update apply` snapshots state before a fast-forward.

## Encrypted Backblaze B2 backups

The complete operations and disaster-recovery handbook is
[BACKUP_CLI.md](BACKUP_CLI.md). The summary below covers the usual first run.

`cozy protect` is deliberately separate from `cozy backup`: the latter saves
Cozy's own configuration for rollback, while Protect saves selected personal
data as encrypted Restic snapshots in Backblaze B2.

Fresh installations have no backup sources. Cozy neither assumes nor creates
Documents, Pictures, Projects, or any other personal folder. The first backend
milestone accepts existing files and directories beneath the current home
directory and stores them relative to that home, allowing a repository created
as one username to restore beneath another user's `$HOME`.

Create a scoped read/write Backblaze application key for the chosen bucket and
use the exact HTTPS S3 endpoint shown by Backblaze. To initialize a new
repository, pass one bounded JSON object on standard input:

```json
{
  "endpoint": "https://s3.eu-central-003.backblazeb2.com",
  "bucket": "your-existing-bucket",
  "repository_path": "cozy/restic",
  "key_id": "your-application-key-id",
  "application_key": "your-secret-application-key"
}
```

```bash
cozy protect setup --interactive \
  --recovery-file /an/existing/private/folder/cozy-recovery.json
```

The interactive path prompts without echoing either secret. The JSON boundary
is for the future trusted Settings caller; do not place that object or either
secret directly in command arguments. Omitting `repository_password` generates
a strong password. Before initializing B2, Cozy creates the requested recovery
record as a new `0600` file and refuses to overwrite an existing file.
Move its contents into a password manager, then remove the exported file when
it is no longer needed. The record contains the B2 connection details,
application key, and irreplaceable Restic repository password. Operational
credentials are stored in Secret Service; `protect.json` never contains them.
The core package set includes both the libsecret client and GNOME Keyring as
the Secret Service provider. A setup that uses another compatible provider,
such as an explicitly enabled password-manager service, may replace GNOME
Keyring only after `secret-tool` storage and lookup are verified in the live
user session.

Connecting a fresh Cozy installation to an existing repository uses the same
stdin object with `repository_password` included:

```bash
cozy protect connect --interactive
cozy protect connect --recovery-file /path/to/cozy-recovery.json
```

The recovery-file form requires a regular private file owned by the current
user and never echoes its contents. It is the preferred recovery path when the
export still exists; interactive mode is useful when the fields live only in a
password manager.

If setup finds a repository already present at the selected prefix, it stops
before creating another recovery record and directs the user to connect with
the original record or choose a new prefix. `cozy protect reset --confirm`
clears only Cozy's local profile and keyring entries. It deliberately preserves
the remote B2 objects and every exported recovery record; an abandoned remote
repository must be removed explicitly in Backblaze or left in place while a
new repository path is selected.

Sources are always explicit:

```bash
cozy protect source add "$HOME/Documents/Testfolder"
cozy protect source list
cozy protect run
```

A missing source remains visible as unavailable, is not recreated, and does
not stop other available sources from being protected. If every source is
missing—or none were chosen—the backup is refused rather than recording a
misleading empty snapshot. Parent and child sources cannot overlap.

Inspect and restore a precise snapshot selection with:

```bash
cozy protect snapshots
cozy protect files SNAPSHOT_ID
cozy protect restore SNAPSHOT_ID --target-root /mnt/recovery --all
cozy protect restore SNAPSHOT_ID --to-home \
  --include Documents/Testfolder
cozy protect restore SNAPSHOT_ID --target-root /mnt/recovery \
  --include Documents/Testfolder
```

The first form rebuilds `$HOME/Documents/Testfolder`; the second rebuilds
`/mnt/recovery/Documents/Testfolder`. Multiple `--include` options select
unrelated files or subfolders without restoring their siblings. Restore output
is staged in a private mode-`0700` directory on the selected destination
filesystem. Cozy checks that the filesystem has room for both the staged and
placed copies before downloading, avoiding size-limited runtime memory and a
foreseeable partial placement. Existing destination content causes a safe
failure by default; `--conflict skip` preserves existing files,
while the explicitly destructive `--conflict replace` replaces only collisions
and never deletes unrelated destination content.

`cozy protect check` verifies repository metadata and `--read-data` performs a
fuller stored-data read. `cozy protect clear plan` previews snapshot cleanup;
`clear apply --confirm BUCKET/PATH` removes Cozy snapshots, prunes unreferenced
data, and verifies the retained repository. Permanent prefix/bucket erasure is
documented separately in [BACKUP_CLI.md](BACKUP_CLI.md). Cozy Settings → Backup
provides the graphical create/connect/recovery flow, explicit source management,
live repository overview, backup/check actions, and local disconnect. Scheduling,
aggregate long-running progress, catch-up after sleep/offline periods, and
privacy-safe outcome notifications are integrated. The same page also browses
snapshot contents and selectively restores exact files or folders to their
original home-relative locations or another existing root, with reviewed
fail/skip/replace collision handling. Retention preview and cleanup policy are
integrated on the same page. Compact, Balanced, and Extended policies remain
disabled after selection until Restic produces an exact removal preview and the
user confirms it. The confirmation is bound to that preview and becomes stale
if snapshots or policy change. An approved policy runs only after successful
scheduled backups; editing it requires review again. Before selecting real
sources, complete [BACKUP_TRUST_TEST.md](BACKUP_TRUST_TEST.md) against a
disposable bucket and repository path.

`cozy support-bundle` creates a diagnostics archive with versions, monitor
metadata, graphics checks, Doctor output, and only the aggregate diagnostic
event summary. It excludes the individual event list, host configuration,
calendar and notification content, clipboard data, and shell history.

`install/uninstall.sh` is a dry run by default. After reviewing it, use
`install/uninstall.sh --apply` to remove links owned by this checkout and
restore originals recorded by the installer.
`Super+F12` also toggles Game mode. Focus mode reduces motion and bar content;
Game mode removes expensive compositor effects and hides the primary bar.
Both modes enable Quiet notifications and restore the previous notification
preference when returning to Cozy mode.

Automatic Game mode is deliberately opt-in. In Cozy Settings → Applications,
enable **Game options** and **Auto mode** while saving an application rule, or
toggle automatic activation for an existing game rule under Cozy Settings →
Gaming. The global Gaming switch can pause all automatic profiles. Matching a
saved Hyprland application class enters Game mode; closing the last matching
client restores the previous Cozy or Focus mode. A manual mode change wins for
the rest of that game's current session.

Inspect or pause the watcher from a terminal with:

```bash
cozy game-auto status
cozy game-auto set-enabled off
cozy game-auto set-enabled on
```

For automatic crash-safe restoration around a game command, launch it through:

```bash
cozy-mode run <game command and arguments>
```

## Manual shell test

From a running Hyprland session:

```bash
cozy-shell
```

Quickshell watches its configuration files and should reload as they change.
Use `qs log` to inspect shell errors during development.

## Isolated nested development

The shell can be tested in a nested Hyprland window without installing or
linking its configuration. From the existing Hyprland session, run:

```bash
./bin/cozy-nested
```

The nested session uses `Alt` instead of `Super`, preventing its core bindings
from colliding with the parent session. Useful initial bindings are:

```text
Alt+Q       Open a terminal inside the nested session
Alt+1…0     Switch nested workspaces
Alt+h/j/k/l Focus nested windows
Alt+Escape  Exit the nested session
```

The launcher uses the repository configuration directly. It does not run the
installer, replace anything in `~/.config`, start another authentication agent,
or apply physical-monitor assignments. It discovers the child compositor's
Wayland display and Hyprland socket before starting Quickshell, and stops the
shell automatically when the nested compositor exits. Runtime errors from both
processes remain visible in the launching terminal. The launcher asks the
parent compositor to fullscreen only the newly created nested window before
starting Quickshell, giving the virtual output stable dimensions instead of a
tiled half-screen allocation.

Nested rendering exercises the real GPU through the parent Wayland compositor
and is suitable for shell layout, blur, animations, and interaction work. It
does not validate the greeter, true session locking, physical monitor routing,
direct scanout, VRR, or tearing.
