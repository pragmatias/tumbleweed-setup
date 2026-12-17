#!/usr/bin/env bash
# Retour arrière : remet la dernière sauvegarde de backup_dotfiles.sh dans ~.
# Usage : scripts/restore_dotfiles.sh [fichier.tar.gz]   (en utilisateur normal)
# Oh My Zsh, p10k et les anciens plugins nvim sont restés sur le disque : l'ancienne config refonctionne.
set -euo pipefail
dest="$HOME/.dotfiles-backup"
arc="${1:-$(ls -1t "$dest"/*.tar.gz 2>/dev/null | head -1 || true)}"
[[ -n "$arc" && -f "$arc" ]] || { echo "Aucune sauvegarde trouvée dans $dest" >&2; exit 1; }
echo "Restauration depuis : $arc"
echo "Cela ÉCRASE les fichiers correspondants de ~."
read -r -p "Continuer ? [o/N] " rep
[[ "$rep" == [oOyY]* ]] || { echo "Annulé."; exit 0; }
# Les nouveaux dossiers sont retirés d'abord pour ne pas mélanger ancien et nouveau
rm -rf "$HOME/.config/nvim" "$HOME/.config/kitty" "$HOME/.config/tmux"
tar xzf "$arc" -C "$HOME"
echo "Restauré."
echo "Si le shell de login a été changé en zsh et que tu veux bash : chsh -s /bin/bash"
echo "Puis ferme le terminal et rouvre-le."
