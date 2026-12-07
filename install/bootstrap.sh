#!/usr/bin/env bash

set -Eeuo pipefail

readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly CONFIG_ROOT="${XDG_CONFIG_HOME:-${HOME}/.config}"
readonly LOCAL_BIN="${HOME}/.local/bin"
readonly LOCAL_APPLICATIONS="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
readonly LOCAL_ICONS="${XDG_DATA_HOME:-${HOME}/.local/share}/icons"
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
    '  --install-packages  Install missing core packages with pacman.' \
    '' \
    'Optional extras have their own installers and are never set up from here:' \
    '  install/install-greeter.sh  the login screen'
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

configure_graphics() {
  if ! command -v lspci >/dev/null 2>&1 \
      || ! lspci -Dn 2>/dev/null | grep -Eq ' (0300|0302): 10de:'; then
    log 'No NVIDIA display controller detected; skipping NVIDIA setup.'
    return
  fi

  log 'NVIDIA display controller detected.'
  if [[ -d /sys/module/nvidia_drm ]]; then
    log 'The NVIDIA DRM driver is already loaded; no driver installation is needed.'
    return
  fi
  if [[ "${INSTALL_PACKAGES}" == true ]]; then
    if command -v chwd >/dev/null 2>&1; then
      log 'Letting CachyOS select the matching NVIDIA driver profile.'
      run sudo chwd --autoconfigure
    else
      log 'chwd is unavailable; install the chwd package, then run `cozy gpu setup`.'
    fi
  else
    log 'Re-run with --install-packages to configure the NVIDIA driver through chwd.'
  fi
}

configure_default_apps() {
  local desktop='org.xfce.ristretto.desktop'
  local mime

  if ! command -v xdg-mime >/dev/null 2>&1; then
    log 'xdg-mime is unavailable; skipping default application setup.'
    return
  fi
  for mime in image/png image/jpeg image/webp image/gif image/avif image/svg+xml image/bmp image/tiff; do
    run xdg-mime default "${desktop}" "${mime}"
  done
  log 'Ristretto is the default image viewer.'
}

prepare_nvm_install_location() {
  if [[ -d "${HOME}/.nvm" ]]; then
    log 'Preserving the standard NVM directory at ~/.nvm.'
  elif [[ -d "${HOME}/.config/nvm" ]]; then
    log 'Preserving the existing XDG NVM installation at ~/.config/nvm.'
  else
    # NVM rejects an explicitly selected non-default directory when it does
    # not exist. Preparing its conventional location also keeps the official
    # Node installation site's follow-up `~/.nvm/nvm.sh` command valid.
    run mkdir -p -- "${HOME}/.nvm"
    log 'Prepared ~/.nvm for the official Node installer.'
  fi
}

