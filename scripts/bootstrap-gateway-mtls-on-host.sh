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
OPENBAO_CLIENT_CA_FILE="${OPENBAO_CLIENT_CA_FILE:-${PKI_DIR}/openshell-client-auth-ca.crt}"
OPENBAO_ADDR="${OPENBAO_ADDR:-}"
OPENBAO_TOKEN="${OPENBAO_TOKEN:-}"
OPENBAO_TOKEN_FILE="${OPENBAO_TOKEN_FILE:-}"
RUNTIME_CLIENT_CERT_FILE="${RUNTIME_CLIENT_CERT_FILE:-${PKI_DIR}/runtime-client.crt}"
RUNTIME_CLIENT_KEY_FILE="${RUNTIME_CLIENT_KEY_FILE:-${PKI_DIR}/runtime-client.key}"
RUNTIME_CLIENT_CN="${RUNTIME_CLIENT_CN:-sandbox.openshell-runtime.cancilico.dev}"
RUNTIME_CLIENT_URI_SAN="${RUNTIME_CLIENT_URI_SAN:-spiffe://cancilico.dev/openshell/runtime/host/${SERVER_HOSTNAME}}"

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

CA_KEY="${PKI_DIR}/server-ca.key"
CA_CRT="${PKI_DIR}/server-ca.crt"
CA_CFG="${PKI_DIR}/server-ca.cnf"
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

if [ ! -s "${OPENBAO_CLIENT_CA_FILE}" ]; then
  if [ -n "${OPENBAO_ADDR}" ]; then
    if [ -z "${OPENBAO_TOKEN}" ] && [ -n "${OPENBAO_TOKEN_FILE}" ] && [ -f "${OPENBAO_TOKEN_FILE}" ]; then
      OPENBAO_TOKEN="$(tr -d '\n' < "${OPENBAO_TOKEN_FILE}")"
    fi
    if [ -z "${OPENBAO_TOKEN}" ]; then
      printf 'missing OPENBAO_TOKEN or OPENBAO_TOKEN_FILE for OPENBAO_ADDR=%s\n' "${OPENBAO_ADDR}" >&2
      exit 1
    fi
    curl -fsS -H "X-Vault-Token: ${OPENBAO_TOKEN}" \
      "${OPENBAO_ADDR%/}/v1/pki/ca/pem" > "${OPENBAO_CLIENT_CA_FILE}"
  else
    printf 'missing OpenBao client CA. Set OPENBAO_CLIENT_CA_FILE or provide OPENBAO_ADDR plus token.\n' >&2
    exit 1
  fi
fi

if [ ! -s "${RUNTIME_CLIENT_CERT_FILE}" ] || [ ! -s "${RUNTIME_CLIENT_KEY_FILE}" ]; then
  if [ -z "${OPENBAO_ADDR}" ]; then
    printf 'missing OpenBao runtime client cert. Set RUNTIME_CLIENT_CERT_FILE and RUNTIME_CLIENT_KEY_FILE or provide OPENBAO_ADDR plus token.\n' >&2
    exit 1
  fi
  if [ -z "${OPENBAO_TOKEN}" ] && [ -n "${OPENBAO_TOKEN_FILE}" ] && [ -f "${OPENBAO_TOKEN_FILE}" ]; then
    OPENBAO_TOKEN="$(tr -d '\n' < "${OPENBAO_TOKEN_FILE}")"
  fi
  if [ -z "${OPENBAO_TOKEN}" ]; then
    printf 'missing OPENBAO_TOKEN or OPENBAO_TOKEN_FILE for runtime client issuance\n' >&2
    exit 1
  fi
  ISSUE_RESPONSE_FILE="${PKI_DIR}/runtime-client-issue.json"
  curl -fsS -H "X-Vault-Token: ${OPENBAO_TOKEN}" -H "Content-Type: application/json" -X POST --data "{\"common_name\":\"${RUNTIME_CLIENT_CN}\",\"ttl\":\"2160h\",\"format\":\"pem\",\"private_key_format\":\"pkcs8\",\"uri_sans\":\"${RUNTIME_CLIENT_URI_SAN}\"}" "${OPENBAO_ADDR%/}/v1/pki/issue/openshell-runtime-client" > "${ISSUE_RESPONSE_FILE}"
  python3 - <<PY
import json
from pathlib import Path

payload = json.loads(Path(${ISSUE_RESPONSE_FILE@Q}).read_text())
data = payload.get("data", {})
cert = data.get("certificate", "")
key = data.get("private_key", "")
if not cert or not key:
    raise SystemExit("OpenBao runtime client issuance did not return certificate material")
Path(${RUNTIME_CLIENT_CERT_FILE@Q}).write_text(cert.strip() + "\n")
Path(${RUNTIME_CLIENT_KEY_FILE@Q}).write_text(key.strip() + "\n")
PY
  chmod 600 "${RUNTIME_CLIENT_KEY_FILE}"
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

kubectl create secret generic openshell-gateway-server-ca \
  --namespace "${NAMESPACE}" \
  --from-file=ca.crt="${CA_CRT}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic openshell-server-client-ca \
  --namespace "${NAMESPACE}" \
  --from-file=ca.crt="${OPENBAO_CLIENT_CA_FILE}" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic openshell-client-tls \
  --namespace "${NAMESPACE}" \
  --from-file=ca.crt="${OPENBAO_CLIENT_CA_FILE}" \
  --from-file=tls.crt="${RUNTIME_CLIENT_CERT_FILE}" \
  --from-file=tls.key="${RUNTIME_CLIENT_KEY_FILE}" \
  --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install openshell "${UPSTREAM_DIR}/deploy/helm/openshell" \
  --namespace "${NAMESPACE}" \
  --create-namespace \
  -f "${RENDERED_VALUES}"

kubectl rollout restart statefulset/openshell -n "${NAMESPACE}" >/dev/null
kubectl rollout status statefulset/openshell -n "${NAMESPACE}" --timeout=300s
kubectl rollout status statefulset/agent-sandbox-controller -n agent-sandbox-system --timeout=300s

printf 'OpenShell gateway now runs with mTLS at https://%s:30051\n' "${SERVER_HOSTNAME}"
printf 'Gateway client auth now trusts OpenBao CA from %s\n' "${OPENBAO_CLIENT_CA_FILE}"
printf 'Sandbox runtime client certificate loaded from %s\n' "${RUNTIME_CLIENT_CERT_FILE}"
