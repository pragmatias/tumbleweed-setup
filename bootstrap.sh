#!/usr/bin/env bash
# Bootstrap d'un poste openSUSE Tumbleweed fraîchement installé :
#   1. zypper dup (mise à jour complète)
#   2. installation de git / ansible / python
#   3. collections Ansible
#   4. exécution du playbook pour la machine choisie
#
# Usage : ./bootstrap.sh [thinkpad|desktop-pc|wsl-dev|tw-test] [--no-dup] [--no-run]
#   Sans hôte : sous WSL, tw-test si la distribution s'appelle tw-test, sinon wsl-dev ;
#   hors WSL, l'hôte est demandé.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOSTS=(thinkpad desktop-pc wsl-dev tw-test)
TARGET=""
DO_DUP=1
DO_RUN=1

for arg in "$@"; do
  case "$arg" in
    --no-dup) DO_DUP=0 ;;
    --no-run) DO_RUN=0 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    thinkpad|desktop-pc|wsl-dev|tw-test) TARGET="$arg" ;;
    *) echo "Argument inconnu : $arg" >&2; exit 1 ;;
  esac
done

if [[ -z "$TARGET" ]]; then
  if grep -qi microsoft /proc/version 2>/dev/null; then
    [[ "${WSL_DISTRO_NAME:-}" == "tw-test" ]] && TARGET="tw-test" || TARGET="wsl-dev"
  else
    echo "Machine cible :"
    select TARGET in "${HOSTS[@]}"; do [[ -n "$TARGET" ]] && break; done
  fi
fi
echo "==> Cible : $TARGET"

if [[ $EUID -eq 0 ]]; then SUDO=""; else SUDO="sudo"; fi

if ! command -v zypper >/dev/null; then
  echo "zypper introuvable : ce script cible openSUSE." >&2
  exit 1
fi

if [[ $DO_DUP -eq 1 ]]; then
  echo "==> zypper dup"
  $SUDO zypper --non-interactive refresh
  $SUDO zypper --non-interactive dup --no-recommends
  if [[ -f /boot/.needs-reboot || -n "$($SUDO zypper ps -s 2>/dev/null | grep -i 'kernel\|reboot' || true)" ]]; then
    echo "!! Un redémarrage est peut-être nécessaire (noyau mis à jour)."
    echo "   Relancez ensuite : ./bootstrap.sh $TARGET --no-dup"
  fi
fi

echo "==> Installation de git, ansible, python"
$SUDO zypper --non-interactive install --no-recommends git ansible python3 python3-pip

echo "==> Collections Ansible"
cd "$REPO_DIR/ansible"
# Le dépôt sous /mnt/<lecteur> (WSL) est world-writable : ansible.cfg serait ignoré
export ANSIBLE_CONFIG="$PWD/ansible.cfg"
# Le paquet openSUSE embarque généralement les collections : on ne les ajoute que si absentes
if ! ansible-doc -t module community.general.zypper >/dev/null 2>&1; then
  ansible-galaxy collection install -r requirements.yml
fi

if [[ $DO_RUN -eq 1 ]]; then
  echo "==> ansible-playbook site.yml -l $TARGET"
  ansible-playbook site.yml -l "$TARGET" --ask-become-pass
else
  echo "==> Prêt. Lancer : cd ansible && ANSIBLE_CONFIG=\$PWD/ansible.cfg ansible-playbook site.yml -l $TARGET --ask-become-pass"
fi
