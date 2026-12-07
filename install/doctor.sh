#!/usr/bin/env bash

set -u

PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
readonly PROJECT_ROOT
failures=0

check_command() {
  local command_name="$1"
  if command -v "${command_name}" >/dev/null; then
    printf '[ok]      %s\n' "${command_name}"
  else
    printf '[missing] %s\n' "${command_name}"
    failures=$((failures + 1))
  fi
}

check_path() {
  local path="$1"
  if [[ -e "${path}" || -L "${path}" ]]; then
    printf '[ok]      %s\n' "${path}"
  else
    printf '[missing] %s\n' "${path}"
    failures=$((failures + 1))
  fi
}

check_link() {
  local target="$1" source="$2"
  if [[ -L "${target}" ]] \
      && [[ "$(readlink -f -- "${target}")" == "$(readlink -f -- "${source}")" ]]; then
    printf '[ok]      %s -> %s\n' "${target}" "${source}"
  else
    printf '[broken]  %s (expected %s)\n' "${target}" "${source}"
    failures=$((failures + 1))
  fi
}

printf '%s\n' 'Commands'
for command_name in Hyprland hyprctl qs hyprlock hypridle wpctl brightnessctl ddcutil jq zsh tesseract gtk-launch xdg-open nmcli bluetoothctl restic secret-tool gnome-keyring-daemon; do
  check_command "${command_name}"
done

printf '\n%s\n' 'Configuration'
for path in \
  "${PROJECT_ROOT}/hosts/local.env" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/hypr/hyprland.lua" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/quickshell/shell.qml" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/host.env" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/mode.json" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/theme.json" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/window-rules.json" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/window-rules.lua" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk3-colors.css" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk4-colors.css"; do
  check_path "${path}"
done

check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-3.0/settings.ini" \
  "${PROJECT_ROOT}/config/gtk-3.0/settings.ini"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-3.0/gtk.css" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk3-colors.css"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-3.0/gtk-typography.css" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk-typography.css"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-4.0/settings.ini" \
  "${PROJECT_ROOT}/config/gtk-4.0/settings.ini"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-4.0/gtk.css" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk4-colors.css"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/gtk-4.0/gtk-typography.css" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/gtk-typography.css"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/fuzzel/fuzzel.ini" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/fuzzel.ini"
check_link "${XDG_CONFIG_HOME:-${HOME}/.config}/environment.d/90-cozy.conf" \
  "${PROJECT_ROOT}/config/environment.d/90-cozy.conf"
check_link "${XDG_DATA_HOME:-${HOME}/.local/share}/icons/Cozy" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/icons/Cozy"

printf '\n%s\n' 'Launchers'
for launcher in cozy cozy-shell cozy-setup cozy-theme cozy-mode cozy-idle cozy-wallpaper cozy-terminal cozy-pomodoro cozy-calendar cozy-window-rules cozy-scene cozy-gpu cozy-game-check cozy-game-auto cozy-input cozy-dev cozy-launcher cozy-network cozy-clipboard cozy-inbox cozy-battery cozy-storage cozy-protect cozy-bar cozy-log cozy-notify cozy-ipc cozy-brightness cozy-display cozy-lifecycle; do
  check_link "${HOME}/.local/bin/${launcher}" "${PROJECT_ROOT}/bin/${launcher}"
done
check_link "${HOME}/.local/bin/cozy_state.py" "${PROJECT_ROOT}/bin/cozy_state.py"
check_link "${HOME}/.local/bin/cozy_log.py" "${PROJECT_ROOT}/bin/cozy_log.py"
check_link "${HOME}/.local/bin/cozy_notify.py" "${PROJECT_ROOT}/bin/cozy_notify.py"
check_link "${HOME}/.local/bin/cozy_ipc.py" "${PROJECT_ROOT}/bin/cozy_ipc.py"
check_link "${XDG_DATA_HOME:-${HOME}/.local/share}/applications/cozy-settings.desktop" \
  "${PROJECT_ROOT}/config/applications/cozy-settings.desktop"

printf '\n%s\n' 'Graphics'
if "${PROJECT_ROOT}/bin/cozy-gpu" status; then
  gpu_json="$("${PROJECT_ROOT}/bin/cozy-gpu" status --json)"
  if command -v jq >/dev/null 2>&1 \
      && [[ "$(jq -r '.nvidia_detected and (.driver_loaded | not)' <<<"${gpu_json}")" == true ]]; then
    printf '[warning] NVIDIA hardware is present but nvidia_drm is not loaded.\n'
    failures=$((failures + 1))
  fi
else
  printf '[invalid] graphics diagnostics failed\n'
  failures=$((failures + 1))
fi
if "${PROJECT_ROOT}/bin/cozy-game-check" status; then
  printf '[ok]      gaming diagnostics completed\n'
else
  printf '[invalid] gaming diagnostics failed\n'
  failures=$((failures + 1))
fi

printf '\n%s\n' 'State'
if "${PROJECT_ROOT}/bin/cozy-idle" generate >/dev/null 2>&1 \
    && grep -q 'inhibit_sleep = 3' "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/hypridle.conf"; then
  printf '[ok]      suspend waits for the session lock\n'
else
  printf '[invalid] generated Hypridle configuration\n'
  failures=$((failures + 1))
fi
if command -v jq >/dev/null 2>&1 \
    && jq -e '.mode == "cozy" or .mode == "focus" or .mode == "game"' \
      "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/mode.json" >/dev/null 2>&1; then
  printf '[ok]      desktop mode: %s\n' \
    "$(jq -r '.mode' "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/mode.json")"
