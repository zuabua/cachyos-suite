#!/usr/bin/env bash

set -Eeuo pipefail
readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_PACKAGES=false
SYNC_EDITOR=false
DRY_RUN=false

usage() {
  printf '%s\n' 'Usage: install/dev-setup.sh [--install-packages] [--sync-editor] [--dry-run]'
}

while (($#)); do
  case "$1" in
    --install-packages) INSTALL_PACKAGES=true ;;
    --sync-editor) SYNC_EDITOR=true ;;
    --dry-run) DRY_RUN=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

mapfile -t packages < <(sed -e '/^[[:space:]]*#/d' -e '/^[[:space:]]*$/d' "${PROJECT_ROOT}/packages/dev.txt")
missing=()
for package in "${packages[@]}"; do pacman -Q -- "${package}" >/dev/null 2>&1 || missing+=("${package}"); done

if ((${#missing[@]})); then
  printf '[cozy-dev] Missing packages: %s\n' "${missing[*]}"
  if [[ "${INSTALL_PACKAGES}" == true ]]; then
    if [[ "${DRY_RUN}" == true ]]; then printf '[dry-run] sudo pacman -S --needed -- %s\n' "${missing[*]}"
    else sudo pacman -S --needed -- "${missing[@]}"; fi
  fi
else
  printf '[cozy-dev] System developer packages are ready.\n'
fi

if [[ "${SYNC_EDITOR}" == true ]]; then
  if [[ "${DRY_RUN}" == true ]]; then printf '[dry-run] cozy-dev sync (LazyVim, Mason tools, and Treesitter parsers)\n'
  else "${PROJECT_ROOT}/bin/cozy-dev" sync; fi
else
  printf '[cozy-dev] Run with --sync-editor to install LazyVim plugins and managed developer tools.\n'
fi
