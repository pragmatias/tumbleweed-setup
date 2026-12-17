# Git : par situation
gs | état court : fichiers modifiés et branche | status voir modifications
gd | différences non préparées | diff voir changements
gds | différences préparées, avant de committer | diff staged préparé
ga <fichier> | préparer un fichier pour le commit | add préparer
ga -p | préparer morceau par morceau | add partiel choisir
gc -m "message" | committer ce qui est préparé | commit enregistrer
gc --amend | corriger le dernier commit ⚠ réécrit l'historique | modifier message dernier commit
gp | envoyer la branche sur le serveur | push envoyer
gpl | récupérer sans fusion surprise | pull récupérer
gl | historique en graphe | log historique
gb | lister les branches | branches
gsw <branche> | changer de branche | switch branche changer
gsw -c <branche> | créer et aller sur une nouvelle branche | nouvelle branche créer
lg | interface lazygit (tout en un écran) | lazygit visuel
git restore <fichier> | annuler les modifs d'un fichier ⚠ perte de travail | annuler fichier modifs
git restore --staged <fichier> | retirer du commit sans perdre | unstage défaire add
git reset --soft HEAD~1 | annuler le dernier commit, garder les changements | annuler commit
git reset --hard HEAD~1 | annuler le dernier commit et le travail ⚠ perte | supprimer commit dernier
git stash | mettre de côté le travail en cours | stash côté pause
git stash pop | reprendre le travail mis de côté | stash reprendre
git switch <branche> && git cherry-pick <sha> | récupérer un commit ailleurs, après erreur de branche | mauvaise branche commit déplacer
git merge <branche> | fusionner une branche dans la courante | merge fusion
git rebase <branche> | rejouer ses commits sur une base ⚠ réécrit l'historique | rebase
git diff --name-only --diff-filter=U | lister les fichiers en conflit | conflit liste
git add <fichier> && git commit | après avoir résolu un conflit | conflit résoudre terminé
git merge --abort | abandonner une fusion en cours | conflit annuler abandon
git reflog | retrouver un commit perdu | perdu retrouver reflog
git log -p <fichier> | historique des changements d'un fichier | historique fichier
git blame <fichier> | qui a écrit chaque ligne | auteur ligne blame
git remote -v | voir les serveurs distants | remote origin
git clean -fd | supprimer les fichiers non suivis ⚠ efface | nettoyer untracked
git branch -d <branche> | supprimer une branche fusionnée | supprimer branche
