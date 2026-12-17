#!/usr/bin/env bash
# Vérifie que chaque alias, commande et raccourci nvim cités dans les fiches existent.
# Usage : scripts/check_aide.sh [dossier des fiches]  (code 1 s'il manque quelque chose)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CFG="$ROOT/resources/config"
FICHES="${1:-$CFG/aide}"
bad=0

aliases="$(grep -hoE "alias [A-Za-z0-9_.-]+=" "$CFG/shell/interactive.sh" | sed 's/^alias //; s/=$//')"
nvimmaps="$(cat "$CFG"/nvim/lua/*.lua)"

for f in "$FICHES"/*.md; do
  name="$(basename "$f" .md)"
  while IFS= read -r line; do
    case "$line" in '#'*|'') continue ;; esac
    cmd="${line%% | *}"
    [ "$cmd" = "$line" ] && { echo "MALFORMÉ  $name : $line"; bad=1; continue; }
    first="${cmd%% *}"
    case "$first" in aisbx-*|wsl|z) continue ;; esac  # fournis hors dépôt : Sandbox, Windows, zoxide
    case "$cmd" in
      Espace\ *)
        keys="<Leader>$(echo "${cmd#Espace }" | tr -d ' ')"
        # l'IA est définie dans ia.lua ; on cherche la séquence telle quelle
        if ! grep -qF "'$keys'" <<<"$nvimmaps"; then echo "ABSENT    $name : $cmd (nvim : $keys)"; bad=1; fi ;;
      Ctrl-*|Alt-*|Échap*|Tab*|préfixe*|:*|'['*|g[a-z]|g[a-z][a-z]|[a-zA-Z]|K|'Ctrl'*|Espace) continue ;;
      *)
        if grep -qxF "$first" <<<"$aliases" || command -v "$first" >/dev/null 2>&1; then :; else
          echo "ABSENT    $name : $cmd ($first ni alias ni commande ici)"; bad=1
        fi ;;
    esac
  done < "$f"
done
[ "$bad" = 0 ] && echo "aide : toutes les entrées existent" || echo "aide : des entrées sont à vérifier (certains outils n'existent qu'après déploiement)"
exit "$bad"
