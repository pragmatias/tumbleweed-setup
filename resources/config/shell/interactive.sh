# Réglages du shell interactif, communs à bash et zsh.
# Chaque outil est optionnel : sans lui, rien ne casse.

# --- Alias de base (conservés) ---
alias ll='ls -lh'
alias la='ls -A'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
alias rm='rm -i'
alias vi='nvim'
alias vim='nvim'
alias zyp='sudo zypper'
alias zypi='sudo zypper install'
alias zypu='sudo zypper dup'
alias zyps='zypper search'

# --- eza à la place de ls, s'il est installé ---
if command -v eza >/dev/null 2>&1; then
  alias ls='eza'
  alias ll='eza -lh --git'
  alias la='eza -a'
  alias lt='eza --tree --level=2'
fi

# --- Git : alias courts, voir aussi la fiche « aide git » ---
alias g='git'
alias gs='git status -sb'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gpl='git pull'
alias gd='git diff'
alias gds='git diff --staged'
alias gl='git log --graph --oneline --decorate -n 30'
alias gb='git branch'
alias gsw='git switch'
command -v lazygit >/dev/null 2>&1 && alias lg='lazygit'

# --- Conteneurs et Python ---
alias d='docker'
alias dc='docker-compose'
alias p='podman'
alias pc='podman-compose'

# --- Outils optionnels ---
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init "${SHELL_NAME:-bash}" 2>/dev/null)"
command -v bat >/dev/null 2>&1 && alias cat='bat --paging=never --style=plain'

# --- fzf : Ctrl-R, Ctrl-T, Alt-C (chargés par shell, voir bashrc / zshrc) ---
export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border --color=bg+:#313244,bg:#1E1E2E,fg:#CDD6F4,hl:#89B4FA,fg+:#CDD6F4,hl+:#89B4FA,info:#CBA6F7,prompt:#CBA6F7,pointer:#F5C2E7,marker:#A6E3A1,spinner:#F5E0DC,header:#94E2D5"
export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always {} 2>/dev/null || head -100 {}'"

# --- scw (Scaleway) : seulement si présent ---
if command -v scw >/dev/null 2>&1; then
  if [ -n "${BASH_VERSION:-}" ]; then
    eval "$(scw autocomplete script shell=bash 2>/dev/null)"
  elif [ -n "${ZSH_VERSION:-}" ]; then
    eval "$(scw autocomplete script shell=zsh 2>/dev/null)"
  fi
fi

