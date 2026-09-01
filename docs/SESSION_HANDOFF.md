# Cozy Desktop session handoff

Last updated: 2026-09-01

This is the single starting document for the next Cozy development session.
Read it before choosing work. Use `ROADMAP.md` for milestone scope and
`docs/FEATURE_STATUS.md` for detailed validation gaps; completed implementation
history intentionally no longer lives here.

## Start here

- Repository: `/home/zua/Documents/cachyos-suite`
- Cozy is the user's live daily Hyprland/Quickshell session.
- The working tree is intentionally very dirty and contains many valid untracked
  files. Every existing change belongs to the user. Never reset, clean, or
  overwrite unrelated work.
- Current interface style: **Still**.
- Current color scheme at handoff: **Catppuccin Frappé**.
- The shell was reloaded successfully after the latest work. Its only recent
  warning is the known desktop-portal app-ID registration warning.
- The complete automated suite passes: **77 tests**.
- `gvfs`, `gvfs-mtp`, `thunar-volman`, `tumbler`, and `ristretto` are installed;
  `udisks2` was already present. `restic` 0.19.1 and the libsecret client are
  installed for the new backup backend; GNOME Keyring 50 is installed and its
  user socket is active as the Secret Service provider. The removable-device
  watcher is active and starts with Hyprland.

The user prefers continuing visible daily-driver quality before returning to
deep architecture, release packaging, or broad clean-machine testing.

## User preferences and decisions

- Aim for a coherent, quiet, proper desktop experience rather than a collection
  of widgets.
- Keep interaction concise and uncluttered. Status should be discoverable
  without permanent telemetry everywhere.
- Still is the flat reference-inspired style: square structural corners,
  heavier monospaced typography, no painted top-bar strip, and glyphs/text
  floating over the wallpaper.
- Other styles must retain their authored rounded/frosted presentation. Do not
  leak Still-specific geometry or monochrome behavior into them.
- Firefox, VLC, games, video applications, and unknown apps stay opaque.
- Preserve the existing Powerlevel10k layout.
- Keep keybindings comfortable on a Danish keyboard; avoid awkward punctuation
  shortcuts.
- Features should be toggleable when that adds real value.
- Manual color selection must remain independent of wallpaper-derived colors.
- Use real system state. Do not add decorative fake activity.
- Continue focused checks after each change, but defer the full clean-VM and
  hardware torture pass until the desired feature set is settled.
- Clock/locale customization was explicitly skipped for now.
- Shared configuration architecture is intentionally paused while user-facing
  polish remains useful.

## What Cozy currently is

### Desktop foundation

- Hyprland 0.55+ Lua configuration launched through UWSM.
- Workspaces 1–5 belong to the primary monitor and 6–10 to the secondary by
  default; allocation and the single-display visible count are configurable.
- Cozy, Focus, and Game modes persist and restore compositor/shell behavior.
- Inhibitor-aware idle dim, lock, DPMS, suspend, and wake restoration.
- Matching Hyprlock and an installable SDDM theme.
- Shared interface style, color, and typography across Quickshell, Hyprland,
  Kitty, tmux, Zsh/Powerlevel10k, fzf, Yazi, Neovim, GTK 3/4, Qt Widgets,
  Hyprlock, and future SDDM installs.
- Cozy, Clean, Soft, and Still interface styles plus manual, wallpaper-derived,
  editable personal palettes and Catppuccin color schemes.

### Shell and daily controls

- Multi-monitor floating bar with launcher, workspaces, active application,
  clock, media, quick settings, notifications, audio, and battery modules.
- Per-monitor configurable bar visibility and Still-only Automatic/Dark/Light
  wallpaper-aware foreground contrast.
- Still shows the active workspace as one solid square in the resolved bar
  foreground; inactive workspaces remain numbered.
- Application launcher/command palette, clipboard picker with privacy rules and
  image previews, universal inbox, wallpaper picker, keybind drawer, hardware
  OSD, onboarding, notification center/toasts, calendar, and Pomodoro timer.
