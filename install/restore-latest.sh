#!/usr/bin/env bash

set -Eeuo pipefail

readonly BACKUP_ROOT="${XDG_STATE_HOME:-${HOME}/.local/state}/cozy-desktop/backups"
DRY_RUN=false

usage() {
  printf '%s\n' \
    'Usage: ./install/restore-latest.sh [--dry-run]' \
    '' \
    'Restore paths replaced by the latest non-restored Cozy installation.' \
    'Packages installed by pacman are intentionally left installed.'
}

log() {
  printf '[cozy-restore] %s\n' "$*"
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

while (($#)); do
  case "$1" in
    --dry-run) DRY_RUN=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

shopt -s nullglob
sessions=("${BACKUP_ROOT}"/*)
shopt -u nullglob

record=""
for ((index=${#sessions[@]} - 1; index >= 0; index--)); do
  candidate="${sessions[index]}/install.paths"
  if [[ -f "${candidate}" && ! -e "${sessions[index]}/.restored" ]]; then
    record="${candidate}"
    break
  fi
done

if [[ -z "${record}" ]]; then
  log 'No restorable installation record was found.'
  exit 1
fi

session_dir="$(dirname -- "${record}")"
log "Restoring installation recorded in ${session_dir}"

mapfile -t entries < "${record}"
for ((index=${#entries[@]} - 1; index >= 0; index--)); do
  IFS='|' read -r target backup <<< "${entries[index]}"

  if [[ -L "${target}" ]]; then
    log "Removing installed link ${target}"
    run unlink -- "${target}"
  elif [[ -e "${target}" ]]; then
    printf '[cozy-restore] Refusing to replace modified path: %s\n' "${target}" >&2
    printf '[cozy-restore] Move it aside manually, then re-run this command.\n' >&2
    exit 1
  fi

  if [[ -n "${backup}" ]]; then
    if [[ ! -e "${backup}" && ! -L "${backup}" ]]; then
      printf '[cozy-restore] Recorded backup is missing: %s\n' "${backup}" >&2
      exit 1
    fi
    log "Restoring ${target}"
    run mkdir -p -- "$(dirname -- "${target}")"
    run mv -- "${backup}" "${target}"
  fi
done

run touch -- "${session_dir}/.restored"
log 'Restore complete. Installed packages were not removed.'
