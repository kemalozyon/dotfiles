# dotfiles

My macOS setup: zsh + powerlevel10k, Ghostty, tmux, Neovim, Starship, git, and Claude Code (three profiles).
Everything is symlinked from this repo into `$HOME`, so editing a config edits the repo.

| Path in repo | Linked to |
| --- | --- |
| `zsh/.zshrc`, `zsh/.p10k.zsh` | `~/.zshrc`, `~/.p10k.zsh` |
| `ghostty/` (config, wallpaper, cursor shader) | `~/.config/ghostty` |
| `nvim/` (lazy.nvim, Neovim 0.11+) | `~/.config/nvim` |
| `tmux/tmux.conf` (prefix Ctrl-a, Ctrl-h/j/k/l shared with nvim) | `~/.tmux.conf` |
| `starship/starship.toml` | `~/.config/starship.toml` (installed, not active: p10k owns the prompt) |
| `git/.gitconfig`, `git/ignore` | `~/.gitconfig`, `~/.config/git/ignore` |
| `claude/shared/` (status line, themes, rules) | `~/.claude`, `~/.claude-personal` |
| `claude/default/` (settings, CLAUDE.md, agents, skills) | `~/.claude` |
| `claude/personal/settings.json` | `~/.claude-personal/settings.json` (only without the private overlay) |
| `Brewfile` | packages, casks and Nerd Fonts for `brew bundle` |

A separate private repo, `dotfiles-private`, layers on top: git identity, the work Claude profile
and the full personal Claude settings. `install.sh` picks it up from `~/dotfiles-private` when it's there.

## New machine

```sh
xcode-select --install
# Homebrew: https://brew.sh
brew install gh git && gh auth login

git clone https://github.com/kemalozyon/dotfiles.git ~/dotfiles
gh repo clone kemalozyon/dotfiles-private ~/dotfiles-private   # optional, private

~/dotfiles/install.sh --bootstrap   # Brewfile, oh-my-zsh, p10k, zsh plugins, then links
```

Then put secrets (API keys) in `~/.zshrc.local`. `install.sh` creates it as an empty template,
and `.zshrc` sources it last. Without the private repo, set your git name and email in `~/.gitconfig.local`.

Re-running `install.sh` is safe. Anything it replaces goes to `~/.dotfiles-backup/<time>/`.

## Day to day

- Edit configs where they live (`~/.zshrc`, `~/.config/nvim/...`). The changes show up here.
- Before committing, run `scripts/check-secrets.sh` from the repo root.
- After changing personal Claude settings, run `~/dotfiles-private/sync-public.sh`. It refreshes
  `claude/personal/settings.json` here without the private `autoMode` block.
- If a tool replaces one of the symlinks with a regular file, copy that file over the repo version
  and run `install.sh` again.

## Not tracked here

- Secrets: `~/.zshrc.local`, mail configs (`.msmtprc`, `.muttrc`), `gh` auth.
- Claude Code runtime state: credentials, `.claude.json`, history, sessions, projects, caches, `settings.local.json`.
- Third-party Claude skills, reinstalled from their sources: `whiteboard-diagrams`
  (`git clone https://github.com/cneuralnetwork/diagrams.git ~/.claude-personal/skills/whiteboard-diagrams`),
  plus `find-skills`, `context7`, `find-docs` and `reverse-engineer-anything`, which their own CLIs install.
  Plugins listed under `enabledPlugins` are offered for install when Claude Code starts.
