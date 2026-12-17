#!/usr/bin/env bash
# Crée un dépôt d'essai et un « faux serveur » local, tout dans ~/essai/git.
set -euo pipefail
base="$HOME/essai/git"
rm -rf "$base"; mkdir -p "$base"; cd "$base"
git init -q --bare serveur.git
git clone -q serveur.git projet 2>/dev/null
cd projet
git config user.name "Essai"; git config user.email "essai@example.invalid"
printf 'ligne 1\nligne 2\nligne 3\n' > notes.txt
git add notes.txt; git commit -q -m "premier commit"
git push -q -u origin HEAD
# Branche préparée pour un conflit : même ligne modifiée des deux côtés
git switch -q -c conflit
sed -i '2s/.*/ligne 2 (branche conflit)/' notes.txt
git commit -qam "modif sur la branche conflit"
git switch -q -
sed -i '2s/.*/ligne 2 (branche principale)/' notes.txt
git commit -qam "modif sur la branche principale"
git push -q
echo "Dépôt prêt : cd ~/essai/git/projet   (puis : git merge conflit  → conflit à résoudre)"
