export EDITOR="${EDITOR:-nvim}"
export VISUAL="${VISUAL:-${EDITOR}}"
export PAGER="${PAGER:-less}"
export LESS="${LESS:--FRX}"

typeset -U path PATH
path=("${HOME}/.local/bin" $path)
export PATH
