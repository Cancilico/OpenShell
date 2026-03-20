#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

openshell sandbox list | grep -q "${SANDBOX_NAME}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && \
   kubectl wait --for=condition=Ready sandbox/${SANDBOX_NAME} -n openshell --timeout=300s >/dev/null && \
   kubectl exec -n openshell ${SANDBOX_NAME} -- sh -lc 'command -v opencode >/dev/null && command -v rg >/dev/null && command -v jq >/dev/null && ls -ld /sandbox/.opencode /sandbox/workspace >/dev/null && curl -sS -D - -o /tmp/opencode-http.out http://127.0.0.1:4096/ 2>/dev/null || true && test -s /tmp/opencode-http.out'"

printf 'opencode sandbox validation passed for %s\n' "${SANDBOX_NAME}"