- Audio output/input/device/application-stream controls; Wi-Fi including
  enterprise authentication; Bluetooth pairing and removal; internal and
  DDC/CI brightness; session and power actions.
- Screenshot, annotation, color picking, and English/Japanese/vertical OCR.
- Persistent `F12` drop-down terminal and Cozy-themed passive-completion
  LazyVim workstation.
- Searchable Settings overlay covering Appearance, Audio, Connectivity, Input,
  Keyboard, Displays, Applications, Power, Notifications, Gaming, and System.
- Recovery-first encrypted Backblaze B2 backup backend with explicit
  home-relative sources and selective home/alternate-root restores.

### Reliability and suite tooling

- Unified `cozy` CLI, doctor, repair, safe lifecycle/update/rollback commands,
  privacy-safe support bundles, fixed-schema diagnostics, bounded notification
  delivery, typed Hyprland/Quickshell IPC, shared command execution, secure
  JSON persistence, and reusable QML primitives.
- Keyboard focus, Enter/Space activation, Escape dismissal, accessibility
  labels/actions, disabled-state explanations, and focus rings across shared
  controls and major overlays.

## Completed tonight

### Encrypted Backblaze B2 backup foundation

- `cozy protect` now provides the non-graphical Restic backend through
  Backblaze's HTTPS S3-compatible endpoint. It can initialize a new repository,
  reconnect an existing one, run backups, list snapshots/files, selectively
  restore, and verify repository metadata or stored data.
- The real `zuabua-desktop-backup/cozy/restic` repository is initialized and
  reconnected through the private recovery record. Both credentials are now in
  GNOME Keyring and `protect.json` is configured without secrets. The user
  explicitly selected `$HOME/Documents`; the first real B2 snapshot completed
  successfully with 268 files across 56 directories (about 2.0 MB of source
  data and 2.1 MB added). Snapshot listing immediately read it back from B2.
  The entire Documents tree was restored beneath `/home/zua/testbackup`; a
  recursive comparison found only `docs/SESSION_HANDOFF.md` different because
  that live file had been updated after the snapshot. This validates encrypted
  upload, listing, alternate-root layout, restoration, and file contents. The
  user still needs to transfer `~/Documents/cozy-recovery.json` into their
  password manager before removing that local export; because Documents was
  the selected source, this first encrypted snapshot also contains that file.
- A fresh install starts with zero sources and creates no assumed personal
  directories. Only explicitly selected existing paths beneath `$HOME` are
  accepted in this first milestone; overlapping parent/child selections are
  rejected. Missing sources remain visible and available siblings continue,
  while an all-missing set is refused rather than producing an empty snapshot.
- Sources are backed up relative to the active home. A selected
  `Documents/Testfolder` subtree can restore as
  `$HOME/Documents/Testfolder`—including after a username change—or beneath an
  alternate root such as `/mnt/recovery/Documents/Testfolder` without restoring
  the rest of Documents.
- Restore data is staged privately on the selected destination filesystem after
  a conservative free-space preflight. Existing content fails safely by
  default, with explicit skip or replace policies; unrelated
  destination content is never deleted.
- New repositories receive a generated Restic password and require an explicit
  non-overwriting `0600` recovery record for transfer into a password manager.
  The B2 application key and repository password are stored in Secret Service,
  never in `protect.json`, arguments, backend output, diagnostics, or normal
  command output. Human setup uses explicit no-echo interactive prompts; the
  bounded stdin JSON boundary is reserved for a trusted future Settings caller.
- Eight focused fake-Restic/keyring fixtures cover fresh state, private recovery
  and configuration files, source validation, disappearance, privacy-filtered
  snapshot output, selective rebasing, and conflicts. `restic` and `libsecret`
  are in the core package manifest and installed on the current machine. A
  local real-Restic 0.19.1 drill confirmed relative snapshot layout, JSON
  initialization/listing, exact include restoration, and target-root rebasing.
