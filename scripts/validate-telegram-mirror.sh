#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
PROJECT_DIR="${2:-}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

if [ -n "${PROJECT_DIR}" ]; then
  project_key="$(basename "${PROJECT_DIR}")"
  session_name="opencode-telegram-mirror-${project_key//[^a-zA-Z0-9]/-}"
  log_file="/tmp/${session_name}.log"
else
  session_name="opencode-telegram-mirror"
  log_file="/tmp/opencode-telegram-mirror.log"
fi

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc '
    set -euo pipefail
    command -v opencode-telegram-mirror >/dev/null
    tmux list-sessions | grep ${session_name@Q} >/dev/null
    pgrep -af opencode-telegram-mirror >/dev/null
    test -f ${log_file@Q}
  '"

printf 'telegram mirror validation passed for %s\n' "${SANDBOX_NAME}"
