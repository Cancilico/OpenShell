#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REPO_URL="${2:?repo url required}"
PROJECT_DIR="${3:?project dir required}"
REPO_BRANCH="${4:-main}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
GITHUB_TOKEN="${GITHUB_TOKEN:-}"

if [ -n "${GITHUB_TOKEN}" ] && printf '%s' "${REPO_URL}" | grep -q '^https://github.com/'; then
  REPO_URL="https://x-access-token:${GITHUB_TOKEN}@${REPO_URL#https://}"
fi

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl exec -n openshell ${SANDBOX_NAME} -- bash -lc '
    set -euo pipefail
    mkdir -p "$(dirname "${PROJECT_DIR}")"
    if [ -d "${PROJECT_DIR}/.git" ]; then
      git -C "${PROJECT_DIR}" fetch --all --prune
      git -C "${PROJECT_DIR}" checkout "${REPO_BRANCH}"
      git -C "${PROJECT_DIR}" pull --ff-only origin "${REPO_BRANCH}"
    else
      rm -rf "${PROJECT_DIR}"
      git clone --branch "${REPO_BRANCH}" "${REPO_URL}" "${PROJECT_DIR}"
    fi
  '"
