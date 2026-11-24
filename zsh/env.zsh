export ZSH_AUTOSUGGEST_STRATEGY=(history)
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20

# Colorize sudo password prompt 
export SUDO_PROMPT="$(tput setaf 1 bold)Password:$(tput sgr0) "

# Permanently switch golang's path to ~/.local/share/go
export GOPATH="$HOME/.local/share/go"
export PATH="$PATH:$GOPATH/bin"
