#!/usr/bin/env bash

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
BACKUP=true
BACKUP_DIR="${HOME}/.dotfiles-backup/$(date +%Y%m%d_%H%M%S)"

# Format: "source_path target_path"
# For tmux we must specify the full path to avoid symlinking the entire tmux directory which contains plugins that shouldn't be in the repo
# For niri, DMS and each device write their own files beside the config, so we only link the config file
# For nvim, we link the entire directory so that the lock file and each new plugin file are tracked without a new entry
# For zsh, we must link the individual files to allow for machine-specific files alongside our files
# For .zshenv, we link it twice because zsh reads it from $HOME first, then from $ZDOTDIR in each child shell
# For ghostty, we link only the config file because DMS writes its theme file into the same directory
declare -a LINKS=(
    "ghostty/config.ghostty         ~/.config/ghostty/config.ghostty"
    "niri/config.kdl                ~/.config/niri/config.kdl"
    "nvim                           ~/.config/nvim"
    "starship/starship.toml         ~/.config/starship.toml"
    "tmux/tmux.conf                 ~/.config/tmux/tmux.conf"
    "zsh/.zshenv                    ~/.zshenv"
    "zsh/.zshenv                    ~/.config/zsh/.zshenv"
    "zsh/.zshrc                     ~/.config/zsh/.zshrc"
    "zsh/aliases.zsh                ~/.config/zsh/aliases.zsh"
    "zsh/env.zsh                    ~/.config/zsh/env.zsh"
    "zsh/functions.zsh              ~/.config/zsh/functions.zsh"
)

log()    { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }
ok()     { printf '[\033[32mOK\033[0m]  %s\n' "$*"; }
warn()   { printf '[\033[33mWARN\033[0m] %s\n' "$*"; }
err()    { printf '[\033[31mERR\033[0m] %s\n' "$*" >&2; }
dry()    { printf '[\033[36mDRY\033[0m] %s\n' "$*"; }

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Options:
  -n, --dry-run     Print actions without executing
  -b, --no-backup   Skip backup of existing files before replacing
  -h, --help        Show this help
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)   DRY_RUN=true ;;
        -b|--no-backup) BACKUP=false ;;
        -h|--help)      usage; exit 0 ;;
        *) err "Unknown option: $1"; usage; exit 1 ;;
    esac
    shift
done

ensure_cmd() {
    local cmd="$1"
    if ! command -v "$cmd" &>/dev/null; then
        err "Required command not found: $cmd"
        exit 1
    fi
}

link_file() {
    local src="$1"
    local target="$2"

    src="${DOTFILES_DIR}/${src}"
    
    # Need to manually expand ~ in quotes
    target="${target/#\~/$HOME}"

    if [[ ! -e "$src" ]]; then
        err "Source missing: $src"
        return 1
    fi

    local target_dir
    target_dir="$(dirname "$target")"

    # An existing non-symlink file/dir must leave before we link
    local existing=false
    if [[ -e "$target" && ! -L "$target" ]]; then
        existing=true
    fi

    # The backup keeps the path below $HOME, because two targets can have the same file name
    local backup_path="${BACKUP_DIR}/${target#"$HOME"/}"

    if "$DRY_RUN"; then
        dry "mkdir -p $target_dir"
        if "$existing" && "$BACKUP"; then
            dry "mv $target -> $backup_path"
        elif "$existing"; then
            dry "rm -rf $target"
        fi
        dry "ln -sfn $src -> $target"
        return 0
    fi

    mkdir -p "$target_dir"

    if "$existing"; then
        if "$BACKUP"; then
            mkdir -p "$(dirname "$backup_path")"
            mv "$target" "$backup_path"
            warn "Backed up existing: $target -> $backup_path"
        else
            rm -rf "$target"
            warn "Removed existing: $target"
        fi
    fi

    ln -sfn "$src" "$target"
    ok "$target -> $src"
}

clone_repo() {
    local name="$1"
    local url="$2"
    local dest="$3"

    if [[ -d "$dest" ]]; then
        log "$name already exists at $dest, skipping clone"
        return 0
    fi

    if "$DRY_RUN"; then
        dry "git clone $url $dest"
        return 0
    fi

    log "Installing $name"
    git clone "$url" "$dest"
}

log "Dotfiles dir: $DOTFILES_DIR"
"$DRY_RUN" && log "Dry run mode — no changes will be made"


ensure_cmd git 

failed=0
for entry in "${LINKS[@]}"; do
    read -r src target <<< "$entry"
    link_file "$src" "$target" || (( failed++ )) || true
done

if (( failed > 0 )); then
    err "$failed link(s) failed"
    exit 1
fi

# TPM installs the other plugins beside itself, in the directory of tmux.conf.
clone_repo "Tmux Plugin Manager" "https://github.com/tmux-plugins/tpm" "$HOME/.config/tmux/plugins/tpm"
# .zshrc sources zinit from this path.
clone_repo "zinit" "https://github.com/zdharma-continuum/zinit.git" "$HOME/.local/share/zinit/zinit.git"

log "Done"
