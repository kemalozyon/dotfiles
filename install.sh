#!/usr/bin/env bash
# Link these dotfiles into $HOME. Safe to re-run: links that are already right
# are left alone, and anything in the way is moved to ~/.dotfiles-backup/<time>/.
#
#   ./install.sh              link everything
#   ./install.sh --bootstrap  first install Homebrew packages, oh-my-zsh,
#                             powerlevel10k and the zsh plugins, then link
#
# If the private overlay repo is cloned (default ~/dotfiles-private, override
# with DOTFILES_PRIVATE=...), its install.sh is sourced at the end.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_PRIVATE="${DOTFILES_PRIVATE:-$HOME/dotfiles-private}"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# link SRC DEST: make DEST a symlink to SRC, backing up whatever was there.
link() {
  local src="$1" dest="$2"
  [ -e "$src" ] || { echo "  ! not in repo: $src" >&2; return 1; }
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    local rel="${dest#"$HOME"/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dest" "$BACKUP/$rel"
    echo "  backed up $dest"
  fi
  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  echo "  linked    $dest"
}

clone() {
  [ -d "$2" ] && return 0
  git clone --depth=1 "$1" "$2"
}

bootstrap() {
  echo "==> Bootstrap"
  if command -v brew >/dev/null 2>&1; then
    brew bundle --file="$DOTFILES/Brewfile" || echo "  ! some Brewfile entries failed; continuing"
  else
    echo "  ! Homebrew not found, skipping Brewfile (https://brew.sh)"
  fi
  clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
  clone https://github.com/romkatv/powerlevel10k.git "$HOME/powerlevel10k"
  local plugins="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"
  clone https://github.com/zsh-users/zsh-autosuggestions "$plugins/zsh-autosuggestions"
  clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$plugins/zsh-syntax-highlighting"
}

[ "${1:-}" = "--bootstrap" ] && bootstrap

echo "==> Shell"
link "$DOTFILES/zsh/.zshrc"    "$HOME/.zshrc"
link "$DOTFILES/zsh/.p10k.zsh" "$HOME/.p10k.zsh"
if [ ! -e "$HOME/.zshrc.local" ]; then
  (umask 077; printf '%s\n' \
    '# Machine-local settings and secrets. Sourced at the end of ~/.zshrc.' \
    '# NOT tracked in git. Example:' \
    '# export OPENAI_API_KEY="..."' > "$HOME/.zshrc.local")
  echo "  created   $HOME/.zshrc.local (empty template)"
fi

echo "==> Terminal and editor"
link "$DOTFILES/ghostty"                "$HOME/.config/ghostty"
link "$DOTFILES/nvim"                   "$HOME/.config/nvim"
link "$DOTFILES/starship/starship.toml" "$HOME/.config/starship.toml"
link "$DOTFILES/tmux/tmux.conf"         "$HOME/.tmux.conf"

echo "==> Git"
link "$DOTFILES/git/.gitconfig" "$HOME/.gitconfig"
link "$DOTFILES/git/ignore"     "$HOME/.config/git/ignore"

echo "==> Claude Code"
CLAUDE="$DOTFILES/claude"
for dir in "$HOME/.claude" "$HOME/.claude-personal"; do
  link "$CLAUDE/shared/statusline-command.sh" "$dir/statusline-command.sh"
  link "$CLAUDE/shared/rules/context7.md"     "$dir/rules/context7.md"
  for t in "$CLAUDE"/shared/themes/*.json; do
    link "$t" "$dir/themes/$(basename "$t")"
  done
done
link "$CLAUDE/default/settings.json" "$HOME/.claude/settings.json"
link "$CLAUDE/default/CLAUDE.md"     "$HOME/.claude/CLAUDE.md"
for a in "$CLAUDE"/default/agents/*.md; do
  link "$a" "$HOME/.claude/agents/$(basename "$a")"
done
for s in "$CLAUDE"/default/skills/*/; do
  s="${s%/}"
  link "$s" "$HOME/.claude/skills/$(basename "$s")"
done

if [ -f "$DOTFILES_PRIVATE/install.sh" ]; then
  echo "==> Private overlay ($DOTFILES_PRIVATE)"
  # shellcheck source=/dev/null
  source "$DOTFILES_PRIVATE/install.sh"
else
  echo "==> No private overlay at $DOTFILES_PRIVATE, using public defaults"
  link "$CLAUDE/personal/settings.json" "$HOME/.claude-personal/settings.json"
fi

echo "Done."
