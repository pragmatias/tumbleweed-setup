# dotfile_ansible

Installation d'un poste de travail openSUSE Tumbleweed avec Ansible, par profil.

| Machine | Hôte (inventaire) | Groupe | Rôles |
|---|---|---|---|
| ThinkPad | `thinkpad` | `laptop` | base, dev, desktop, kde |
| PC fixe | `desktop-pc` | `desktop` | base, dev, desktop, kde, gaming |
| WSL2 openSUSE | `wsl-dev` | `wsl` | base, dev |
| WSL2 d'essai | `tw-test` | `wsl` | base, dev (distribution `tw-test` uniquement) |

Les profils sont pilotés par `ansible/group_vars/<groupe>.yml` (`enable_hardware`, `enable_dev`, `enable_desktop`, `enable_kde`, `enable_gaming`).
Variables spécifiques à une machine : `gpu_vendor`, `container_engine`, `*_packages_extra`, `kde_deploy_panel`.

## Démarrage depuis une installation openSUSE de base

```
sudo zypper install git
git clone <ce dépôt> && cd dotfile_ansible
./bootstrap.sh [thinkpad|desktop-pc|wsl-dev|tw-test] [--no-dup] [--no-run]
```

`bootstrap.sh` fait `zypper dup`, installe git/ansible/python, les collections Ansible, puis lance le playbook.
Si le noyau a été mis à jour, redémarrer puis relancer avec `--no-dup`.
Sous WSL, `tw-test` est choisi si la distribution s'appelle ainsi, sinon `wsl-dev`. `--no-run` s'arrête avant le playbook.

> Si le dépôt est sur `/mnt/<lecteur>` (WSL), le dossier est « world-writable » et Ansible **ignore `ansible.cfg`** :
> `export ANSIBLE_CONFIG=$PWD/ansible.cfg` (ou cloner le dépôt dans `~`).

## Utilisation

```
cd ansible
ansible-playbook site.yml -l wsl-dev    --ask-become-pass
ansible-playbook site.yml -l thinkpad   --ask-become-pass
ansible-playbook site.yml -l desktop-pc --ask-become-pass
```

- Simulation : `--check --diff`
- Un seul rôle / une partie : `--tags dev`, `--tags fonts`, `--tags zsh`, `--tags kde_config`...
- Mise à jour complète du système (non jouée par défaut) : `--tags upgrade`
- Tags : base, repos, packages, admin (tâches avec droits root), hardware, wsl, fonts, dev, config, zsh, tmux, ssh, tools, ai, desktop, codecs, flatpak, kde, kde_config, gaming
- Contrôle qualité + idempotence : `scripts/check.sh wsl-dev [--run]` (le 2e passage doit afficher `changed=0`)

**SSH** : rien n'est versionné. Copiez manuellement clés et `config` dans `~/.ssh` depuis votre source sûre, puis relancez `--tags ssh` : `~/.ssh` passe en 0700 et les clés privées (`id_*`, `key*`) en 0600.

## WSL2

- `/etc/wsl.conf` : `systemd=true` est positionné par le rôle base ; relancer ensuite la distribution avec `wsl --terminate <distribution>`. Éviter `wsl --shutdown` : il coupe toutes les distributions.
- **Essai** : `scripts/deployer_essai.sh`, à lancer dans la distribution `tw-test`, déploie la config (sans sauvegarde, `~/.ssh` intact). Un garde-fou de `site.yml` refuse `-l tw-test` hors de `tw-test` et inversement.
- Pas de paquets matériel, polices, KDE ni dépôts GUI sur WSL.

## Post-install manuel restant

