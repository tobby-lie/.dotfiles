#!/bin/bash
#
# One-shot Fedora setup: Sway, kitty, zsh, tmux, nvim and Claude Code config.
#
#   git clone https://github.com/tobby-lie/.dotfiles.git ~/.dotfiles
#   ~/.dotfiles/install-fedora.sh
#
# Safe to re-run. Finished steps are skipped, and any existing config that
# would be replaced gets moved to ~/.dotfiles-backup/<timestamp>/ first.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Move $1 into the backup folder, keeping its full path
backup() {
    mkdir -p "$BACKUP_DIR$(dirname "$1")"
    mv "$1" "$BACKUP_DIR$1"
    log_warning "Moved existing $1 to $BACKUP_DIR$1"
}

# Symlink $1 to $2, backing up whatever is already at $2
link() {
    local src="$1"
    local dest="$2"

    if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
        log_info "$dest is already linked"
        return
    fi

    if [ -e "$dest" ] || [ -L "$dest" ]; then
        backup "$dest"
    fi

    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    log_info "Linked $dest -> $src"
}

check_fedora() {
    if ! grep -q '^ID=fedora$' /etc/os-release 2>/dev/null; then
        log_error "This script is for Fedora, use install-macos.sh or install-ubuntu.sh instead"
        exit 1
    fi
    if [ "$(id -u)" -eq 0 ]; then
        log_error "Run this as your own user, it asks for sudo when it needs it"
        exit 1
    fi
}

install_dependencies() {
    local packages=(
        # desktop
        sway swaybg swaylock fuzzel i3status grim playerctl brightnessctl
        wl-clipboard xclip
        # terminal
        zsh tmux neovim ripgrep fd-find fzf lazygit jq gh git curl tar xz
        # nvim builds its parsers and gopls with these
        gcc make golang tree-sitter-cli
        # ~/.claude/bin/check-skills
        ruby
    )
    local missing=()
    local package

    # kitty's own installer puts it in ~/.local/kitty.app
    if [ ! -x "$HOME/.local/kitty.app/bin/kitty" ]; then
        packages+=(kitty)
    fi

    for package in "${packages[@]}"; do
        rpm -q --whatprovides "$package" >/dev/null 2>&1 || missing+=("$package")
    done

    if [ "${#missing[@]}" -eq 0 ]; then
        log_info "All packages are already installed"
        return
    fi

    log_info "Installing: ${missing[*]}"
    sudo dnf install -y "${missing[@]}"
}

# The Sway config starts ~/.local/bin/kitty, wherever kitty itself lives
setup_kitty() {
    local app="$HOME/.local/kitty.app"
    local launcher="$HOME/.local/share/applications/kitty.desktop"

    if [ ! -x "$app/bin/kitty" ]; then
        link /usr/bin/kitty "$HOME/.local/bin/kitty"
        return
    fi

    link "$app/bin/kitty" "$HOME/.local/bin/kitty"
    link "$app/bin/kitten" "$HOME/.local/bin/kitten"

    # App launchers don't look inside ~/.local/kitty.app
    if [ ! -f "$launcher" ]; then
        mkdir -p "$(dirname "$launcher")"
        sed -e "s|^TryExec=kitty$|TryExec=$app/bin/kitty|" \
            -e "s|^Exec=kitty$|Exec=$app/bin/kitty|" \
            -e "s|^Icon=kitty$|Icon=$app/share/icons/hicolor/256x256/apps/kitty.png|" \
            "$app/share/applications/kitty.desktop" > "$launcher"
        log_info "Added kitty to the app launcher"
    fi
}

link_configs() {
    log_info "Linking configuration files..."

    local dir
    for dir in sway swaylock fuzzel i3status wallpaper kitty nvim cf; do
        link "$DOTFILES_DIR/$dir" "$HOME/.config/$dir"
    done
    link "$DOTFILES_DIR/tmux/tmux.conf" "$HOME/.config/tmux/tmux.conf"
    link "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
    # Fedora's ~/.bashrc loads everything in ~/.bashrc.d, so it stays as it is
    link "$DOTFILES_DIR/.bashrc" "$HOME/.bashrc.d/dotfiles.sh"
}