- Setup now probes the destination before writing a new recovery record and
  gives a fixed recovery-oriented error when that prefix already contains a
  repository with another password. `cozy protect reset --confirm` clears only
  local state and keyring entries; remote objects and exported recovery records
  are always preserved.
- `connect --recovery-file FILE` securely consumes an owned, non-symlinked
  private recovery record without echoing its contents; interactive connect
  remains available when the fields live only in a password manager.
- `cozy protect clear plan` previews every Cozy-tagged snapshot at the exact
  configured bucket/path. `clear apply --confirm BUCKET/PATH` requires that
  identity verbatim, forgets only Cozy-tagged snapshots, prunes unreferenced
  data, and verifies the retained repository. Re-running it can finish pruning
  after an interruption even when no snapshots remain. Full B2 prefix/version
  or bucket erasure remains an explicit Backblaze operation.
- `docs/BACKUP_CLI.md` is the complete terminal handbook for B2 preparation,
  new and existing repositories, explicit sources, backup, inspection,
  selective restore, keyring/key-rotation recovery, local reset, snapshot
  clearing, and permanent remote removal. The real test repository has not yet
  been cleared; the user intends to destroy it after reviewing the completed
  test and guide.
- Cozy Settings now has a live Backup page backed by one shared
  `BackupController`. Its disconnected state offers new-repository,
  existing-repository, and private recovery-file flows. Masked B2 and Restic
  secrets cross only bounded stdin and clear as soon as the helper accepts
  them. The connected overview shows sanitized repository, backend, source,
  and latest-snapshot status; it manages explicit sources, runs backups and
  repository checks, and uses two-step confirmation for local disconnect.
  No source or recovery directory is assumed or created. Launcher search and
  `cozy settings backup` open the allowlisted page directly.
- The post-reset disconnected page was loaded in the live shell and visually
  checked under Still/Catppuccin Frappé. It renders cleanly with zero sources;
  fresh Quickshell logs contain only the existing portal app-ID warning. Three
  focused GUI/controller tests cover wiring, stdin-only secret transport and
  clearing, all three setup paths, and explicit-source behavior.
- The Backup page now includes the selective snapshot/restore browser. It loads
  privacy-filtered paths for one concrete snapshot, searches them locally,
  exposes file/folder rows as accessible checkboxes, and collapses overlapping
  parent/child selections rather than silently restoring siblings. An
  unfiltered view renders at most 500 paths; filtering still reaches matches
  from the complete loaded response. Restore review supports original `$HOME`
  placement or another existing root and explicit fail/skip/replace collision
  policy, with a second confirmation before the CLI stages or writes anything.
  Long labels now use row-aware widths and remain inside their buttons.
- Because the real profile is intentionally reset, the connected restore state
  was rendered through a temporary non-networked mock controller, captured and
  visually checked under Still/Catppuccin, then automatically closed and
  removed. No B2/keyring state was recreated. The live production shell also
  reloaded the new component with no QML errors.
- `cozy protect schedule set off|hourly|daily|weekly` now persists session-aware
  automation. Enabling waits one full interval instead of uploading
  unexpectedly; after sleep, offline time, or logout, the session daemon catches
  up when due. Failures or overlaps retry after 15 minutes. One nonblocking
  runtime lock prevents backup, restore, check, cleanup, and local reset from
  racing across CLI, GUI, and daemon processes. A separate singleton daemon lock
  prevents duplicate watchers.
- `cozy protect progress` exposes only phase, percentage, aggregate file/byte
  counters, remaining time, and outcome in a private state record. Restic's
  `current_files` values are never retained. A missing operation lock converts
  an abandoned running record into failure after a crash. Backup Settings polls
  this record once per second, renders progress and the next/last scheduled run,
  and disables conflicting actions while work is active.