1. Firefox mode compact : `about:config` → `browser.compactmode.show = true`, puis *Personnaliser > Densité > Compact*.
2. ProtonMail Bridge : https://proton.me/support/install-bridge-linux-rpm-file
3. `~/Tools/cs setup` pour Coursier.
4. Se connecter une fois à Claude Code et opencode (aucun identifiant n'est versionné).
5. Syncthing, codecs propriétaires : `sudo zypper up --allow-vendor-change` si besoin.

## Configuration du terminal

- Shells : `~/.bashrc` et `~/.zshrc` chargent `~/.config/shell/env.sh` et `interactive.sh` (alias, fzf, zoxide, starship). zsh sans framework (2 plugins).
- `aide` : fiches dans `~/.config/aide/`, `aide -a` ouvre `perso.md` (jamais écrasé).
- nvim : `vim.pack`, 13 plugins, Claude Code / opencode via sidekick (`Espace i`).
- Les tâches qui n'ont pas besoin de root n'utilisent pas `become` ; `--skip-tags admin` les ignore.

## Scripts

### `save_config.sh` : remonter l'état d'une machine dans le projet

```bash
./save_config.sh [thinkpad|desktop-pc|wsl-dev|tw-test] [--apply] [-i] [--no-files] [--no-packages] [--no-kde]
```

L'hôte est détecté automatiquement sur WSL ; sinon, passez-le en argument.

- **Fichiers de config** : `.bashrc`, `.zshrc`, `.inputrc`, shell/, starship, git, lazygit, fiches `aide` (dont `perso.md`), tmux, nvim et kitty sont copiés vers `resources/config/` seulement s'ils diffèrent. Ces fichiers sont communs à toutes les machines : relisez `git diff` avant de committer.
- **Panel Plasma** : hors WSL, il est sauvegardé par hôte dans `resources/config/plasma/<hôte>.appletsrc`. Le rôle `kde` l'utilise en priorité, avec `plasma.appletsrc` en repli, quand `kde_deploy_panel: true`.
- **Paquets** (rapport par défaut) :
  - Le rapport compare les paquets installés manuellement (zypper), les flatpaks et les dépôts avec ceux que déclarent les rôles actifs de l'hôte.
  - Il liste les éléments en trop et les éléments absents. Les motifs de `resources/packages_ignore.txt` sont ignorés (noyau, patterns, firmware…).
  - Les paquets attendus mais non installés sont listés avec la variable qui les déclare. Le rapport distingue ceux que le playbook pourra installer de ceux qui sont **introuvables dans les dépôts actifs** (renommés ou supprimés : le playbook échouera). Les flatpaks absents sont vérifiés de la même façon sur les remotes.
  - Les paquets déclarés dans un rôle inactif sur l'hôte sont signalés à part et jamais capturés.
  - `--apply` écrit les éléments en trop dans `ansible/host_vars/<hôte>/packages.yml` (`host_packages_extra`, `host_flatpak_extra`, `host_repos_extra`), et le playbook les installe ensuite. Pour qu'un paquet serve à toutes les machines, déplacez-le dans les `defaults` d'un rôle.
  - `-i` / `--interactive` : passage interactif qui met à jour les profils. Pour chaque paquet non déclaré, choix entre `b`ase, `h`ardware, `d`esktop, de`v`, `k`de, `g`aming (ajout trié dans la liste des `defaults` du rôle), `o` cet hôte (`host_vars/<hôte>/packages.yml`), `i`gnorer (`packages_ignore.txt`) ou `s`kip ; `q` quitte. Une suggestion est proposée par défaut. Les paquets déclarés mais désinstallés (en priorité les introuvables) peuvent être retirés de leur profil (`r`). Les flatpaks vont dans `desktop` ou l'hôte. `--apply` est implicite.
- **KDE** : les valeurs des clés suivies (défauts dans `ansible/roles/kde/defaults/main/config.yml`) sont relues via `kreadconfig6` et écrites par machine dans `ansible/host_vars/<hôte>/kde.yml` (créé au premier écart, il surcharge les défauts). Les clés absentes de la machine sont signalées et laissées telles quelles.

Prérequis : `python3-PyYAML` (déjà installé avec ansible) et `rsync`.

### `scripts/check.sh`

Ce script lance la vérification de syntaxe, ansible-lint et un `--check --diff`. Avec `--run`, il fait deux runs et vérifie l'idempotence (`changed=0` au 2e).
