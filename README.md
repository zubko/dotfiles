# dotfiles

Config for zsh, tmux, git, vim, nvim and Rex. One repo for Macs, Debian Linux and Raspberry Pi.

## Layout

- `shared/` works on every machine: `shared/zsh`, `shared/tmux`, `shared/git`, `shared/vim`, `shared/nvim`, `shared/rex`. `shared/lazyvim` is a LazyVim config to compare with, see its README.
- `macos/` and `linux/` hold only things that depend on the OS. Today that is `macos/zsh/zprofile` and `linux/zsh/zprofile`. `macos/.config` holds skhd, yabai and revdiff, applied with `macos/apply-configs.sh`.
- Rule: a new setting goes to `shared/` unless it only makes sense on one OS.
- `tests/tmux-menu/` holds the tests for the tmux menu.

## New machine

```
git clone <repo> ~/dotfiles
~/dotfiles/install.sh
exec zsh
```

On Linux, log out and in once after the run. `chsh` changes the login shell, and the change applies to new logins only.

`install.sh` is safe to run again. Every run prints one line per file: `changed`, `already in place` or `skipped (...)`.

## What install.sh does in $HOME

- installs missing packages: zsh, tmux, git, vim, neovim, ripgrep, eza, fnm, tree-sitter-cli, and gcc on Linux. macOS uses brew. Linux uses apt, except neovim (GitHub release into `~/.local/opt/nvim`, apt is too old), fnm (its own installer into `~/.local/bin`) and tree-sitter-cli (GitHub release into `~/.local/bin`). It prints a hint when apt has no eza.
- sets the login shell to zsh when it is not zsh yet
- installs oh-my-zsh, three plugins and links the `alex` theme
- adds a managed block to `~/.zshrc`, `~/.zprofile`, `~/.tmux.conf` and `~/.vimrc`. The block holds one include line that points at the file in this repo.
- adds an `include.path` line to `~/.gitconfig`
- links `~/.config/nvim` to `shared/nvim` when nvim 0.10 or newer is installed
- links `~/.config/rex` to `shared/rex` when Rex is installed
- makes a `.bak.<timestamp>` copy of every file it changes

Machine-only lines go above the managed block. In `~/.gitconfig` they go below the `[include]` section: git reads top to bottom and the last value wins.

## Existing machine after this layout change

```
cd ~/dotfiles && git pull && ./install.sh && exec zsh
```

The old file paths are gone, so a plain `git pull` leaves new shells without config until `install.sh` runs.

On a machine that had its own `~/.tmux.conf` or `~/.vimrc`, the old content stays above the new block. Compare it with the shared file once and delete it by hand. Same for the old `[user]` lines in `~/.gitconfig`.

## Daily sync

Edit the files in the repo. The other machines get the change with `git pull`.

`./sync.sh` does the full round: pull, show the machine-only lines of the home dotfiles, commit and push after one confirm.

Open zsh shells reload the config on their own, see `shared/zsh/CLAUDE.md`.

A running tmux needs a reload by hand:

```
tmux source-file ~/.tmux.conf
```

`prefix r` does the same, but it does not work in `tmux -CC` mode.

A running Rex needs a reload by hand too:

```
rex config reload
```

## Rex shortcuts

They work in panes with Claude Code or Codex.

- `Cmd+Shift+F` forks the conversation into a split on the right.
- `Ctrl+Shift+F`, then a key, forks it to another place: `h` `j` `k` `l` or an arrow for a split in that direction, `f` for the right, `t` for a new tab, `s` for a new Rex session.
- Text that you copied in that pane in the last 10 seconds goes into the input of the fork as a quote.
- `Cmd+Shift+'` pastes the clipboard into the input as a quote. It works only on macOS. In other panes it is a normal paste.

## tmux menu on SSH login

An interactive SSH login shows a menu of the tmux sessions:

- a number or the letter next to it attaches to that session. The first 10 sessions get `1`-`9`, `0` and the letters `q`-`p` from the row under them. The letters are easier to type on a phone.
- `n` starts a new session.
- `x`, Enter, Ctrl-C or Ctrl-D quits the menu and gives a normal shell.

Detach gives a normal shell prompt. Run `tm` to see the menu again.

The menu attaches with plain tmux. For the iTerm2 `-CC` mode, quit the menu and run `tmux -CC attach`.

The menu is on by default, and every machine gets it with `git pull`. On a machine that should not show it, put this line above the managed block in `~/.zshrc` before you pull:

```
DOTFILES_TMUX_MENU=0
```

Local terminals, tmux panes, IDE remote terminals, Emacs TRAMP (`TERM=dumb`), `scp`, `rsync` and `ssh host cmd` get no menu. mosh is not covered: the mosh shell runs on its own tty.

To skip the menu for one login, run `zsh -l` as the command: `ssh -t host 'zsh -l'`. Scripts that send commands to `ssh -tt` need the same: `ssh -tt host 'zsh -l' <<EOF`.

The menu runs at the end of `shared/zsh/shared.zshrc`, after the full config. The `tm` function is in `shared/zsh/tmux-menu.zsh`.