- Scheduled success is a quiet transient notification. Failure and unavailable
  source notifications contain only a fixed explanation or count and point to
  Backup Settings—never paths, filenames, repository metadata, or credentials.
  The live disconnected daemon returned `not-configured`, then one session-owned
  watcher was confirmed running. A non-networked connected-state mock visually
  validated daily selection and 58% file/byte/time progress; the pass caught and
  fixed progress-title/percentage alignment before the harness was removed.
- Retention is now the final integrated Protect layer. State defaults to a
  disabled Balanced policy (24 hourly, 7 daily, 5 weekly, 12 monthly, 3 yearly).
  CLI `retention set` accepts custom counts and always revokes prior automation;
  `retention preview` uses Restic's own JSON dry run and returns privacy-filtered
  exact keep/remove lists. A SHA-256 token binds policy plus snapshot IDs to the
  preview, so a changed policy or intervening snapshot makes manual apply refuse
  rather than deleting a different set. Apply also requires the exact configured
  `bucket/path`, prunes only when snapshots expired, verifies after pruning, and
  only then enables automatic cleanup. `retention disable` preserves the counts.
- Approved cleanup runs only after a successful scheduled backup. Backup and
  cleanup outcomes remain distinct: new data stays recorded as successfully
  protected if cleanup fails, while a fixed path-free notification asks for
  attention. The operation lock serializes preview/cleanup against backup,
  restore, checks, clear, and reset.
- Backup Settings exposes Compact, Balanced, and Extended presets, current
  enabled/outcome state, exact scrollable removals, dry-run messaging, two-step
  apply/enable confirmation, and confirmed disable. Labels were kept short to
  avoid the button overflow previously found elsewhere in the page.
- `docs/BACKUP_TRUST_TEST.md` is the new destructive-safe acceptance handbook.
  It starts with a disposable B2 bucket/path and deterministic fixture, then
  covers permissions/keyring privacy, changed generations, hash-verified full
  and selective restores, all conflict modes, home rebasing, missing sources,
  local-state-loss recovery, interruption/locking, live GUI and scheduler
  checks, preview-bound retention, optional B2-key rotation, full data reads,
  teardown, and a real-data go/no-go checklist.
- The `Host+R` launcher initially displayed Backup Settings but rejected it as
  no longer available because `bin/cozy-launcher` had not added `backup` to its
  independent Settings-page allowlist. The allowlist and regression assertion
  now include it; the exact live launcher execution completed successfully and
  opened Backup Settings.
- Full-snapshot restore is now first-class instead of requiring every top-level
  root to be selected. CLI restore requires exactly one of repeatable
  `--include PATH` or `--all`; both still require home/alternate-root placement
  and the same fail/skip/replace staging boundary. The snapshot browser exposes
  a short `Full snapshot` choice that clears exact selections, appears in the
  final destination/collision review, and retains the second confirmation.
- Restore progress now streams Restic 0.19.1 JSON status into the existing
  private operation record, retaining percentage plus aggregate files/bytes and
  discarding item/error paths. The restore confirmation surface itself expands
  to show the bar where the user started the action. It distinguishes
  `Downloading snapshot` into private staging from `Placing restored files`
  beneath the reviewed destination; placement copies regular files in 1 MiB
  chunks so one very large file still advances byte progress. The generic
  scheduling progress card suppresses its duplicate restore bar. After visual
  feedback, the thin restore bar was replaced by a clipped left-to-right tint
  that fills the entire destination/collision review rectangle while the phase,
  percentage, and aggregate counts remain readable inside it.
- A real incompressible-file boundary test exposed that the original private
  staging directory used `$XDG_RUNTIME_DIR`: an 815,979,831-byte full snapshot
  could not fit in the machine's 758 MiB runtime tmpfs, although a selective
  640 MiB restore succeeded and matched SHA-256. Restore staging now lives in a
  private mode-`0700` directory on the chosen destination filesystem. Before
  download, Cozy reads the selected snapshot metadata and conservatively
  requires room for both the staged and placed copies plus 16 MiB. Failed
  download progress is capped below completion, and temporary staging is
  cleaned on failure. The same real snapshot then restored all 282 items to an
  alternate root; the large-file hash and stable-source recursive comparison
  matched, the operation recorded 815,979,831 placed bytes, and both runtime
  and destination staging were clean afterward.

