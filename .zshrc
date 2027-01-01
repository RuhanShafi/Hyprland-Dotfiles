# What a new terminal opens with, arranged to fit the window without scrolling
START=~/.config/fastfetch/start.py
[[ -x $START ]] && $START || { fastfetch; gitfetch }
# If the window changes size before you have used it, it is drawn again to fit. Never after that.
if [[ -o interactive && -x $START ]]; then
  TRAPWINCH() {
    [[ -o zle && -z $BUFFER ]] && zle 2>/dev/null || return 0
    zle -I
    print -n '\e[H\e[2J\e[3J'
    $START
    print -n '\n\n' # zsh starts a two-line prompt again that much higher
    zle reset-prompt
  }
  autoload -Uz add-zsh-hook
  _start_used() { unfunction TRAPWINCH 2>/dev/null; add-zsh-hook -d preexec _start_used }
  add-zsh-hook preexec _start_used
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
source "${ZINIT_HOME}/zinit.zsh"

# Add in Powerlevel10k
zinit ice depth=1; zinit light romkatv/powerlevel10k

# Add in zsh plugins
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
#zinit light Aloxaf/fzf-tab

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

alias ls='ls --color=auto'
alias vim=nvim
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

export PATH=$PATH:/home/ruhanshafi/.spicetify
export GTK_THEME="catppuccin-mocha-mauve-standard+default:dark"

# ---- Eza (better ls) -----

alias ls="eza -a --icons=always"
alias mangal="mangal --icons nerd"
#alias ani-cli="ani-cli -v"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

export EDITOR=nvim
export VISUAL=nvim

export PATH=$PATH:/home/RuhanShafi/.spicetify

# Created by `pipx` on 2024-09-16 01:08:05
export PATH="$PATH:/home/ruhanshafi/.local/bin"

# bun completions
[ -s "/home/ruhanshafi/.bun/_bun" ] && source "/home/ruhanshafi/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export BAT_THEME="Catppuccin Mocha"

# ---- Full-screen apps reach the edge of the window -----
# nmtui and the like: no blue background
export NEWT_COLORS='root=white,default'
# These always paint their own background, so the terminal's margin takes that colour while they run.
framed() { local colour=$1; shift; printf '\e]11;%s\a' "$colour"; command "$@"; local code=$?; printf '\e]111\a'; return $code; }
smassh() { framed '#1e1e2e' smassh "$@"; }
anilist-tui() { framed '#000000' anilist-tui "$@"; }
