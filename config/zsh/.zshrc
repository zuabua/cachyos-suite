# Interactive Cozy Zsh configuration.
[[ -o interactive ]] || return

# Keep suite launchers visible even when a terminal starts with a minimal PATH.
typeset -U path PATH
path=("${HOME}/.local/bin" $path)
export PATH

# Reuse the user's generated Powerlevel10k prompt immediately when its cache is
# available. The full theme and ~/.p10k.zsh are loaded at the end of this file.
if [[ -r "${XDG_CACHE_HOME:-${HOME}/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-${HOME}/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Preserve an existing Node toolchain without forcing a nonexistent custom
# NVM_DIR. A fresh official NVM install can therefore use ~/.nvm, while older
# Cozy installations under the XDG configuration directory keep working.
if [[ -d "${HOME}/.nvm" ]]; then
  export NVM_DIR="${HOME}/.nvm"
elif [[ -d "${HOME}/.config/nvm" ]]; then
  export NVM_DIR="${HOME}/.config/nvm"
else
  unset NVM_DIR
fi
if [[ -n "${NVM_DIR:-}" && -s "${NVM_DIR}/nvm.sh" ]]; then
  source "${NVM_DIR}/nvm.sh"
fi

autoload -Uz compinit colors
colors

if [[ -r "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/shell-colors.zsh" ]]; then
  source "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/shell-colors.zsh"
fi

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-${HOME}/.cache}/zsh/zcompcache"
mkdir -p -- "${XDG_CACHE_HOME:-${HOME}/.cache}/zsh"
compinit -d "${XDG_CACHE_HOME:-${HOME}/.cache}/zsh/zcompdump-${ZSH_VERSION}"

setopt auto_cd auto_pushd pushd_ignore_dups pushd_silent
setopt extended_glob interactive_comments
setopt hist_expire_dups_first hist_find_no_dups hist_ignore_all_dups
setopt hist_ignore_space hist_reduce_blanks hist_save_no_dups share_history
setopt prompt_subst

HISTFILE="${XDG_STATE_HOME:-${HOME}/.local/state}/zsh/history"
HISTSIZE=100000
SAVEHIST=100000
mkdir -p -- "${HISTFILE:h}"

bindkey -e
bindkey '^[[1;5D' backward-word
bindkey '^[[1;5C' forward-word
bindkey '^[[3;5~' kill-word
bindkey '^[^?' backward-kill-word

# Keep plain Up/Down on local Zsh history even when Atuin is enabled.
bindkey '^[[A' up-line-or-history
bindkey '^[[B' down-line-or-history
bindkey '^[OA' up-line-or-history
bindkey '^[OB' down-line-or-history

function cozy-select-backward-char() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle backward-char
}

function cozy-select-forward-char() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle forward-char
}

function cozy-select-up-line() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle up-line
}

function cozy-select-down-line() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle down-line
}

function cozy-select-beginning-of-line() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle beginning-of-line
}

function cozy-select-end-of-line() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle end-of-line
}

function cozy-select-backward-word() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle backward-word
}

function cozy-select-forward-word() {
  (( REGION_ACTIVE )) || zle set-mark-command
  zle forward-word
}

function cozy-backspace() {
  if (( REGION_ACTIVE )); then
    zle kill-region
  else
    zle backward-delete-char
  fi
}

zle -N cozy-select-backward-char
zle -N cozy-select-forward-char
zle -N cozy-select-up-line
zle -N cozy-select-down-line
zle -N cozy-select-beginning-of-line
zle -N cozy-select-end-of-line
zle -N cozy-select-backward-word
zle -N cozy-select-forward-word
zle -N cozy-backspace

bindkey '^[[1;2D' cozy-select-backward-char
bindkey '^[[1;2C' cozy-select-forward-char
bindkey '^[[1;2A' cozy-select-up-line
bindkey '^[[1;2B' cozy-select-down-line
bindkey '^[[1;2H' cozy-select-beginning-of-line
bindkey '^[[1;2F' cozy-select-end-of-line
bindkey '^[[1;6D' cozy-select-backward-word
bindkey '^[[1;6C' cozy-select-forward-word
bindkey '^?' cozy-backspace

if [[ -r "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/fzf-colors.zsh" ]]; then
  source "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/fzf-colors.zsh"
else
  export FZF_DEFAULT_OPTS='--height=45% --layout=reverse --border=rounded --info=inline --prompt="❯ " --pointer="›" --marker="•" --color=bg+:#2b2528,bg:#171416,spinner:#d08b68,hl:#d6aa72,fg:#b9aaa0,header:#86a4b6,info:#9caf88,pointer:#d08b68,marker:#d08b68,fg+:#f3e9dc,prompt:#d08b68,hl+:#d6aa72,border:#5f5150'
fi

export YAZI_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/yazi"

if (( $+commands[fzf] )); then
  source <(fzf --zsh)
fi

if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

