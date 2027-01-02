# dotfiles

## Layout

- `shared/<tool>/` holds the config for each tool. It is the same on every machine.
- `macos/` and `linux/` hold only OS-bound files. `install.sh` picks the right `zsh/zprofile` by `uname`.
- `install.sh` wires the home dotfiles to the repo files with a managed block, a git include and the nvim and rex symlinks. It also clones the tmux plugins into `~/.tmux/plugins`.
- `sync.sh` pulls, shows the machine-only lines, then commits and pushes after a confirm.
- zsh details and the auto-reload rules are in `shared/zsh/CLAUDE.md`.
- The tmux cheat sheet rules and its style are in `shared/tmux/CLAUDE.md`.
- The Rex cheat sheet rules are in `shared/rex/CLAUDE.md`.
- `shared/rex/` holds the Rex config. `agent_fork.lua` forks a Claude Code or Codex conversation. It starts `agent_fork/watch_copies.lua`, a background script that saves the time of each copy, because the config file gets no events. `agent_fork/paste_quote.lua` pastes the quote into the fork. `paste_as_quote.lua` is the quote shortcut. `new_named.lua` asks for a name before it opens a tab or a session. `file_browser.lua` opens the file browser in a floating pane. `current_dir.lua` finds the folder of the current pane. `recent_tabs.lua` lists the tabs of all sessions, last visited first. It starts `recent_tabs/watch_visits.lua`, a background script that saves each tab visit with `recent_tabs/history.lua`. `select_tab.lua` makes the app show a tab after a prompt. `resume_rules.lua` lists the programs that Rex starts again after a restart. The repo is public, so keep project names out of it.
- `tests/tmux-menu/` holds the tmux menu tests. They write their fixtures to `.tmp/`.
- `shared/tmux/resurrect-hooks.sh` runs on the resurrect hooks. `save` writes `claude --resume <id>` as the command of each Claude pane, so a restore brings the same session back. `restore` kills the shells that stand where the sidebar panes were and runs `cts on`. `tests/resurrect-hooks/` holds its tests.

## Rules

- A new setting goes to `shared/`. Put it in `macos/` or `linux/` only when it cannot work on the other OS.
- Never edit the home dotfiles (`~/.zshrc`, `~/.tmux.conf`, ...) directly. Change the repo file, or change `install.sh` and run it.
- `install.sh` and `sync.sh` touch files outside the repo. Ask the user before running them.
- Test `install.sh` against a fixture home inside the repo, never against the real `$HOME`:

```
rm -rf .tmp; mkdir -p .tmp/home .tmp/bin
env -u ZSH -u ZDOTDIR -u ZSH_CUSTOM -u XDG_CONFIG_HOME -u GIT_CONFIG_GLOBAL \
  HOME="$PWD/.tmp/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin" DOTFILES_SKIP_SYSTEM=1 ./install.sh
```

  `DOTFILES_SKIP_SYSTEM=1` skips package installs and `chsh`. `.tmp/` is gitignored. Fake binaries for the nvim cases go in `.tmp/bin`.
- Check a tmux config on a throwaway socket, never with a bare `tmux kill-server`:

```
S=.tmp/tmux.sock; mkdir -p .tmp/home
env -u XDG_CONFIG_HOME -u XDG_DATA_HOME HOME="$PWD/.tmp/home" tmux -S "$S" -f /dev/null start-server \; set -g exit-empty off
tmux -S "$S" source-file shared/tmux/tmux.conf; echo "rc=$?"
tmux -S "$S" kill-server; rm -f "$S"
```

- Start every test tmux server with the fixture `HOME` and without `XDG_CONFIG_HOME` and `XDG_DATA_HOME`. With the real home, tmux.conf loads the plugins from `~/.tmux/plugins`. When no other tmux server runs, continuum then restores the real sessions into the test server and saves the test sessions over the real ones. TPM and resurrect also read the two XDG variables, so they could reach the real plugins and saves too.

- After a change to a tmux key binding or to `tm`, update the cheat sheet and render the PDF. See `shared/tmux/CLAUDE.md`.

- After a change in `shared/rex/`, run `rex config check`, then `rex config reload`. After a change to a key binding, update the Rex cheat sheet too. The installed Rex can be older than its online docs, so check a method with `rex api describe <method>`.
- Lint scripts with `bash -n` and `shellcheck`, zsh files with `zsh -n`.
- After a change to `resurrect-hooks.sh`, run `tests/resurrect-hooks/test-save.sh` and `tests/resurrect-hooks/test-restore.sh`. They follow the tmux test rules below.
- After a change to the tmux menu, run `tests/tmux-menu/test-trigger.sh` and `tests/tmux-menu/test-menu.sh`. They use a throwaway tmux server under `.tmp/` and never touch the real one. New tmux tests must keep the same rules:
  - `mkdir -p .tmp` first. When the `TMUX_TMPDIR` dir is missing, tmux falls back to `/tmp` and the real server.
  - `env -u TMUX TMUX_TMPDIR="$PWD/.tmp"`, because `$TMUX` wins over `TMUX_TMPDIR`.
  - `SHELL=/bin/sh`, so the test panes do not load the real zsh config.
  - kill only with an explicit socket: `tmux -S ".tmp/tmux-$(id -u)/default" kill-server`. Never a bare `kill-server`.
