#!/usr/bin/env bash

set -Eeuo pipefail

readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly CONFIG_ROOT="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly LOCAL_BIN="${HOME}/.local/bin"
readonly BACKUP_ROOT="${XDG_STATE_HOME:-${HOME}/.local/state}/cozy-desktop/backups"
readonly INSTALL_ID="$(date +%Y%m%d-%H%M%S)-$$"
readonly INSTALL_RECORD="${BACKUP_ROOT}/${INSTALL_ID}/install.paths"

DRY_RUN=false
INSTALL_PACKAGES=false
LAST_BACKUP=""

usage() {
  printf '%s\n' \
    'Usage: ./install.sh [--dry-run] [--install-packages]' \
    '' \
    '  --dry-run           Print changes without modifying files.' \
    '  --install-packages  Install missing core packages with pacman.'
}

log() {
  printf '[cozy] %s\n' "$*"
}

run() {
  if [[ "${DRY_RUN}" == true ]]; then
    printf '[dry-run]'
    printf ' %q' "$@"
    printf '\n'
    return
  fi

  "$@"
}

backup_path() {
  local target="$1"
  local backup

  LAST_BACKUP=""
  [[ -e "${target}" || -L "${target}" ]] || return 0
  backup="${BACKUP_ROOT}/${INSTALL_ID}/original${target}"
  log "Backing up ${target} to ${backup}"
  run mkdir -p -- "$(dirname -- "${backup}")"
  run mv -- "${target}" "${backup}"
  LAST_BACKUP="${backup}"
}

record_path() {
  local target="$1"
  local backup="$2"

  if [[ "${DRY_RUN}" == true ]]; then
    printf '[dry-run] record %q -> %q\n' "${target}" "${backup:-no previous path}"
    return
  fi

  mkdir -p -- "$(dirname -- "${INSTALL_RECORD}")"
  printf '%s|%s\n' "${target}" "${backup}" >> "${INSTALL_RECORD}"
}

link_path() {
  local source="$1"
  local target="$2"

  if [[ -L "${target}" ]] && [[ "$(readlink -f -- "${target}")" == "$(readlink -f -- "${source}")" ]]; then
    log "Already linked: ${target}"
    return
  fi

  backup_path "${target}"
  record_path "${target}" "${LAST_BACKUP}"
  run mkdir -p -- "$(dirname -- "${target}")"
  run ln -s -- "${source}" "${target}"
  log "Linked ${target}"
}

install_missing_packages() {
  local -a packages missing
  mapfile -t packages < <(sed -e '/^[[:space:]]*#/d' -e '/^[[:space:]]*$/d' "${PROJECT_ROOT}/packages/core.txt")
  missing=()

  local package
  for package in "${packages[@]}"; do
    pacman -Q -- "${package}" &>/dev/null || missing+=("${package}")
  done

  if ((${#missing[@]} == 0)); then
    log 'All core packages are installed.'
    return
  fi

  log "Missing packages: ${missing[*]}"
  if [[ "${INSTALL_PACKAGES}" == true ]]; then
    run sudo pacman -S --needed -- "${missing[@]}"
  else
    log 'Re-run with --install-packages to install them.'
  fi
}

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=true ;;
    --install-packages) INSTALL_PACKAGES=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

command -v pacman >/dev/null || {
  printf 'This installer currently supports Arch-based systems only.\n' >&2
  exit 1
}

install_missing_packages

run mkdir -p -- "${CONFIG_ROOT}" "${LOCAL_BIN}"
link_path "${PROJECT_ROOT}/config/hypr" "${CONFIG_ROOT}/hypr"
link_path "${PROJECT_ROOT}/config/quickshell" "${CONFIG_ROOT}/quickshell"
link_path "${PROJECT_ROOT}/config/hyprlock" "${CONFIG_ROOT}/hyprlock"
link_path "${PROJECT_ROOT}/bin/cozy-shell" "${LOCAL_BIN}/cozy-shell"
link_path "${PROJECT_ROOT}/bin/cozy-nested" "${LOCAL_BIN}/cozy-nested"
run mkdir -p -- "${CONFIG_ROOT}/cozy"

if [[ ! -e "${PROJECT_ROOT}/hosts/local.env" ]]; then
  log 'Creating hosts/local.env from the example.'
  run cp -- "${PROJECT_ROOT}/hosts/example.env" "${PROJECT_ROOT}/hosts/local.env"
else
  log 'Preserving existing hosts/local.env.'
fi

link_path "${PROJECT_ROOT}/hosts/local.env" "${CONFIG_ROOT}/cozy/host.env"

log 'Bootstrap complete.'
log 'Next: edit hosts/local.env, then run install/doctor.sh inside Hyprland.'
