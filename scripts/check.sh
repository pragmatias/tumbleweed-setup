#!/usr/bin/env bash
# Validation statique + test d'idempotence. Usage : scripts/check.sh [hote] [--run]
set -euo pipefail
cd "$(dirname "$0")/../ansible"
if [[ -n "${1:-}" && "${1:-}" != --* ]]; then HOST="$1"; elif [[ "${WSL_DISTRO_NAME:-}" == "tw-test" ]]; then HOST="tw-test"; else HOST="wsl-dev"; fi

ansible-galaxy collection install -r requirements.yml
export ANSIBLE_CONFIG="$PWD/ansible.cfg"  # dossier world-writable (/mnt/d) : cfg ignoré sinon
ansible-playbook site.yml --syntax-check
command -v ansible-lint >/dev/null && ansible-lint site.yml || echo "ansible-lint absent (ignoré)"
ansible-playbook site.yml -l "$HOST" --check --diff --ask-become-pass

if [[ "${2:-}" == "--run" ]]; then
  ansible-playbook site.yml -l "$HOST" --ask-become-pass
  echo "== 2e passage : changed doit valoir 0 =="
  ansible-playbook site.yml -l "$HOST" --ask-become-pass | tee /tmp/ansible-second-run.log
  grep -E 'changed=[1-9]' /tmp/ansible-second-run.log && { echo "Non idempotent"; exit 1; } || echo "Idempotent OK"
fi
