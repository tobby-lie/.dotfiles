# .dotfiles

My terminal and desktop setup for macOS and Fedora. Everything uses the Everforest dark theme.

| Folder or file | What it configures |
| --- | --- |
| `nvim` | Neovim |
| `tmux` | tmux |
| `kitty` | kitty (terminal) |
| `.zshrc`, `.bashrc` | shell aliases and paths |
| `sway`, `swaylock`, `fuzzel`, `i3status` | Fedora desktop: windows, lock screen, app launcher, status bar |
| `wallpaper` | wallpapers |
| `cf` | C++ template script for competitive programming (`cfinit <name>`) |
| `i3` | old Ubuntu desktop, replaced by `sway` |

## Install

The macOS and Fedora scripts are safe to re-run. They symlink the configs, so an edit in this repo takes effect without copying. They move any file they replace to `~/.dotfiles-backup/<timestamp>/`.

Both also install oh-my-zsh, the tmux and Neovim plugins, Node (through nvm), Aikido safe-chain (malware checks for npm and pip) and JetBrains Mono Nerd Font.

### macOS

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/tobby-lie/.dotfiles/main/install-macos.sh)"
```

This installs Homebrew and everything in `Brewfile`, and clones the repo to `~/.config/.dotfiles`. From an existing clone, run `./install-macos.sh` instead.

### Fedora

```
git clone https://github.com/tobby-lie/.dotfiles.git ~/.dotfiles
~/.dotfiles/install-fedora.sh
```

1. Run `gh auth login`, then run the script again. The second run sets up `~/.claude` from the private `claude-config` repo.
2. Log out and pick Sway from the gear icon on the login screen.
3. If the monitors are in the wrong order, edit the `output` lines in `sway/config`.

### Ubuntu

`install-ubuntu.sh` sets up the old i3 desktop, and I no longer maintain it. It overwrites `~/.bashrc` and folders in `~/.config` without a backup.

## Keys

| Tool | Start here |
| --- | --- |
| Sway | `Super+/` shows the main keys. The list lives in `sway/keys.txt`. |
| tmux | The prefix is `Ctrl+A`. Then `\|` or `-` splits, `g` opens lazygit and `f` finds a window. |
| tmux and Neovim | `Ctrl+H/J/K/L` moves between panes and splits. |
| Neovim | The leader is `Space`. Then `pf` finds files, `pg` searches text and `pv` opens the file browser. |

On Fedora, Caps Lock is Escape. In Sway, left Ctrl and left Alt are also swapped, so Ctrl sits by the spacebar.

## Notes

- Work settings and tokens go in `~/.zshrc.local`. `.zshrc` loads it, and it stays out of this repo.
- Neovim installs its language servers the first time it opens.
- If Rust shows conflicting language server errors, run `rustup component add rust-analyzer`.
