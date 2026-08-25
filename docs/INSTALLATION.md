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
