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
does not overwrite `hosts/local.env` after its first creation.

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