set_default_shell() {
  local user_name current_shell zsh_path

  user_name="$(id -un)"
  zsh_path="$(command -v zsh || true)"
  if [[ -z "${zsh_path}" ]]; then
    if [[ "${DRY_RUN}" == true ]]; then
      zsh_path="/usr/bin/zsh"
    else
      log 'Zsh is not installed; skipping the default shell change.'
      return
    fi
  fi

  current_shell="$(getent passwd "${user_name}" | cut -d: -f7)"
  if [[ "${current_shell}" == "${zsh_path}" ]]; then
    log 'Zsh is already the default shell.'
    return
  fi

  log "Setting the default shell for ${user_name} to ${zsh_path}."
  run chsh -s "${zsh_path}" "${user_name}"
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
configure_graphics
set_default_shell
configure_default_apps

run mkdir -p -- "${CONFIG_ROOT}" "${LOCAL_BIN}" "${LOCAL_APPLICATIONS}" "${LOCAL_ICONS}"
prepare_nvm_install_location
link_path "${PROJECT_ROOT}/config/hypr" "${CONFIG_ROOT}/hypr"
link_path "${PROJECT_ROOT}/config/quickshell" "${CONFIG_ROOT}/quickshell"
link_path "${PROJECT_ROOT}/config/cliphist" "${CONFIG_ROOT}/cliphist"
link_path "${PROJECT_ROOT}/config/swappy" "${CONFIG_ROOT}/swappy"
run mkdir -p -- "${CONFIG_ROOT}/gtk-3.0" "${CONFIG_ROOT}/gtk-4.0" "${CONFIG_ROOT}/fuzzel" "${CONFIG_ROOT}/environment.d"
link_path "${PROJECT_ROOT}/config/gtk-3.0/settings.ini" "${CONFIG_ROOT}/gtk-3.0/settings.ini"
link_path "${CONFIG_ROOT}/cozy/generated/gtk3-colors.css" "${CONFIG_ROOT}/gtk-3.0/gtk.css"
link_path "${CONFIG_ROOT}/cozy/generated/gtk-typography.css" "${CONFIG_ROOT}/gtk-3.0/gtk-typography.css"
link_path "${PROJECT_ROOT}/config/gtk-4.0/settings.ini" "${CONFIG_ROOT}/gtk-4.0/settings.ini"
link_path "${CONFIG_ROOT}/cozy/generated/gtk4-colors.css" "${CONFIG_ROOT}/gtk-4.0/gtk.css"
link_path "${CONFIG_ROOT}/cozy/generated/gtk-typography.css" "${CONFIG_ROOT}/gtk-4.0/gtk-typography.css"
link_path "${CONFIG_ROOT}/cozy/generated/fuzzel.ini" "${CONFIG_ROOT}/fuzzel/fuzzel.ini"
link_path "${PROJECT_ROOT}/config/environment.d/90-cozy.conf" "${CONFIG_ROOT}/environment.d/90-cozy.conf"
link_path "${CONFIG_ROOT}/cozy/generated/icons/Cozy" "${LOCAL_ICONS}/Cozy"
link_path "${PROJECT_ROOT}/config/kitty" "${CONFIG_ROOT}/kitty"
link_path "${PROJECT_ROOT}/config/tmux" "${CONFIG_ROOT}/tmux"
link_path "${PROJECT_ROOT}/config/zsh" "${CONFIG_ROOT}/zsh"
link_path "${PROJECT_ROOT}/config/atuin" "${CONFIG_ROOT}/atuin"
link_path "${PROJECT_ROOT}/config/yazi" "${CONFIG_ROOT}/yazi"
link_path "${PROJECT_ROOT}/config/nvim" "${CONFIG_ROOT}/nvim"
link_path "${PROJECT_ROOT}/config/applications/cozy-settings.desktop" "${LOCAL_APPLICATIONS}/cozy-settings.desktop"
link_path "${PROJECT_ROOT}/config/zsh/zshenv" "${HOME}/.zshenv"
link_path "${PROJECT_ROOT}/config/zsh/p10k.zsh" "${HOME}/.p10k.zsh"
link_path "${PROJECT_ROOT}/bin/cozy-shell" "${LOCAL_BIN}/cozy-shell"
link_path "${PROJECT_ROOT}/bin/cozy-nested" "${LOCAL_BIN}/cozy-nested"
link_path "${PROJECT_ROOT}/bin/cozy-clipboard" "${LOCAL_BIN}/cozy-clipboard"
link_path "${PROJECT_ROOT}/bin/cozy-wallpaper" "${LOCAL_BIN}/cozy-wallpaper"
link_path "${PROJECT_ROOT}/bin/cozy-terminal" "${LOCAL_BIN}/cozy-terminal"
link_path "${PROJECT_ROOT}/bin/cozy-capture" "${LOCAL_BIN}/cozy-capture"
link_path "${PROJECT_ROOT}/bin/cozy-hardware" "${LOCAL_BIN}/cozy-hardware"
link_path "${PROJECT_ROOT}/bin/cozy-notifications" "${LOCAL_BIN}/cozy-notifications"
link_path "${PROJECT_ROOT}/bin/cozy-notify" "${LOCAL_BIN}/cozy-notify"
link_path "${PROJECT_ROOT}/bin/cozy_notify.py" "${LOCAL_BIN}/cozy_notify.py"
link_path "${PROJECT_ROOT}/bin/cozy-ipc" "${LOCAL_BIN}/cozy-ipc"
link_path "${PROJECT_ROOT}/bin/cozy_ipc.py" "${LOCAL_BIN}/cozy_ipc.py"
link_path "${PROJECT_ROOT}/bin/cozy-pomodoro" "${LOCAL_BIN}/cozy-pomodoro"
link_path "${PROJECT_ROOT}/bin/cozy-calendar" "${LOCAL_BIN}/cozy-calendar"
link_path "${PROJECT_ROOT}/bin/cozy-lock-status" "${LOCAL_BIN}/cozy-lock-status"
link_path "${PROJECT_ROOT}/bin/cozy-mode" "${LOCAL_BIN}/cozy-mode"
link_path "${PROJECT_ROOT}/bin/cozy" "${LOCAL_BIN}/cozy"
link_path "${PROJECT_ROOT}/bin/cozy-theme" "${LOCAL_BIN}/cozy-theme"
link_path "${PROJECT_ROOT}/bin/cozy-idle" "${LOCAL_BIN}/cozy-idle"
link_path "${PROJECT_ROOT}/bin/cozy-window-rules" "${LOCAL_BIN}/cozy-window-rules"
link_path "${PROJECT_ROOT}/bin/cozy-scene" "${LOCAL_BIN}/cozy-scene"
link_path "${PROJECT_ROOT}/bin/cozy-gpu" "${LOCAL_BIN}/cozy-gpu"
link_path "${PROJECT_ROOT}/bin/cozy-game-check" "${LOCAL_BIN}/cozy-game-check"
link_path "${PROJECT_ROOT}/bin/cozy-game-auto" "${LOCAL_BIN}/cozy-game-auto"
link_path "${PROJECT_ROOT}/bin/cozy-input" "${LOCAL_BIN}/cozy-input"
link_path "${PROJECT_ROOT}/bin/cozy-dev" "${LOCAL_BIN}/cozy-dev"
link_path "${PROJECT_ROOT}/bin/cozy-launcher" "${LOCAL_BIN}/cozy-launcher"
link_path "${PROJECT_ROOT}/bin/cozy-network" "${LOCAL_BIN}/cozy-network"
link_path "${PROJECT_ROOT}/bin/cozy-battery" "${LOCAL_BIN}/cozy-battery"
link_path "${PROJECT_ROOT}/bin/cozy-storage" "${LOCAL_BIN}/cozy-storage"
link_path "${PROJECT_ROOT}/bin/cozy-protect" "${LOCAL_BIN}/cozy-protect"
link_path "${PROJECT_ROOT}/bin/cozy-bar" "${LOCAL_BIN}/cozy-bar"
link_path "${PROJECT_ROOT}/bin/cozy_state.py" "${LOCAL_BIN}/cozy_state.py"
link_path "${PROJECT_ROOT}/bin/cozy_log.py" "${LOCAL_BIN}/cozy_log.py"
link_path "${PROJECT_ROOT}/bin/cozy-log" "${LOCAL_BIN}/cozy-log"
link_path "${PROJECT_ROOT}/bin/cozy-display" "${LOCAL_BIN}/cozy-display"
link_path "${PROJECT_ROOT}/bin/cozy-lifecycle" "${LOCAL_BIN}/cozy-lifecycle"
link_path "${PROJECT_ROOT}/bin/cozy-setup" "${LOCAL_BIN}/cozy-setup"
run mkdir -p -- "${CONFIG_ROOT}/cozy"

if [[ "${DRY_RUN}" == true ]]; then
  log 'Would initialize the Cozy Evening theme palette.'
else
  "${LOCAL_BIN}/cozy-lifecycle" migrate >/dev/null
  "${LOCAL_BIN}/cozy-theme" apply >/dev/null
  "${LOCAL_BIN}/cozy-window-rules" apply >/dev/null
fi

PICTURES_ROOT="$(xdg-user-dir PICTURES 2>/dev/null || true)"
if [[ -z "${PICTURES_ROOT}" || "${PICTURES_ROOT}" == "${HOME}" ]]; then
  PICTURES_ROOT="${HOME}/Pictures"
fi
run mkdir -p -- "${PICTURES_ROOT}/Wallpapers"
run mkdir -p -- "${PICTURES_ROOT}/Screenshots"

if [[ ! -e "${PROJECT_ROOT}/hosts/local.env" ]]; then
  log 'Creating hosts/local.env from the example.'
  run cp -- "${PROJECT_ROOT}/hosts/example.env" "${PROJECT_ROOT}/hosts/local.env"
else
  log 'Preserving existing hosts/local.env.'
fi

link_path "${PROJECT_ROOT}/hosts/local.env" "${CONFIG_ROOT}/cozy/host.env"

if [[ "${DRY_RUN}" == false ]] \
    && command -v hypridle >/dev/null \
    && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  log 'Requesting Hypridle startup for the current session.'
  if timeout --signal=TERM --kill-after=2s 8s \
      "${LOCAL_BIN}/cozy-idle" start >/dev/null 2>&1; then
    log 'Hypridle startup requested.'
  else
    log 'Hypridle startup did not finish promptly; it will retry next login.'
  fi
fi

log 'Bootstrap complete.'
log 'Next: edit hosts/local.env, then run install/doctor.sh inside Hyprland.'