### Command-helper documentation

- `docs/BIN_REFERENCE.md` now explains all 39 files under `bin/`, including
  their purpose, normal caller, commands, persistent state, external services,
  and important safety boundaries.
- The reference distinguishes public commands, background/session helpers, and
  the four internal Python libraries, and documents that runtime Python uses
  only the standard library, local Cozy modules, and signed system PyGObject.
- An automated completeness check requires every future `bin/` file to be
  linked and described before the suite passes.

### Thunar image workflow and GTK audit

- Tumbler now provides real image thumbnails in Thunar, and Ristretto is the
  default viewer for PNG, JPEG, WebP, GIF, AVIF, SVG, BMP, and TIFF images.
- Both packages are part of the core manifest and fresh installs establish the
  same image associations.
- A real Still/Catppuccin Thunar pass confirmed coherent opaque surfaces,
  selection, icons, and typography. Missing GTK 3/4 typography links were fixed
  so generated CSS imports resolve beside each toolkit stylesheet.
- Dolphin is not a core Cozy application. The user chose not to add a global
  KDE color scheme solely for an optional second file manager.

### File-transfer and safe-removal feedback

- Copy progress and destination-full dialogs remain owned by Thunar/GVfs; Cozy
  does not invent a second unreliable transfer-progress model.
- If UDisks rejects removal because a filesystem is busy, Cozy uses `fuser` to
  report at most three holding application names. Paths, filenames, command
  arguments, and PIDs never reach the UI; unresolved cases retain the generic
  recovery message.

### Thunar archive workflow

- `thunar-archive-plugin` and Xarchiver are installed and included in the core
  manifest. Fresh Thunar processes gain native Create Archive, Extract Here,
  and Extract To context actions.
- Xarchiver provides the matching archive MIME handlers and uses the suite's
  existing 7-Zip backend for common formats.

### Phone and MTP browsing

- Gio's typed GVfs volume monitor discovers phones separately from block
  storage; no human-formatted command output is parsed.
- Phone activation locations become opaque IDs and are re-resolved against the
  live inventory before every mount/open action. Only validated `mtp://` URIs
  can reach Thunar.
- Quick Settings has a dedicated Phones section with Browse, backend status,
  and distinct recovery for locked/charge-only/untrusted, cancelled, timed-out,
  backend-restarting, and disconnected devices.
- The watcher offers Browse when a phone appears. `gvfs-mtp` was installed on
  the target machine and added to fresh installs.
- Fixtures cover mount/open, hostile non-MTP URIs, invalid IDs, permission
  rejection, and disappearance during mount. A Samsung Android phone physically
  verified connection notification, menu discovery, MTP mounting, and browsing
  in Thunar after selecting File transfer.

### Encrypted removable-drive unlocking

- Locked LUKS and BitLocker media now expose a masked Unlock & open flow in
  Quick Settings with cancellation, retry, rejection, disappearance, and
  post-unlock error feedback.
- Passphrases are bounded, cleared from the UI immediately, and carried only
  through stdin to UDisks' `/proc/self/fd/0` key-file path. They never enter
  command arguments, output, logs, notifications, or persistent state.
- The cleartext mapper remains one stable physical-drive row. Safe removal
  unmounts it, locks the encrypted source, and then requests device power-off.
- Automated fixtures cover locked → unlocked → mounted state, rejected-secret
  privacy, stable inventory identity, and safe-removal ordering. Physical
  LUKS/BitLocker validation remains pending.

### Wallpaper and monitor transition polish

- The wallpaper helper atomically reconciles selected files that were deleted
  outside Cozy and reports exactly which monitor assignments fell back.
