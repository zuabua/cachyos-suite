#!/usr/bin/env bash

set -Eeuo pipefail

readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly THEME_SOURCE="${PROJECT_ROOT}/config/sddm/cozy"
readonly COZY_CONFIG="${XDG_CONFIG_HOME:-${HOME}/.config}/cozy"
readonly GENERATED_THEME_CONF="${COZY_CONFIG}/generated/sddm-theme.conf"
readonly THEME_TARGET="/usr/share/sddm/themes/cozy"
readonly CONFIG_TARGET="/etc/sddm.conf.d/10-cozy.conf"
readonly BACKUP_ROOT="/var/lib/cozy-desktop/greeter-backups"
readonly INSTALL_ID="$(date +%Y%m%d-%H%M%S)-$$"
readonly UWSM_SESSION="/usr/share/wayland-sessions/hyprland-uwsm.desktop"
DRY_RUN=false
PREVIEW=false

usage() {
  printf '%s\n' \
    'Usage: ./install/install-greeter.sh [--dry-run | --preview]' \
    '' \
    '--preview shows the greeter in a window, with your colors and wallpaper,' \
    'without changing any system file.' \
    '' \
    'Install and activate the Cozy SDDM theme. Existing Cozy theme files and' \
    'the Cozy SDDM configuration are backed up under /var/lib/cozy-desktop.'
}

run_root() {
  if [[ "${DRY_RUN}" == true ]]; then
    printf '[dry-run] sudo'
    printf ' %q' "$@"
    printf '\n'
    return
  fi

  sudo "$@"
}

backup_system_path() {
  local target="$1"
  local backup="${BACKUP_ROOT}/${INSTALL_ID}${target}"

  [[ -e "${target}" || -L "${target}" ]] || return 0

  printf '[cozy-greeter] Backing up %s to %s\n' "${target}" "${backup}"
  run_root mkdir -p -- "$(dirname -- "${backup}")"
  run_root mv -- "${target}" "${backup}"
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=true ;;
    --preview) PREVIEW=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

command -v sddm-greeter-qt6 >/dev/null || {
  printf 'SDDM with Qt 6 support is required. Install the sddm package first.\n' >&2
  exit 1
}

# The greeter runs before login and cannot read the home directory, so give it
# its own softened copy of the desktop wallpaper. Without one it uses a gradient.
STAGED="$(mktemp -d)"
trap 'rm -rf -- "${STAGED}"' EXIT
WALLPAPER=""
if command -v jq >/dev/null && command -v magick >/dev/null; then
  primary="$(sed -n 's/^COZY_PRIMARY_MONITOR=//p' "${COZY_CONFIG}/host.env" 2>/dev/null | tail -n 1 | tr -d "\"'" || true)"
  WALLPAPER="$(jq -r --arg primary "${primary}" '.[$primary] // ([.[]] | first) // ""' \
    "${COZY_CONFIG}/wallpapers.json" 2>/dev/null || true)"
fi
if [[ -f "${WALLPAPER}" ]] && ! magick "${WALLPAPER}[0]" -auto-orient -resize '1280x1280^' \
    -blur 0x14 -modulate 52,115 -quality 90 "${STAGED}/background.jpg"; then
  rm -f -- "${STAGED}/background.jpg"
  printf '[cozy-greeter] The wallpaper could not be prepared; using a plain background.\n' >&2
fi

if [[ "${PREVIEW}" == true ]]; then
  cp -- "${THEME_SOURCE}"/* "${STAGED}/"
  [[ ! -f "${GENERATED_THEME_CONF}" ]] || cp -- "${GENERATED_THEME_CONF}" "${STAGED}/theme.conf"
  sddm-greeter-qt6 --test-mode --theme "${STAGED}"
  exit
fi

[[ -f "${UWSM_SESSION}" ]] || {
  printf 'The Hyprland UWSM session is missing at %s. Install the uwsm package first.\n' \
    "${UWSM_SESSION}" >&2
  exit 1
}

backup_system_path "${THEME_TARGET}"
backup_system_path "${CONFIG_TARGET}"

run_root install -d -m 0755 -- "${THEME_TARGET}" "$(dirname -- "${CONFIG_TARGET}")"
run_root install -m 0644 -- \
  "${THEME_SOURCE}/Main.qml" \
  "${THEME_SOURCE}/metadata.desktop" \
  "${THEME_TARGET}/"

if [[ -f "${GENERATED_THEME_CONF}" ]]; then
  run_root install -m 0644 -- "${GENERATED_THEME_CONF}" "${THEME_TARGET}/theme.conf"
else
  run_root install -m 0644 -- "${THEME_SOURCE}/theme.conf" "${THEME_TARGET}/theme.conf"
fi

if [[ -f "${STAGED}/background.jpg" ]]; then
  run_root install -m 0644 -- "${STAGED}/background.jpg" "${THEME_TARGET}/background.jpg"
fi

if [[ "${DRY_RUN}" == true ]]; then
  printf '[dry-run] write %q with Current=cozy\n' "${CONFIG_TARGET}"
else
  printf '[Theme]\nCurrent=cozy\n' | sudo tee "${CONFIG_TARGET}" >/dev/null
  sudo chmod 0644 "${CONFIG_TARGET}"
fi

# Installing a greeter is expected to make it the boot login path. Enabling the
# unit is safe for the active session: systemd applies it on the next graphical
# boot, while deliberately not starting or restarting SDDM here.
run_root systemctl enable sddm.service
run_root systemctl set-default graphical.target

if [[ "${DRY_RUN}" == true ]]; then
  printf '%s\n' '[cozy-greeter] Preview complete; no system files were changed.'
else
  printf '%s\n' \
    '[cozy-greeter] Theme installed, selected, and SDDM enabled for graphical boot.' \
    '[cozy-greeter] It will appear after the next reboot; this script did not interrupt your current session.' \
    '[cozy-greeter] Use the Hyprland (uwsm-managed) session.'
fi
