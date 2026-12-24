# .dotfiles

## macOS

Fresh Mac, one command:

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/tobby-lie/.dotfiles/main/install-macos.sh)"
```

It installs Homebrew, clones this repo into `~/.config/.dotfiles` and sets everything up from there. It asks for your password once because Homebrew needs sudo. If you already have a clone, run `./install-macos.sh` from it instead. Re-running is fine, it skips anything that's already done.

What the script does:
- checks the C compiler can actually build something, and installs the Command Line Tools update if that's what's broken (nvim's treesitter parsers need it)
- installs everything in `Brewfile`, including OpenCode and the JetBrains Mono Nerd Font kitty uses. OpenCode's config lives in the private `claude-config` repo, next to Claude Code's
- symlinks `.zshrc`, `nvim`, `tmux/tmux.conf`, `kitty` and `cf` into place, moving whatever was there to `~/.dotfiles-backup/<timestamp>/`
- installs oh-my-zsh, tpm and the tmux plugins, the nvim plugins pinned in `lazy-lock.json`, nvm with the latest Node LTS as the default, and Aikido safe-chain
- copies the `.ttf`/`.otf` fonts from `.fonts` into `~/Library/Fonts`

Mason LSP servers and treesitter parsers still install the first time you open nvim.

Machine-specific stuff like work env vars and tokens goes in `~/.zshrc.local`. `.zshrc` sources it when it exists, and it never gets committed.

## Fedora

```
git clone https://github.com/tobby-lie/.dotfiles.git ~/.dotfiles
~/.dotfiles/install-fedora.sh
```

It asks for your password when it installs packages. Re-running is fine, it skips anything that's already done.

What the script does:
- installs Sway and its tools, zsh, tmux, Neovim and kitty with `dnf` (kitty is skipped if its own installer already put it in `~/.local/kitty.app`)
- symlinks the configs into place, moving whatever was there to `~/.dotfiles-backup/<timestamp>/`. Fedora's `~/.bashrc` stays, the aliases load from `~/.bashrc.d`
- installs JetBrains Mono Nerd Font, oh-my-zsh, tpm and the tmux plugins, the nvim plugins pinned in `lazy-lock.json`, nvm with the latest Node LTS, and Aikido safe-chain
- makes zsh the default shell and Caps Lock an Escape key
- sets up `~/.claude` from the private `claude-config` repo. This needs `gh auth login` first, so on a fresh machine log in and run the script again

Then log out and pick Sway from the gear icon on the login screen. The monitor order in `sway/config` is specific to my desk.

## Ubuntu

`git clone` the repo into `~/.dotfiles` then run `install-ubuntu.sh`

# Usage

## Neovim
Install `neovim` from source: https://github.com/neovim/neovim/blob/master/INSTALL.md#install-from-source

Clone this repo into your `~/.config` directory, when you open up `nvim`, `lazy.nvim` will automatically load the plugins. 

NOTE: `ripgrep` must be installed for this config to work.

## Bash
In addition, run the `bash_init.sh` script to symlink the `.bashrc` file into the proper path and `source` it.

## Terminal emulator
TODO: WIP -> configure kitty
[kitty](https://sw.kovidgoyal.net/kitty/)

There is a minimal `/kitty/kitty.conf` and you can run `kitty -c /kitty/kitty.conf` to activate it

## Tmux
This config uses the [Tmux Plugin Manager](https://github.com/tmux-plugins/tpm) for tmux plugins. You'll need to 
```
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```
then run (while inside of a `tmux` server)
```
tmux source ~/.config/tmux/tmux.conf
```
then run (while inside of a `tmux` server)
`prefix` + `I`

## Npm
`Node.js` is required for some lsp things (`apt-get install npm`)

Note: Sometimes your node may become stale, go here to get the most up to date version -- https://nodejs.org/en/download/package-manager
    this is pertinent so that the lsp works as intended.

## gcc
`gcc` is required for some lsp things (`apt-get install gcc`)

## i3
To get started with `i3`, I just use a machine running `ubuntu-server` and run the following commands to get into `i3`
```
sudo apt install i3
```
```
sudo apt install xinit
```
```
startx
```

* Helpful `i3` series: https://www.youtube.com/playlist?list=PL5ze0DjYv5DbCv9vNEzFmP6sU7ZmkGzcf

## feh
I use `feh` (`sudo apt install feh`) to load my wall paper in my `i3` config

## fonts
The `.fonts` folder must be copied into the system's `~/.fonts` folder

## playerctl
`playerctl` is required for `i3` config (`sudo apt install playerctl`)

## xrander
Perhaps `xrander` config in `i3` could be useful?

## i3blocks
TODO: WIP -> set up i3blocks
`i3blocks` is used to customize the `i3` status block (`sudo apt install i3blocks`)

## timedatectl
To fix the timezone of a VM you can run
`$ sudo timedatectl set-timezone <timezone>`
`$ timedatectl`

## Rust
You may have to run `rustup component add rust-analyzer` after `rustaceanvim` is set up
to resolve conflicting lsp errors.
