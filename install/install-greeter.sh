#!/usr/bin/env bash

set -Eeuo pipefail

readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly THEME_SOURCE="${PROJECT_ROOT}/config/sddm/cozy"
readonly GENERATED_THEME_CONF="${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/sddm-theme.conf"
readonly THEME_TARGET="/usr/share/sddm/themes/cozy"
readonly CONFIG_TARGET="/etc/sddm.conf.d/10-cozy.conf"
readonly BACKUP_ROOT="/var/lib/cozy-desktop/greeter-backups"
readonly INSTALL_ID="$(date +%Y%m%d-%H%M%S)-$$"
readonly UWSM_SESSION="/usr/share/wayland-sessions/hyprland-uwsm.desktop"
DRY_RUN=false

usage() {
  printf '%s\n' \
    'Usage: ./install/install-greeter.sh [--dry-run]' \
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
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

command -v sddm-greeter-qt6 >/dev/null || {
  printf 'SDDM with Qt 6 support is required. Install the sddm package first.\n' >&2
  exit 1
}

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
