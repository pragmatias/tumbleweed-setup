#!/usr/bin/env bash
# Sauvegarde les fichiers de config actuels de ~ AVANT la bascule (phase E).
# À lancer par toi, en utilisateur normal : scripts/backup_dotfiles.sh
# Crée ~/.dotfiles-backup/<date>.tar.gz ; ~/.ssh n'est jamais inclus.
set -euo pipefail
dest="$HOME/.dotfiles-backup"
mkdir -p "$dest"
out="$dest/$(date +%Y%m%d-%H%M%S).tar.gz"
cd "$HOME"
items=()
for f in .bashrc .zshrc .alias .p10k.zsh .inputrc .profile .gitconfig \
         .config/nvim .config/tmux .config/kitty .config/starship.toml \
         .config/git .config/lazygit .config/shell .config/aide .local/bin/aide; do
  [[ -e "$f" ]] && items+=("$f")
done
tar czf "$out" "${items[@]}"
echo "Sauvegarde : $out"
tar tzf "$out" | wc -l | sed 's/^/  entrées : /'
echo "Restaurer : scripts/restore_dotfiles.sh"