function y() {
  local cwd_file cwd
  cwd_file="$(mktemp -t yazi-cwd.XXXXXX)" || return
  command yazi "$@" --cwd-file="${cwd_file}"
  cwd="$(<"${cwd_file}")"
  [[ -n "${cwd}" && "${cwd}" != "${PWD}" ]] && builtin cd -- "${cwd}"
  command rm -f -- "${cwd_file}"
}

if (( $+commands[atuin] )); then
  eval "$(atuin init zsh --disable-up-arrow --disable-ai)"
  if (( ${+widgets[atuin-search]} )); then
    bindkey '^R' atuin-search
    bindkey '^[[1;5A' atuin-search
  fi
fi

alias ls='ls --color=auto --group-directories-first'
alias ll='ls -lah'
alias grep='grep --color=auto'
alias ..='cd ..'
alias ...='cd ../..'
# Keep the setup helper available even in shells that cached a previous miss
# before the installer created the ~/.local/bin symlink.
alias cozy-setup="${HOME}/.local/bin/cozy-setup"
alias cozy="${HOME}/.local/bin/cozy"

function _cozy() {
  local -a commands
  commands=(
    'status:show desktop state and health'
    'shell:control the Quickshell desktop shell'
    'setup:manage first-run setup'
    'theme:manage desktop themes'
    'mode:manage Cozy, Focus, and Game modes'
    'idle:manage idle and power behavior'
    'wallpaper:manage wallpapers'
    'terminal:control the persistent drop-down terminal'
    'timer:control the focus and break timer'
    'calendar:read or configure local iCalendar agenda sources'
    'notifications:manage Quiet mode and notification history'
    'windows:manage application workspace rules'
    'gpu:inspect or configure graphics hardware'
    'game-check:validate gaming readiness'
    'input:configure keyboard and pointer preferences'
    'dev:set up or diagnose developer tooling'
    'settings:open Cozy Settings'
    'launcher:manage launcher history'
    'battery:manage battery warning state'
    'version:print the Cozy version'
    'backup:create or list rollback snapshots'
    'rollback:restore a rollback snapshot'
    'update:check for or apply updates'
    'support-bundle:create a diagnostic archive'
    'doctor:diagnose the installation and live session'
    'repair:restore managed links and desktop state'
  )

  if (( CURRENT == 2 )); then
    _describe 'cozy command' commands
    return
  fi

  case "${words[2]}" in
    shell)
      _values 'shell action' start foreground stop restart reload status logs
      ;;
    setup)
      _values 'setup action' status save dismiss reset
      ;;
    theme)
      _values 'theme action' list status apply mode set regenerate wallpaper-changed override clear-overrides export import
      ;;
    mode)
      if [[ "${words[3]}" == set ]]; then
        _values 'desktop mode' cozy focus game
      else
        _values 'mode action' get set toggle-focus toggle-game reconcile apply run
      fi
      ;;
    idle)
      _values 'idle action' start restart daemon generate allow-idle lock dim restore-brightness dpms wake resume status
      ;;
    wallpaper)
      _values 'wallpaper action' list selections set clear open
      ;;
    capture)
      _values 'capture action' full-copy region-copy region-save annotate color ocr ocr-english ocr-japanese ocr-vertical ocr-status
      ;;
    terminal)
      _values 'terminal action' toggle show hide status
      ;;
    timer)
      if [[ "${words[3]}" == select ]]; then
        _values 'timer phase' work break
      else
        _values 'timer action' status start pause toggle reset select
      fi
      ;;
    calendar)
      _values 'calendar action' status events configure clear
      ;;
    notifications)
      _values 'notification action' status get set toggle configure history
      ;;
    dev)
      _values 'developer action' status setup sync health
      ;;
    input)
      _values 'input action' status save
      ;;
    gpu)
      _values 'graphics action' status setup
      ;;
    launcher)
      _values 'launcher action' status record clear recent calculate
      ;;
    battery)
      _values 'battery action' status reset check
      ;;
    backup)
      _values 'backup action' list
      ;;
    update)
      _values 'update action' check apply
      ;;
    status)
      _values 'output format' --json
      ;;
    repair)
      _values 'repair option' --dry-run --no-restart
      ;;
  esac
}
compdef _cozy cozy

# Load the suite-managed Powerlevel10k layout linked at ~/.p10k.zsh. Keeping the
# conventional path means `p10k configure` updates the portable repository copy
# through that link. The supporting interaction plugins are loaded afterward so
# syntax highlighting remains the final ZLE hook.
if [[ -r /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme ]]; then
  source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme
  [[ ! -r "${HOME}/.p10k.zsh" ]] || source "${HOME}/.p10k.zsh"
  if [[ -r "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/p10k-colors.zsh" ]]; then
    source "${XDG_CONFIG_HOME:-${HOME}/.config}/cozy/generated/p10k-colors.zsh"
    (( $+functions[p10k] )) && p10k reload
  fi
fi

if [[ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

if [[ -r /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi
