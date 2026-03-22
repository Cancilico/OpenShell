#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME_DIR="${RUNTIME_DIR:-/opt/cancilico-openshell/runtime}"
UPSTREAM_DIR="${UPSTREAM_DIR:-${RUNTIME_DIR}/upstream/OpenShell}"
UPSTREAM_VALUES_TEMPLATE="${ROOT_DIR}/gateway/values/external-host-phase3.values.yaml"
RENDERED_VALUES="${RUNTIME_DIR}/openshell-phase3.rendered.values.yaml"
NAMESPACE="${NAMESPACE:-openshell}"

if [ ! -x /opt/openshell/bin/openshell-sandbox ]; then
  printf 'missing supervisor binary at /opt/openshell/bin/openshell-sandbox\n' >&2
  printf 'install it first with scripts/install-supervisor-on-host.sh\n' >&2
  exit 1
fi

mkdir -p "${RUNTIME_DIR}" "${RUNTIME_DIR}/upstream"

"${ROOT_DIR}/scripts/install-helm.sh"

if [ ! -d "${UPSTREAM_DIR}/.git" ]; then
  git clone https://github.com/NVIDIA/OpenShell.git "${UPSTREAM_DIR}"
fi

OPEN_SHELL_REF="$(awk '/^    ref:/ {print $2; exit}' "${ROOT_DIR}/gateway/values/upstream-lock.yaml")"
git -C "${UPSTREAM_DIR}" fetch --all --tags
git -C "${UPSTREAM_DIR}" fetch origin --tags --force
git -C "${UPSTREAM_DIR}" checkout "${OPEN_SHELL_REF}"

SSH_HANDSHAKE_SECRET_FILE="${RUNTIME_DIR}/ssh-handshake-secret.txt"
if [ ! -f "${SSH_HANDSHAKE_SECRET_FILE}" ]; then
  openssl rand -hex 32 > "${SSH_HANDSHAKE_SECRET_FILE}"
fi
SSH_HANDSHAKE_SECRET="$(tr -d '\n' < "${SSH_HANDSHAKE_SECRET_FILE}")"

python3 - <<PY
from pathlib import Path
template = Path(${UPSTREAM_VALUES_TEMPLATE@Q}).read_text()
rendered = template.replace('CHANGE_ME', ${SSH_HANDSHAKE_SECRET@Q})
Path(${RENDERED_VALUES@Q}).write_text(rendered)
PY

kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install openshell "${UPSTREAM_DIR}/deploy/helm/openshell" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  -f "${RENDERED_VALUES}"

kubectl apply -f "${UPSTREAM_DIR}/deploy/kube/manifests/agent-sandbox.yaml"

kubectl rollout status statefulset/openshell -n "${NAMESPACE}" --timeout=300s
kubectl rollout status statefulset/agent-sandbox-controller -n agent-sandbox-system --timeout=300s