else
  printf '[invalid] desktop mode state\n'
  failures=$((failures + 1))
fi

setup_json="$("${PROJECT_ROOT}/bin/cozy-setup" status 2>/dev/null || printf '{}')"
if command -v jq >/dev/null 2>&1 \
    && jq -e '.workspaces.total == 10
      and (.workspaces.primaryCount >= 1 and .workspaces.primaryCount <= 10)
      and (.workspaces.singleVisible >= 1 and .workspaces.singleVisible <= 10)' \
      <<<"${setup_json}" >/dev/null 2>&1; then
  printf '[ok]      workspace layout: primary 1–%s · single-display pills %s\n' \
    "$(jq -r '.workspaces.primaryCount' <<<"${setup_json}")" \
    "$(jq -r '.workspaces.singleVisible' <<<"${setup_json}")"
else
  printf '[invalid] workspace allocation settings\n'
  failures=$((failures + 1))
fi

bar_json="$("${PROJECT_ROOT}/bin/cozy-bar" status 2>/dev/null || printf '{}')"
if command -v jq >/dev/null 2>&1 \
    && jq -e '.version == 3 and (.primary | type == "array")
      and (.secondary | type == "array")' <<<"${bar_json}" >/dev/null 2>&1; then
  printf '[ok]      bar layout: %s primary / %s secondary modules\n' \
    "$(jq -r '.primary | length' <<<"${bar_json}")" \
    "$(jq -r '.secondary | length' <<<"${bar_json}")"
else
  printf '[invalid] bar layout state\n'
  failures=$((failures + 1))
fi

clipboard_json="$("${PROJECT_ROOT}/bin/cozy-clipboard" status 2>/dev/null || printf '{}')"
if command -v jq >/dev/null 2>&1 \
    && jq -e '.version == 1 and (.privacy.enabled | type == "boolean")
      and (.privacy.excluded_apps | type == "array")' <<<"${clipboard_json}" >/dev/null 2>&1; then
  printf '[ok]      clipboard privacy: %s · %s exclusion(s)\n' \
    "$(jq -r 'if .privacy.enabled then "enabled" else "disabled" end' <<<"${clipboard_json}")" \
    "$(jq -r '.privacy.excluded_apps | length' <<<"${clipboard_json}")"
else
  printf '[invalid] clipboard privacy state\n'
  failures=$((failures + 1))
fi

network_json="$("${PROJECT_ROOT}/bin/cozy-network" status 2>/dev/null || printf '{}')"
if command -v jq >/dev/null 2>&1 \
    && jq -e '.version == 1 and (.available | type == "boolean")
      and (.saved | type == "array") and (.wifi | type == "object")' \
      <<<"${network_json}" >/dev/null 2>&1; then
  printf '[ok]      saved Wi-Fi profiles: %s\n' \
    "$(jq -r '.saved | length' <<<"${network_json}")"
else
  printf '[invalid] NetworkManager Wi-Fi state\n'
  failures=$((failures + 1))
fi

protect_json="$("${PROJECT_ROOT}/bin/cozy-protect" status 2>/dev/null || printf '{}')"
if command -v jq >/dev/null 2>&1 \
    && jq -e '.version == 1 and (.configured | type == "boolean")
      and (.sources | type == "array") and (.sourceCount | type == "number")
      and (.schedule.frequency | IN("off", "hourly", "daily", "weekly"))
      and (.operation.running | type == "boolean")' \
      <<<"${protect_json}" >/dev/null 2>&1; then
  if [[ "$(jq -r '.configured' <<<"${protect_json}")" == true ]]; then
    printf '[ok]      encrypted backup: %s/%s source(s) available\n' \
      "$(jq -r '.availableSourceCount' <<<"${protect_json}")" \
      "$(jq -r '.sourceCount' <<<"${protect_json}")"
  else
    printf '[optional] encrypted Backblaze backup is not configured\n'
  fi
  if [[ "$(jq -r '.schedule.frequency' <<<"${protect_json}")" == off ]]; then
    printf '[ok]      automatic backup schedule: off\n'
  elif pgrep -f '[c]ozy-protect daemon' >/dev/null 2>&1; then
    printf '[ok]      automatic backup watcher: running · %s\n' \
      "$(jq -r '.schedule.frequency' <<<"${protect_json}")"
  else
    printf '[warning] automatic backup watcher is not running\n'
    failures=$((failures + 1))
  fi
else
  printf '[invalid] encrypted backup state\n'
  failures=$((failures + 1))
fi

if "${PROJECT_ROOT}/bin/cozy-capture" ocr-status >/dev/null 2>&1; then
  printf '[ok]      OCR languages: English · Japanese · vertical Japanese\n'
else
  printf '[invalid] OCR language data incomplete\n'
  failures=$((failures + 1))
fi

if [[ -x "${PROJECT_ROOT}/bin/cozy-shell" ]]; then
  if shell_status="$("${PROJECT_ROOT}/bin/cozy-shell" status 2>/dev/null)"; then
    printf '[ok]      Cozy Shell: %s\n' "${shell_status}"
  else
    printf '[stopped] Cozy Shell\n'
    failures=$((failures + 1))
  fi
fi

if command -v hyprctl >/dev/null && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  printf '\n%s\n' 'Hyprland'
  hyprctl version
  hyprctl monitors all
fi

printf '\n'
if ((failures == 0)); then
  printf 'Cozy doctor found no problems.\n'
else
  printf "Cozy doctor found %d problem(s). Run \`cozy repair\` for managed links and state.\n" "${failures}"
fi

exit "${failures}"
