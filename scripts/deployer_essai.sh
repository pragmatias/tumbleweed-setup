#!/usr/bin/env bash
# Déploie la nouvelle configuration dans la distribution WSL2 « tw-test ».
# À lancer PAR TOI, depuis tw-test (jamais depuis ta distribution courante) :
#   wsl.exe -d tw-test
#   bash /mnt/d/Git/Perso/tumbleweed-setup/.next/scripts/deployer_essai.sh
# Le mot de passe est demandé par sudo / Ansible (installation des paquets, shell de login).
# La config existante dans ~ est écrasée sans sauvegarde. ~/.ssh n'est pas touché.
set -euo pipefail

if [[ "${WSL_DISTRO_NAME:-}" != "tw-test" ]]; then
  echo "Refus : ce script ne tourne que dans la distribution WSL « tw-test »" >&2
  echo "(WSL_DISTRO_NAME = « ${WSL_DISTRO_NAME:-vide} »)." >&2
  exit 1
fi
if [[ $EUID -eq 0 ]]; then
  echo "Lance-le avec ton utilisateur normal, pas en root." >&2
  exit 1
fi

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE/../ansible"
# /mnt/d est world-writable : sans cette variable, ansible.cfg serait ignoré
export ANSIBLE_CONFIG="$PWD/ansible.cfg"

if ! command -v ansible-playbook >/dev/null; then
  echo "==> Installation d'Ansible (mot de passe demandé)"
  sudo zypper --non-interactive install --no-recommends ansible python3
fi

if ! ansible-doc -t module community.general.zypper >/dev/null 2>&1; then
  echo "==> Collections Ansible"
  ansible-galaxy collection install -r requirements.yml
fi

echo "==> Déploiement dans tw-test"
# Pas de tag « ssh » : ~/.ssh n'est ni lu ni modifié
ansible-playbook site.yml -l tw-test --tags packages,config,zsh,tmux,tools,ai --ask-become-pass

echo
echo "==> Terminé. Ferme puis rouvre le terminal : wsl.exe --terminate tw-test, puis wsl.exe -d tw-test"