- While the picker is open it refreshes the catalog and selections, removes
  stale previews, clamps keyboard selection, activates the built-in background,
  and explains the fallback.
- Picker controls track displays by stable output name. If the selected output
  disconnects, controls move to a connected display without deleting the absent
  output's assignment; reconnecting restores its saved wallpaper and produces
  concise feedback.
- Doctor now validates the current version-3 bar state instead of incorrectly
  requiring version 1.

### Bar legibility

- Still's floating bar chooses dark or warm-light text independently per monitor
  from the top strip of its selected wallpaper. Manual overrides remain under
  Cozy Settings → Appearance.
- The active Still workspace is a compact solid marker, matching the reference
  visual language without restoring a background bar.

### Removable USB and SD storage

- `cozy-storage` discovers only genuinely removable/hot-pluggable USB or MMC
  filesystems. Internal system partitions are not displayed and cannot become
  action targets.
- Quick Settings has a Storage tile/page with automatic mounting, refresh,
  device state, Open, and Eject.
- New media produces Open and Safely remove notification actions.
- Open invokes Thunar explicitly; it does not trust the machine's generic
  directory association, which currently resolves to Kitty.
- Safe removal unmounts every mounted sibling partition before requesting
  physical-device power-off.
- Hybrid boot-media whole-disk duplicates and EFI helper partitions are hidden.
- The attached CachyOS USB verified detection, mounting, Thunar opening, and
  safe power-off. It was no longer present at final handoff.
- Encrypted volumes and MTP phones now use the dedicated flows described above.

### Live disappearance handling

- Audio cancels pending route switches immediately when a PipeWire node
  disappears and distinguishes fallback, total device loss, service loss, and
  reconnection.
- Bluetooth operations use stable addresses. Adapter loss, radio-off, and
  disappearing pair/connect/disconnect targets clear stale prompts/timers;
  disappearance during explicit forget is treated as success.
- Storage reconciles inventories, clears vanished busy rows immediately, and
  distinguishes expected safe removal, interrupted actions, and idle unplugging.

### Media lifecycle polish

- A removed preferred MPRIS player no longer remains preferred; Cozy chooses a
  valid playing/track-bearing fallback.
- If the controlled player closes while the popover is open, Cozy shows a brief
  handoff message and switches to the next player. If none remains, it shows an
  intentional empty state for 2.8 seconds before closing.
- Player/track identity changes clear artwork, position, and duration before new
  metadata is displayed, preventing stale browser artwork or progress when an
  implementation drops metadata without a clean track event.
- Normal Firefox seeking safeguards remain intact.

## Important behavior to preserve

- Firefox/YouTube MPRIS duration may briefly disappear during seeks. Cache the
  last valid duration only while the player and metadata identity are unchanged.
  Convert `mpris:length` microseconds to seconds when needed, preview slider
  movement locally, and send one absolute seek only on release.
- Blink completion in LazyVim is intentionally passive: suggestions do not
  preselect or preview-insert text; arrows select, `Ctrl+Y` accepts, and an
  unselected Enter remains a newline.
- Still reserves zero bar space at the layer-shell level. A style-controlled
  tiled-window top gap prevents overlap; do not reintroduce a painted panel.
- Brightness/audio/storage device helpers validate stable hardware identifiers
  again at action time. Never loosen them into arbitrary command execution.
- Notification, clipboard, inbox, calendar, and diagnostics stores have privacy
  rules. Do not include their content in support bundles or logs.
- Settings blocks the approval interface while open. For automated screenshots,
  bundle open → short wait → capture → close into one already-approved command.
- Opening an anchored popup by IPC can emit a Wayland popup-grab warning; normal
  pointer opening is the authoritative interaction path.
- Personal backup sources must remain opt-in. Never create missing source
  directories, never treat an all-missing set as a successful empty backup, and
  preserve exact subfolder selection plus home-relative restore mapping.
