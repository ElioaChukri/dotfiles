export ZDOTDIR=$HOME/.config/zsh/

# Each shell start adds the same directories. This option keeps one copy of each.
typeset -U path PATH
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$HOME/.ghcup/bin:$PATH"

export EDITOR=nvim
