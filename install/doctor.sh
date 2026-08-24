#!/usr/bin/env bash

set -u

readonly PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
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

printf '%s\n' 'Commands'
for command_name in Hyprland hyprctl qs hyprlock wpctl; do
  check_command "${command_name}"
done

printf '\n%s\n' 'Configuration'
for path in \
  "${PROJECT_ROOT}/hosts/local.env" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/hypr/hyprland.lua" \
  "${XDG_CONFIG_HOME:-${HOME}/.config}/quickshell/shell.qml"; do
  if [[ -e "${path}" ]]; then
    printf '[ok]      %s\n' "${path}"
  else
    printf '[missing] %s\n' "${path}"
    failures=$((failures + 1))
  fi
done

if command -v hyprctl >/dev/null && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
  printf '\n%s\n' 'Hyprland'
  hyprctl version
  hyprctl monitors all
fi

exit "${failures}"

