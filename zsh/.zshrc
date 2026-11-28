# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
#if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
#  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
#fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(zsh-autosuggestions zsh-syntax-highlighting git)

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
# [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"

alias ls='lsd'
alias vim='nvim'

#tree
alias tree="tree -L 3 -a -I '.git' --charset X "
alias dtree="tree -L 3 -a -d -I '.git' --charset X "

alias c="clear"
alias e="exit"
alias cdml="cd ~/Coding/ML"
alias cdcode="cd ~/Coding"

export LD_LIBRARY_PATH=$HOME/bin/oracle/instantclient_19_3:$LD_LIBRARY_PATH
export PATH=$LD_LIBRARY_PATH:$PATH

[[ -r "$HOME/.local/bin/env" ]] && . "$HOME/.local/bin/env"
# export PATH="$HOME/miniconda3/bin:$PATH"  # commented out by conda initialize

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$("$HOME/miniconda3/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]; then
        . "$HOME/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="$HOME/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

export PATH=/Applications/Postgres.app/Contents/Versions/latest/bin:$PATH

# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"
alias pycolor='python $1 2>&1 | pygmentize -l pytb'
# Powerlevel10k owns the prompt. Starship remains installed but is not initialized.
[[ -r "$HOME/powerlevel10k/powerlevel10k.zsh-theme" ]] && source "$HOME/powerlevel10k/powerlevel10k.zsh-theme"
[[ -r "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"

# opencode
export PATH="$HOME/.opencode/bin:$PATH"


alias claude-personal='CLAUDE_CONFIG_DIR="$HOME/.claude-personal" claude'
alias claude-work='CLAUDE_CONFIG_DIR="$HOME/.claude-work" claude'
# eval "$(starship init zsh)"

# ── Starship transient prompt ────────────────────────────────────────────────
# Collapse the prompt of a line once it is accepted: hitting Enter redraws the
# three-line prompt as `directory >` with the clock on the right, so scrollback
# keeps one line per command instead of a whole prompt. WHAT the collapsed line
# looks like is configured in [profiles] in ~/.config/starship.toml; only the
# mechanism lives here, because starship's zsh init has no enable_transience
# (that exists for fish / powershell / cmd only).
#
# Why wrap zle-line-init with recursive-edit (the powerlevel10k pattern) rather
# than override accept-line: accept-line is the widget zsh-autosuggestions and
# zsh-syntax-highlighting hook, and replacing it would cut them out of the chain.
# oh-my-zsh's own zle-line-init (echoti smkx, keypad mode) is preserved below.
#
# To disable transience, comment out the final `zle -N zle-line-init` line.

if [[ ${widgets[zle-line-init]-} == user:* ]]; then
  _starship_prev_line_init=${widgets[zle-line-init]#user:}
fi

_starship_transient_line_init() {
  emulate -L zsh

  [[ -n ${_starship_prev_line_init-} ]] && $_starship_prev_line_init "$@"

  # Continuation lines (PROMPT2) are edited normally; only a fresh line collapses.
  [[ $CONTEXT == start ]] || return 0

  local -i ret
  while true; do
    zle .recursive-edit
    ret=$?
    # Ctrl-D with text in the buffer keeps editing instead of exiting the shell.
    [[ $ret == 0 && $KEYS == $'\4' ]] || break
    [[ -o ignore_eof ]] || exit 0
  done

  # Only failures carry a code into scrollback; after a success the plain profile
  # keeps history lines quiet. Note this status is the state BEFORE the line just
  # typed, which is exactly what the live prompt was already showing.
  local profile=transient
  [[ ${STARSHIP_CMD_STATUS:-0} == 0 ]] || profile=transient_err

  local saved_prompt=$PROMPT saved_rprompt=$RPROMPT

  # add_newline applies to profiles too, so this render arrives with a leading
  # newline -- which is wanted: it keeps the blank line above the collapsed
  # prompt. RPROMPT is emptied so the duration/status of the PREVIOUS command
  # does not get frozen into scrollback next to this one.
  PROMPT="$(starship prompt --profile $profile --terminal-width="$COLUMNS" \
    --status="${STARSHIP_CMD_STATUS:-0}" --jobs="${STARSHIP_JOBS_COUNT:-0}")"
  RPROMPT=""
  zle .reset-prompt
  PROMPT=$saved_prompt
  RPROMPT=$saved_rprompt

  if (( ret )); then
    zle .send-break
  else
    zle .accept-line
  fi
  return ret
}
# Disabled: use the same simple one-line prompt in live input and scrollback.
# zle -N zle-line-init _starship_transient_line_init

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
# End of LM Studio CLI section


# Hermes Agent command
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac


# Added by Antigravity CLI installer
export PATH="$HOME/.local/bin:$PATH"

fpath+=~/.zfunc; autoload -Uz compinit; compinit


export T3CODE_TELEMETRY_ENABLED=false
export DO_NOT_TRACK=1
export T3CODE_OTEL_SDK_DISABLED=1

# Machine-local settings and secrets (API keys etc.). Not tracked in git.
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
