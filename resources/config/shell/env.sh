# Variables et PATH communs à bash et zsh (POSIX : pas de syntaxe propre à un shell).

export EDITOR=nvim
export VISUAL=nvim
export TMUX_TMPDIR="${XDG_RUNTIME_DIR:-$HOME}"

# Sandbox aisbx (utilisée par aisbx-* et par nvim)
export AISBX_HOME="${AISBX_HOME:-$HOME/Work/Perso/Sandbox}"

# Ajoute un dossier au PATH seulement s'il existe et n'y est pas déjà
_path_add() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$1:$PATH" ;;
  esac
}
_path_add "$HOME/.local/bin"
_path_add "$HOME/Tools"
_path_add "$HOME/.bun/bin"
_path_add "$HOME/.opencode/bin"
_path_add "$HOME/.local/share/coursier/bin"
export PATH
unset -f _path_add
