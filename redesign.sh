#!/usr/bin/env bash
# Try the redesign on the live desktop:  ./redesign.sh on | off
# "off" puts back exactly the links and style choice that "on" found.
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
STATE="${XDG_STATE_HOME:-${HOME}/.local/state}/cozy/redesign-restore"
THEME_JSON="${HOME}/.config/cozy/theme.json"
# The shell, the compositor config, and every helper come from this checkout,
# because the helpers call each other by the folder they live in.
LINKS=(.config/quickshell:config/quickshell .config/hypr:config/hypr)
for helper in "${ROOT}"/bin/cozy*; do
  [[ -f "${helper}" ]] && LINKS+=(".local/bin/${helper##*/}:bin/${helper##*/}")
done
ABSENT="(none)"
export PYTHONDONTWRITEBYTECODE=1

# The idle daemon keeps the path of the helper that started it, so start it again.
restart_idle() {
  (setsid "${HOME}/.local/bin/cozy-idle" restart >/dev/null 2>&1 &)
}

restart_shell() {
  "${HOME}/.local/bin/cozy-shell" restart \
    || printf 'The shell did not restart cleanly; run: cozy-shell restart\n' >&2
}

case "${1:-}" in
  on)
    for pair in "${LINKS[@]}"; do
      link="${HOME}/${pair%%:*}"
      [[ -L "${link}" || ! -e "${link}" ]] || { printf '%s is not a symlink; leaving everything alone.\n' "${link}" >&2; exit 1; }
    done
    mkdir -p "$(dirname "${STATE}")"
    [[ -f "${STATE}" ]] || jq -r '.selectedStyle // ""' "${THEME_JSON}" >"${STATE}"
    # Remember each original once; never record our own links as the original.
    for pair in "${LINKS[@]}"; do
      target="$(readlink "${HOME}/${pair%%:*}" || printf '%s' "${ABSENT}")"
      if [[ "${target}" != "${ROOT}/"* ]]; then
        others="$(grep -v "^${pair%%:*}"$'\t' "${STATE}" || true)"
        printf '%s\n%s\t%s\n' "${others}" "${pair%%:*}" "${target}" >"${STATE}.new"
        mv "${STATE}.new" "${STATE}"
      fi
    done
    for pair in "${LINKS[@]}"; do
      ln -sfn "${ROOT}/${pair#*:}" "${HOME}/${pair%%:*}"
    done
    "${ROOT}/bin/cozy-theme" apply >/dev/null
    hyprctl reload >/dev/null
    restart_idle
    restart_shell
    printf 'Redesign on. Go back with: %s off\n' "${ROOT}/redesign.sh"
    ;;
  off)
    [[ -f "${STATE}" ]] || { printf 'The redesign is not on.\n'; exit 0; }
    mapfile -t saved <"${STATE}"
    for line in "${saved[@]:1}"; do
      [[ "${line}" == .*$'\t'/* || "${line}" == .*$'\t'"${ABSENT}" ]] || { printf 'Unreadable restore file %s; nothing changed.\n' "${STATE}" >&2; exit 1; }
    done
    for line in "${saved[@]:1}"; do
      if [[ "${line#*$'\t'}" == "${ABSENT}" ]]; then
        rm -f -- "${HOME}/${line%%$'\t'*}"
      else
        ln -sfn "${line#*$'\t'}" "${HOME}/${line%%$'\t'*}"
      fi
    done
    if [[ -n "${saved[0]}" ]]; then
      updated="$(jq --arg style "${saved[0]}" '.selectedStyle = $style' "${THEME_JSON}")"
      printf '%s\n' "${updated}" >"${THEME_JSON}"
    fi
    "${HOME}/.local/bin/cozy-theme" apply >/dev/null
    hyprctl reload >/dev/null
    restart_idle
    restart_shell
    rm -f "${STATE}"
    printf 'Original look restored.\n'
    ;;
  *) printf 'Usage: %s on|off\n' "$0" >&2; exit 2 ;;
esac
