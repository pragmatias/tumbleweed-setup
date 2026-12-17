# Guide d'essai de la nouvelle config (dans `tw-test`)

Tu ne peux rien casser sur ta machine en restant dans `~/essai`. Pour chaque point : tape, regarde, coche **OK** ou **gênant** (et note pourquoi).

## 0. Comment sortir de tout
| Où tu es | Pour sortir |
|---|---|
| nvim | `Échap` puis `:qa!` (quitte sans enregistrer) |
| lazygit | `q` |
| tmux | `Ctrl-B` puis `d` (détacher), ou `exit` dans chaque panneau |
| Un programme qui tourne | `Ctrl-C` |
| Le terminal | `exit` |
| Tout bloqué | depuis Windows : `wsl.exe --terminate tw-test` (jamais `--shutdown`) |

## 1. Entrer et sortir
1. [ ] `wsl.exe -d tw-test` → l'invite affiche le nom `tw-test` / `Bishop`.
2. [ ] `exit` te ramène à Windows.

## 2. Terminal (fais-le dans zsh, puis dans bash en tapant `bash`)
3. [ ] Ouverture rapide (moins d'une seconde, idéalement instantanée).
4. [ ] `ll`, `..`, `l` : listes lisibles avec icônes.
5. [ ] `cd ~/essai`, `cd /tmp`, puis `z essai` revient dans `~/essai`.
6. [ ] `Ctrl-R` : recherche dans l'historique.
7. [ ] `Ctrl-T` : choisir un fichier ; `Alt-C` : choisir un dossier.
8. [ ] `Tab` complète commandes et fichiers.
9. [ ] Dans `~/essai/git/projet` (voir §7), la branche s'affiche à l'invite.
10. [ ] Mode vi : `Échap` puis `k` rappelle la commande précédente ; `i` revient à la saisie ; `Ctrl-A`/`Ctrl-E` marchent.

## 3. nvim, les bases (`cd ~/essai && nvim exemple.md`)
11. [ ] Modifier le texte (`i`), `Échap`, enregistrer `:w`, quitter `:q`.
12. [ ] Annuler `u`, refaire `Ctrl-R`.
13. [ ] Copier une ligne `yy` dans nvim, coller dans Windows avec Ctrl-V, et l'inverse.
14. [ ] La souris clique et défile.

## 4. nvim, au quotidien
15. [ ] `Espace` seul : un panneau liste les touches.
16. [ ] `Espace e` : explorateur de fichiers.
17. [ ] `Espace f f` : chercher un fichier ; `Espace f g` : chercher du texte.
18. [ ] `Espace b n` / `b p` / `b d` : changer de fichier / fermer.
19. [ ] Commenter une ligne (`gcc`).

## 5. nvim, le code
20. [ ] `nvim exemple.py` : la couleur syntaxique est là, **aucun message d'erreur** au démarrage (`:messages`).
21. [ ] L'erreur volontaire est signalée ; `[d` / `]d` s'y rendent ; `Espace x d` la liste.
22. [ ] Taper `moy` + complétion native (`Ctrl-N`) propose `moyenne`.
23. [ ] `gd` sur `moyenne` va à la définition ; `K` affiche l'aide.
24. [ ] `Espace l r` renomme une variable ; `Espace l f` formate.
25. [ ] `exemple.sh`, `exemple.yaml`, `exemple.tf`, `exemple.ts` : coloration, et problème signalé dans `.sh` et `.ts`.
26. [ ] `exemple.sql` : coloration seulement.
27. [ ] Point d'arrêt Python : `Espace d b` sur une ligne, `Espace d c` lance ; `Espace d q` ferme.
28. [ ] `Exemple.scala` : Metals démarre (peut être long la première fois).

## 6. L'aide
29. [ ] `aide` puis taper « annuler commit » : trouve la bonne entrée.
30. [ ] `aide git`, `aide nvim` : fiches ciblées.
31. [ ] `aide tar` : exemples tldr.
32. [ ] `Alt-A` : la commande choisie s'écrit sur la ligne, **sans s'exécuter**.
33. [ ] `aide -a` ouvre `perso.md` ; ajoute une ligne `ma commande | ce qu'elle fait | mots`, retrouve-la avec `aide`.
34. [ ] `aide -t` : un conseil.
35. [ ] Dans nvim : `Espace ?` et `Espace f k`.

## 7. Git (`bash ~/essai/creer_depot_git.sh`, puis `cd ~/essai/git/projet`)
36. [ ] Modifier `notes.txt`, `gs`, `gd` : différence colorée (delta).
37. [ ] `lg` : lazygit s'ouvre ; préparer, committer, pousser (`?` pour l'aide).
38. [ ] Même chose avec `ga`, `gc -m "..."`, `gp`.
39. [ ] `gl` : historique en graphe ; `gsw` change de branche.
40. [ ] Annuler le dernier commit (cherche avec `aide`).
41. [ ] `git merge conflit` : conflit ; le résoudre (dans nvim ou lazygit).
42. [ ] Dans nvim : `Espace g g` ouvre lazygit ; `]c` / `[c`, `Espace g p`, `Espace g r`.

## 8. Claude Code et opencode
43. [ ] `claude` puis `opencode` : connexion une fois (rien n'est copié depuis ta machine).
44. [ ] Dans nvim : `Espace i c` ouvre Claude Code, `Espace i o` opencode, `Espace i i` masque/affiche.
45. [ ] Sélectionner une fonction, `Espace i e` : le texte arrive dans la saisie, **sans partir**.
46. [ ] `Espace i d` envoie les erreurs ; `Espace i p` propose des demandes prêtes.
47. [ ] Faire modifier `exemple.py` par l'outil : le fichier se recharge dans nvim ; `Espace g r` annule un bloc.
> `Espace i s` (Claude dans la sandbox) n'existe pas dans cette version.

## 9. tmux et kitty
48. [ ] `tmux`, puis `_` et `-` après le préfixe (`Ctrl-B` ou `Alt-B`) divisent ; le nouveau panneau s'ouvre dans le même dossier.
49. [ ] `Ctrl-h/j/k/l` passe d'un panneau tmux à nvim et inversement.
50. [ ] Copier avec `v` puis `y` ; coller dans Windows.
51. [ ] `préfixe d` détache, `tmux a` revient ; `préfixe r` recharge la config.
52. [ ] Sauvegarde : `préfixe Ctrl-S`, fermer tmux, `tmux`, `préfixe Ctrl-R` restaure.
53. [ ] `kitty` (si WSLg l'ouvre) sans avertissement ; icônes correctes (police à vérifier).

## 10. Tes habitudes
54. [ ] `git`, `podman`, `uv`, `nvim` : tes usages habituels, sans surprise.
55. [ ] Session libre : note tout ce qui gêne ou manque.
