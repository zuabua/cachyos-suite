#!/usr/bin/env bash
set -Eeuo pipefail
readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly BACKUP_ROOT="${XDG_STATE_HOME:-${HOME}/.local/state}/cozy-desktop/backups"
APPLY=false
if [[ "${1:-}" == --apply ]]; then APPLY=true
elif [[ -n "${1:-}" && "${1:-}" != --dry-run ]]; then printf 'Usage: install/uninstall.sh [--dry-run|--apply]\n' >&2; exit 2; fi
declare -A seen
mapfile -t records < <(find "${BACKUP_ROOT}" -name install.paths -type f 2>/dev/null | sort -r)
for record in "${records[@]}"; do
  while IFS='|' read -r target backup; do
    [[ -n "${target}" && -z "${seen[${target}]:-}" ]] || continue; seen["${target}"]=1
    if [[ -L "${target}" ]] && [[ "$(readlink -f -- "${target}")" == "${PROJECT_ROOT}"/* ]]; then
      if [[ "${APPLY}" == true ]]; then unlink -- "${target}"; printf '[removed] %s\n' "${target}"
      else printf '[dry-run] remove %s\n' "${target}"; fi
    fi
    if [[ -n "${backup}" && ( -e "${backup}" || -L "${backup}" ) && ! -e "${target}" && ! -L "${target}" ]]; then
      if [[ "${APPLY}" == true ]]; then mkdir -p -- "$(dirname -- "${target}")"; mv -- "${backup}" "${target}"; printf '[restored] %s\n' "${target}"
      else printf '[dry-run] restore %s from %s\n' "${target}" "${backup}"; fi
    fi
  done < "${record}"
done
[[ "${APPLY}" == true ]] || printf 'Dry run only. Re-run with --apply to remove Cozy-managed links and restore recorded originals.\n'