install_fonts() {
    local font_dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
    local tmp

    if [ -f "$font_dir/JetBrainsMonoNerdFont-Regular.ttf" ]; then
        log_info "JetBrains Mono Nerd Font is already installed"
        return
    fi

    log_info "Installing JetBrains Mono Nerd Font..."
    tmp="$(mktemp -d)"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz -o "$tmp/font.tar.xz"
    mkdir -p "$font_dir" "$tmp/font"
    tar -xJf "$tmp/font.tar.xz" -C "$tmp/font"
    cp "$tmp"/font/*.ttf "$font_dir/"
    rm -rf "$tmp"
    fc-cache -f
}

install_oh_my_zsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        log_info "oh-my-zsh is already installed"
        return
    fi

    log_info "Installing oh-my-zsh..."
    git clone -q --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
}

setup_tmux() {
    local tpm_dir="$HOME/.tmux/plugins/tpm"

    if [ ! -d "$tpm_dir" ]; then
        log_info "Installing Tmux Plugin Manager..."
        git clone -q https://github.com/tmux-plugins/tpm "$tpm_dir"
    fi

    log_info "Installing tmux plugins..."

    # tpm needs a running server. Use a throwaway one on its own socket so any
    # open sessions are left alone. Socket paths have a length limit, so keep
    # it directly under /tmp
    local socket_dir
    socket_dir="$(mktemp -d /tmp/tpm.XXXXXX)"
    env -u TMUX TMUX_TMPDIR="$socket_dir" tmux new-session -d -s dotfiles-install
    env -u TMUX TMUX_TMPDIR="$socket_dir" "$tpm_dir/bin/install_plugins"
    env -u TMUX TMUX_TMPDIR="$socket_dir" tmux kill-server
    rm -rf "$socket_dir"
}

# Same pinned version and checksum as install-macos.sh
install_nvm() {
    local version="v0.40.7"
    local sha256="066ce4eaf4d78eaa6410433bc9ba58faaba646157cbbed6109153e6c24c5f8a5"
    local installer
    export NVM_DIR="$HOME/.nvm"

    if [ -s "$NVM_DIR/nvm.sh" ]; then
        log_info "nvm is already installed"
    else
        log_info "Installing nvm $version..."
        installer="$(mktemp)"
        curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$version/install.sh" -o "$installer"
        echo "$sha256  $installer" | sha256sum -c -

        # The installer errors if $NVM_DIR is set but missing. PROFILE=/dev/null
        # keeps it from appending to the symlinked .zshrc, which already loads nvm
        mkdir -p "$NVM_DIR"
        PROFILE=/dev/null bash "$installer"
        rm -f "$installer"
    fi

    if [ -s "$NVM_DIR/alias/default" ]; then
        log_info "Node is already installed"
        return
    fi

    log_info "Installing the latest Node LTS as the nvm default..."
    # nvm.sh doesn't work under set -eu, so run it in a plain bash
    bash -c 'source "$NVM_DIR/nvm.sh" && nvm install --lts && nvm alias default "lts/*"'
}

install_nvim_plugins() {
    local lock="nvim/lazy-lock.json"
    local lock_was_clean=false
    if git -C "$DOTFILES_DIR" diff --quiet -- "$lock"; then
        lock_was_clean=true
    fi

    log_info "Installing neovim plugins at the versions pinned in lazy-lock.json..."
    nvim --headless "+Lazy! restore" +qa

    # The restore quits before the treesitter parsers finish, so wait for them.
    # Keep this list the same as nvim/after/plugin/treesitter.lua
    log_info "Building treesitter parsers..."
    nvim --headless "+lua require('nvim-treesitter').install({'python','javascript','rust','c','lua','vim','vimdoc','query','go','terraform'}):wait(300000)" +qa
    echo

    # lazy.nvim rewrites its own entry in the lockfile on a fresh install
    if [ "$lock_was_clean" = true ]; then
        git -C "$DOTFILES_DIR" checkout -q -- "$lock"
    fi
}

# Same pinned version and checksum as install-macos.sh
install_safe_chain() {
    local version="1.5.20"
    local sha256="0ad25efe15d1fa56105157a454d647223e78eb0c53d1f85e3d10afcd722e7bfd"
    local installer
    local zdotdir

    if "$HOME/.safe-chain/bin/safe-chain" --version 2>/dev/null | grep -q "$version"; then
        log_info "safe-chain $version is already installed"
        return
    fi

    installer="$(mktemp)"
    zdotdir="$(mktemp -d)"

    log_info "Installing Aikido safe-chain $version..."
    curl -fsSL "https://github.com/AikidoSec/safe-chain/releases/download/$version/install-safe-chain.sh" -o "$installer"
    echo "$sha256  $installer" | sha256sum -c -

    # Setup would append to .zshrc, which is a symlink into this repo. Send that
    # to a scratch dir, .zshrc already loads safe-chain
    ZDOTDIR="$zdotdir" sh "$installer"
    rm -rf "$installer" "$zdotdir"
}

set_default_shell() {
    local user
    user="$(id -un)"
    if [ "$(getent passwd "$user" | cut -d: -f7)" = /usr/bin/zsh ]; then
        log_info "zsh is already the default shell"
        return
    fi
    log_info "Making zsh the default shell..."
    sudo usermod --shell /usr/bin/zsh "$user"
}

# Sway has its own setting for this in sway/config
set_gnome_caps_escape() {
    local schema="org.gnome.desktop.input-sources"
    local current

    current="$(gsettings get "$schema" xkb-options 2>/dev/null)" || return 0
    case "$current" in
        *caps:escape*) log_info "Caps Lock is already Escape in GNOME" ;;
        "@as []" | "[]")
            gsettings set "$schema" xkb-options "['caps:escape']"
            log_info "Caps Lock is now Escape in GNOME"
            ;;
        *) log_warning "GNOME already has keyboard options ($current), so Caps Lock was left alone" ;;
    esac
}

# claude-config is private and lives directly in ~/.claude
setup_claude_config() {
    local claude_dir="$HOME/.claude"
    local tmp
    local file

    if [ -d "$claude_dir/.git" ]; then
        log_info "~/.claude is already the claude-config repo"
        return
    fi

    if ! gh auth status --hostname github.com >/dev/null 2>&1; then
        log_warning "Skipped the Claude config because gh isn't logged in. Run this, then re-run the script:"
        log_warning "  gh auth login --hostname github.com --git-protocol https --web"
        return
    fi

    log_info "Setting up ~/.claude from claude-config..."
    tmp="$(mktemp -d)"
    gh repo clone tobby-lie/claude-config "$tmp/repo" -- --quiet --no-checkout

    # Back up only the files the repo replaces, so logins and history stay put
    mkdir -p "$claude_dir"
    while IFS= read -r -d '' file; do
        if [ -f "$claude_dir/$file" ] || [ -L "$claude_dir/$file" ]; then
            backup "$claude_dir/$file"
        fi
    done < <(git -C "$tmp/repo" ls-tree -rz --name-only HEAD)

    mv "$tmp/repo/.git" "$claude_dir/.git"
    rm -rf "$tmp"
    git -C "$claude_dir" reset -q --hard HEAD
    git -C "$claude_dir" submodule --quiet update --init
}

# Main installation
main() {
    log_info "Starting Fedora dotfiles installation..."

    check_fedora
    install_dependencies
    setup_kitty
    link_configs
    install_fonts
    install_oh_my_zsh
    setup_tmux
    install_nvm
    install_nvim_plugins
    install_safe_chain
    set_default_shell
    set_gnome_caps_escape
    setup_claude_config

    log_info "Installation complete!"
    log_info "Log out, choose Sway from the gear icon on the login screen, and log back in"
    log_info "If the monitors are in the wrong order, edit the output lines in sway/config"
    if [ -d "$BACKUP_DIR" ]; then
        log_warning "Replaced configs were backed up to $BACKUP_DIR"
    fi
}

main