- Protect credentials belong in Secret Service. New repository setup must
  retain the explicit recovery-record step; do not move either secret into
  QML, ordinary JSON state, command arguments, logs, or support bundles.

## Pick up here tomorrow

The core desktop is implemented. Choose one bounded direction with the user;
do not automatically start the architecture backlog.

### Recommended user-facing options

1. **Run the disposable Protect trust test**
   - Follow `docs/BACKUP_TRUST_TEST.md` against a test-only B2 bucket and path.
     Retention is implemented and automatically tested, but its real B2/GUI
     acceptance pass intentionally awaits the user's disposable credentials and
     review before any real personal data is selected.

2. **Broader application defaults**
   - Audit PDF, text, audio, and video MIME handlers only where the current
     machine demonstrates a poor or missing default. Keep the suite opinionated
     only where there is a clear daily-driver benefit.

3. **Owned hardware validation**
   - Select one available device path from the list below and validate its real
     success, failure, disconnect, and recovery behavior.

### Hardware validation options

These features exist but need owned/authorized physical testing:

- Bluetooth PIN/passkey pairing, removal, and disappearing devices.
- USB/Bluetooth audio routing and unplug during route changes.
- LUKS/BitLocker unlock, rejection, disconnect, and safe removal.
- Android/MTP reconnect and unplug during active browsing.
- DDC/CI external-monitor brightness (`ddcutil`).
- Enterprise Wi-Fi authentication and certificate failures.
- Battery warning thresholds during real discharge.
- Secondary-monitor hot-plug and mixed scaling.
- Real Hyprlock authentication/resume and SDDM activation.
- Game fullscreen, VRR, tearing, direct scanout, focus loss, resolution changes,
  and XWayland behavior.
- OCR against real English, horizontal/mixed Japanese, and vertical Japanese.
- Large wallpaper libraries and physical monitor disconnect/reconnect behavior.

### Explicitly deferred feature ideas

- Clock format/locale preferences: user skipped these for now.
- CalDAV: add only when a concrete account/synchronization workflow is chosen.
- HTB/VPN and reverse-shell tools: remain candidates, not commitments; define
  the actual workflow before building UI.
- GameMode/game-performance integration: only after measuring a benefit on the
  target machine.

### Paused architecture and release work

Return here only when the user wants infrastructure/release work:

- Remaining shared configuration library.
- Stable optional-tool and bar-module extension interface.
- Versioned release packaging and rollback guidance.
- Selectable core/workstation/gaming/security install profiles.
- Contributor documentation and architectural decision records.
- Decide between Arch package, package repository, or bootstrap-only delivery.
- Full clean-VM installation and release validation.

## Useful commands

```sh
cd /home/zua/Documents/cachyos-suite
python3 -m unittest discover -s tests -v
git diff --check

cozy status
cozy shell status
cozy shell restart
cozy shell logs
cozy doctor
cozy repair --dry-run

cozy storage status
cozy storage automount on
cozy storage automount off
```

Qt's linter is `/usr/lib/qt6/bin/qmllint` when a focused QML lint is useful.
The live shell remains the decisive QML integration check because standalone
linting lacks some Quickshell popup type information.

## Documentation map

- `ROADMAP.md` — milestone scope and intentionally deferred items.
- `docs/FEATURE_STATUS.md` — feature-by-feature completion and exact validation
  gaps.
- `docs/THEMING.md` — style/color/typography token system and customization.
- `docs/INSTALLATION.md` — setup, usage, storage, connectivity, and recovery.
- `docs/BIN_REFERENCE.md` — purpose, callers, commands, state, and safety
  boundaries for every file under `bin/`.
- `KEYBINDS.md` — current shortcuts.
- `README.md` — project vision and high-level status.

## Suggested next-session opening

> Read `docs/SESSION_HANDOFF.md`, then summarize the current Cozy desktop and
> the three recommended user-facing options under “Pick up here tomorrow.” Ask
> me which one I want, and continue from the dirty working tree without
> resetting or recreating anything.
