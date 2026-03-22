#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RUNTIME_DIR="${RUNTIME_DIR:-/opt/cancilico-openshell/runtime}"
UPSTREAM_DIR="${UPSTREAM_DIR:-${RUNTIME_DIR}/upstream/OpenShell}"
VALUES_TEMPLATE="${ROOT_DIR}/gateway/values/external-host-mtls.values.yaml"
RENDERED_VALUES="${RUNTIME_DIR}/openshell-mtls.rendered.values.yaml"
PKI_DIR="${RUNTIME_DIR}/pki"
NAMESPACE="${NAMESPACE:-openshell}"
SERVER_HOSTNAME="${SERVER_HOSTNAME:-openshell-host.cancilico.dev}"
SERVER_IP="${SERVER_IP:-116.203.158.110}"

if [ ! -x /opt/openshell/bin/openshell-sandbox ]; then
  printf 'missing supervisor binary at /opt/openshell/bin/openshell-sandbox\n' >&2
  exit 1
fi

mkdir -p "${RUNTIME_DIR}" "${RUNTIME_DIR}/upstream" "${PKI_DIR}"

"${ROOT_DIR}/scripts/install-helm.sh"

if [ ! -d "${UPSTREAM_DIR}/.git" ]; then
  git clone https://github.com/NVIDIA/OpenShell.git "${UPSTREAM_DIR}"
fi

OPEN_SHELL_REF="$(awk '/^    ref:/ {print $2; exit}' "${ROOT_DIR}/gateway/values/upstream-lock.yaml")"
git -C "${UPSTREAM_DIR}" fetch --all --tags || true
git -C "${UPSTREAM_DIR}" fetch origin --tags --force
git -C "${UPSTREAM_DIR}" checkout "${OPEN_SHELL_REF}"

SSH_HANDSHAKE_SECRET_FILE="${RUNTIME_DIR}/ssh-handshake-secret.txt"
if [ ! -f "${SSH_HANDSHAKE_SECRET_FILE}" ]; then
  openssl rand -hex 32 > "${SSH_HANDSHAKE_SECRET_FILE}"
fi
SSH_HANDSHAKE_SECRET="$(tr -d '\n' < "${SSH_HANDSHAKE_SECRET_FILE}")"

CA_KEY="${PKI_DIR}/ca.key"
CA_CRT="${PKI_DIR}/ca.crt"
CA_CFG="${PKI_DIR}/ca.cnf"
CLIENT_KEY="${PKI_DIR}/client.key"
CLIENT_CSR="${PKI_DIR}/client.csr"
CLIENT_CRT="${PKI_DIR}/client.crt"
CLIENT_EXT="${PKI_DIR}/client.ext"
SERVER_KEY="${PKI_DIR}/server.key"
SERVER_CSR="${PKI_DIR}/server.csr"
SERVER_CRT="${PKI_DIR}/server.crt"
SERVER_EXT="${PKI_DIR}/server.ext"

if [ ! -f "${CA_KEY}" ] || [ ! -f "${CA_CRT}" ] || ! openssl x509 -in "${CA_CRT}" -noout -text 2>/dev/null | grep -q 'CA:TRUE'; then
  cat > "${CA_CFG}" <<EOF
[req]
distinguished_name = dn
x509_extensions = v3_ca
prompt = no

[dn]
CN = Cancilico OpenShell CA

[v3_ca]
basicConstraints = critical,CA:true
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
EOF
  openssl genrsa -out "${CA_KEY}" 4096
  openssl req -x509 -new -nodes -key "${CA_KEY}" -sha256 -days 3650 \
    -config "${CA_CFG}" -extensions v3_ca -out "${CA_CRT}"
fi

if [ ! -f "${CLIENT_KEY}" ] || [ ! -f "${CLIENT_CRT}" ] || ! openssl x509 -in "${CLIENT_CRT}" -noout -text 2>/dev/null | grep -q 'TLS Web Client Authentication'; then
  openssl genrsa -out "${CLIENT_KEY}" 4096
  openssl req -new -key "${CLIENT_KEY}" -subj "/CN=openshell-client" -out "${CLIENT_CSR}"
  cat > "${CLIENT_EXT}" <<EOF
extendedKeyUsage=clientAuth
basicConstraints=CA:FALSE
keyUsage=digitalSignature,keyEncipherment
EOF
  openssl x509 -req -in "${CLIENT_CSR}" -CA "${CA_CRT}" -CAkey "${CA_KEY}" -CAcreateserial \
    -out "${CLIENT_CRT}" -days 3650 -sha256 -extfile "${CLIENT_EXT}"
fi

cat > "${SERVER_EXT}" <<EOF
subjectAltName=DNS:${SERVER_HOSTNAME},DNS:openshell, DNS:openshell.openshell.svc.cluster.local,IP:${SERVER_IP},IP:127.0.0.1
extendedKeyUsage=serverAuth
EOF

openssl genrsa -out "${SERVER_KEY}" 4096
openssl req -new -key "${SERVER_KEY}" -subj "/CN=${SERVER_HOSTNAME}" -out "${SERVER_CSR}"
openssl x509 -req -in "${SERVER_CSR}" -CA "${CA_CRT}" -CAkey "${CA_KEY}" -CAcreateserial \
  -out "${SERVER_CRT}" -days 3650 -sha256 -extfile "${SERVER_EXT}"

python3 - <<PY
from pathlib import Path
template = Path(${VALUES_TEMPLATE@Q}).read_text()
rendered = template.replace('CHANGE_ME', ${SSH_HANDSHAKE_SECRET@Q})
Path(${RENDERED_VALUES@Q}).write_text(rendered)
PY

kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret tls openshell-server-tls \
  --namespace "${NAMESPACE}" \
  --cert="${SERVER_CRT}" \
  --key="${SERVER_KEY}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic openshell-server-client-ca \
  --namespace "${NAMESPACE}" \
  --from-file=ca.crt="${CA_CRT}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic openshell-client-tls \
  --namespace "${NAMESPACE}" \
  --from-file=ca.crt="${CA_CRT}" \
  --from-file=tls.crt="${CLIENT_CRT}" \
  --from-file=tls.key="${CLIENT_KEY}" \
  --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install openshell "${UPSTREAM_DIR}/deploy/helm/openshell" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  -f "${RENDERED_VALUES}"

kubectl rollout restart statefulset/openshell -n "${NAMESPACE}" >/dev/null
kubectl rollout status statefulset/openshell -n "${NAMESPACE}" --timeout=300s
kubectl rollout status statefulset/agent-sandbox-controller -n agent-sandbox-system --timeout=300s

printf 'OpenShell gateway now runs with mTLS at https://%s:30051\n' "${SERVER_HOSTNAME}"
