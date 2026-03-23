#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
LOCAL_PORT="${2:-18791}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

token="$(ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc 'for f in /root/.openclaw/openclaw.json /sandbox/.openclaw/openclaw.json; do if [ -f \"\$f\" ]; then jq -r \".gateway.auth.token // empty\" \"\$f\"; break; fi; done'" | tr -d '\r')"

if [ -n "${token}" ]; then
  printf 'http://127.0.0.1:%s/?token=%s\n' "${LOCAL_PORT}" "${token}"
else
  printf 'http://127.0.0.1:%s/\n' "${LOCAL_PORT}"
fi
