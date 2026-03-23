#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
PRIMARY_WORKDIR="${2:?primary workdir required}"

./scripts/validate-opencode-sandbox.sh "${SANDBOX_NAME}"
./scripts/validate-openclaw-sandbox.sh "${SANDBOX_NAME}"
./scripts/validate-desktop-attach.sh "${SANDBOX_NAME}" "${PRIMARY_WORKDIR}"

ssh -i "${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}" "${REMOTE_HOST:-root@116.203.158.110}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'test -d /sandbox/workspace/cvision_superrepo && curl -sS http://127.0.0.1:4096/ >/dev/null'"

printf 'developer sandbox validation passed for %s\n' "${SANDBOX_NAME}"
