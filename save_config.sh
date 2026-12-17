#!/usr/bin/env bash
# Sauvegarde la configuration de la machine courante dans le projet.
#
# Usage : ./save_config.sh [thinkpad|desktop-pc|wsl-dev|tw-test] [options]
#   --apply        écrit les paquets/flatpaks/dépôts non déclarés dans
#                  ansible/host_vars/<hôte>/packages.yml (sinon : rapport seul)
#   -i, --interactive  classe chaque paquet non déclaré dans un profil (defaults des
#                  rôles), ignore-list ou hôte, et propose de retirer les paquets désinstallés
#   --no-files     ne copie pas les fichiers de config (dotfiles, nvim, kitty, tmux, panel KDE)
#   --no-packages  pas d'analyse des paquets
#   --no-kde       ne relit pas les clés KDE suivies
#
# Sans hôte : sous WSL, tw-test si la distribution s'appelle tw-test, sinon wsl-dev.
# Relire ensuite les changements avec « git diff » avant de commiter.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$REPO/resources/config"
HOSTS=(thinkpad desktop-pc wsl-dev tw-test)
TARGET=""
INTERACTIVE=0 APPLY=0 DO_FILES=1 DO_PKG=1 DO_KDE=1

for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    -i|--interactive) INTERACTIVE=1 ;;
    --no-files) DO_FILES=0 ;;
    --no-packages) DO_PKG=0 ;;
    --no-kde) DO_KDE=0 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    thinkpad|desktop-pc|wsl-dev|tw-test) TARGET="$arg" ;;
    *) echo "Argument inconnu : $arg" >&2; exit 1 ;;
  esac
done

if [[ -z "$TARGET" ]]; then
  if grep -qi microsoft /proc/version 2>/dev/null; then
    [[ "${WSL_DISTRO_NAME:-}" == "tw-test" ]] && TARGET="tw-test" || TARGET="wsl-dev"
  else
    echo "Machine source :"
    select TARGET in "${HOSTS[@]}"; do [[ -n "$TARGET" ]] && break; done
  fi
fi
echo "==> Source : $TARGET"

# Copie un fichier s'il existe et diffère
save_file() {
  local src="$1" dst="$2"
  if [[ ! -f "$src" ]]; then echo "  . absent : ${src/#$HOME/\~} (ignoré)"; return; fi
  mkdir -p "$(dirname "$dst")"
  cmp -s "$src" "$dst" && return
  cp "$src" "$dst"
  echo "  + ${dst#$REPO/}"
}

# Synchronise un dossier (suppressions comprises) ; arguments suivants = options rsync
save_dir() {
  local src="$1" dst="$2"; shift 2
  if [[ ! -d "$src" ]]; then echo "  . absent : ${src/#$HOME/\~} (ignoré)"; return; fi
  mkdir -p "$dst"
  if command -v rsync >/dev/null; then
    rsync -a --delete --itemize-changes "$@" "$src/" "$dst/" | sed "s|^|  ${dst#$REPO/}: |"
  else
    rm -rf "$dst" && cp -a "$src" "$dst"
    echo "  + ${dst#$REPO/} (copie complète, rsync absent)"
  fi
}

save_files() {
  echo "==> Fichiers de configuration"
  save_file "$HOME/.bashrc"   "$CONF/root/bashrc"
  save_file "$HOME/.zshrc"    "$CONF/root/zshrc"
  save_file "$HOME/.inputrc"  "$CONF/root/inputrc"
  save_file "$HOME/.config/shell/env.sh"         "$CONF/shell/env.sh"
  save_file "$HOME/.config/shell/interactive.sh" "$CONF/shell/interactive.sh"
  save_file "$HOME/.config/starship.toml"        "$CONF/starship.toml"
  save_file "$HOME/.config/git/config"           "$CONF/git/config"
  save_file "$HOME/.config/lazygit/config.yml"   "$CONF/lazygit/config.yml"
  save_file "$HOME/.local/bin/aide"              "$CONF/aide/aide"
  # Fiches d'aide, perso.md compris (tes astuces) ; perso.md.dist reste le modèle
  for f in "$HOME"/.config/aide/*.md; do
    [[ -f "$f" ]] && save_file "$f" "$CONF/aide/$(basename "$f")"
  done
  save_file "$HOME/.config/tmux/tmux.conf" "$CONF/tmux/tmux.conf"
  save_dir  "$HOME/.config/nvim"  "$CONF/nvim"
  save_dir  "$HOME/.config/kitty" "$CONF/kitty"
  if [[ "$TARGET" != "wsl-dev" && "$TARGET" != "tw-test" ]]; then
    # Panel Plasma : spécifique à chaque machine
    save_file "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" "$CONF/plasma/$TARGET.appletsrc"
  fi
}

(( DO_FILES )) && save_files

if (( DO_PKG || DO_KDE )); then
  args=("$TARGET")
  (( APPLY )) && args+=(--apply)
  (( INTERACTIVE )) && args+=(--interactive)
  (( DO_PKG )) || args+=(--no-packages)
  (( DO_KDE )) || args+=(--no-kde)
  python3 "$REPO/scripts/save_state.py" "${args[@]}"
fi

echo
echo "==> Changements dans le dépôt"
git -C "$REPO" status --short -- resources ansible/host_vars ansible/roles/kde/defaults || true
echo "Relire avec : git -C \"$REPO\" diff"
