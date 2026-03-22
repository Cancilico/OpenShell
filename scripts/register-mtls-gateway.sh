#!/usr/bin/env bash
set -euo pipefail

GATEWAY_NAME="${GATEWAY_NAME:-cancilico-host}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
GATEWAY_ENDPOINT="${GATEWAY_ENDPOINT:-https://openshell-host.cancilico.dev:30051}"
CONFIG_ROOT="${XDG_CONFIG_HOME:-$HOME/.config}/openshell"
GATEWAY_DIR="${CONFIG_ROOT}/gateways/${GATEWAY_NAME}"
MTLS_DIR="${GATEWAY_DIR}/mtls"

mkdir -p "${MTLS_DIR}"

cat > "${GATEWAY_DIR}/metadata.json" <<EOF
{
  "name": "${GATEWAY_NAME}",
  "gateway_endpoint": "${GATEWAY_ENDPOINT}",
  "is_remote": true,
  "gateway_port": 30051,
  "remote_host": "${REMOTE_HOST}",
  "resolved_host": "${REMOTE_HOST#*@}",
  "auth_mode": "mtls"
}
EOF

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl -n openshell get secret openshell-client-tls -o jsonpath='{.data.ca\.crt}'" | base64 -d > "${MTLS_DIR}/ca.crt"
ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl -n openshell get secret openshell-client-tls -o jsonpath='{.data.tls\.crt}'" | base64 -d > "${MTLS_DIR}/tls.crt"
ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl -n openshell get secret openshell-client-tls -o jsonpath='{.data.tls\.key}'" | base64 -d > "${MTLS_DIR}/tls.key"

chmod 600 "${MTLS_DIR}/tls.key"
printf '%s\n' "${GATEWAY_NAME}" > "${CONFIG_ROOT}/active_gateway"

openshell status -g "${GATEWAY_NAME}" >/dev/null
printf 'registered mTLS gateway %s at %s\n' "${GATEWAY_NAME}" "${GATEWAY_ENDPOINT}"
