#!/usr/bin/env bash
set -euo pipefail

REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"
SUPERVISOR_SOURCE_IMAGE="${SUPERVISOR_SOURCE_IMAGE:-ghcr.io/nvidia/openshell/cluster:latest}"
SUPERVISOR_SOURCE_MODE="${SUPERVISOR_SOURCE_MODE:-image}"

if [ "${SUPERVISOR_SOURCE_MODE}" = "build" ]; then
  ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  OUTPUT_DIR="${OUTPUT_DIR:-${ROOT_DIR}/tmp/supervisor}"

  if [ ! -f "${OUTPUT_DIR}/openshell-sandbox" ]; then
    "${ROOT_DIR}/scripts/build-supervisor-binary.sh"
  fi

  scp -i "${SSH_KEY}" "${OUTPUT_DIR}/openshell-sandbox" "${REMOTE_HOST}:/tmp/openshell-sandbox"
  ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "install -m 0755 /tmp/openshell-sandbox /opt/openshell/bin/openshell-sandbox && rm -f /tmp/openshell-sandbox && sha256sum /opt/openshell/bin/openshell-sandbox > /opt/cancilico-openshell/runtime/openshell-sandbox.sha256 && /opt/openshell/bin/openshell-sandbox --version"
  exit 0
fi

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" "SUPERVISOR_SOURCE_IMAGE='${SUPERVISOR_SOURCE_IMAGE}' bash -s" <<'EOF'
set -euo pipefail

target_dir=/opt/openshell/bin
target_bin=${target_dir}/openshell-sandbox
image=${SUPERVISOR_SOURCE_IMAGE}
tmp_mount=$(mktemp -d)

cleanup() {
  ctr -n k8s.io images unmount "${tmp_mount}" >/dev/null 2>&1 || true
  rm -rf "${tmp_mount}"
}
trap cleanup EXIT

mkdir -p "${target_dir}"

ctr -n k8s.io images pull "${image}" >/dev/null
ctr -n k8s.io images mount "${image}" "${tmp_mount}" >/dev/null

source_bin="${tmp_mount}/opt/openshell/bin/openshell-sandbox"
if [ ! -f "${source_bin}" ]; then
  printf 'supervisor binary not found inside image %s\n' "${image}" >&2
  exit 1
fi

source_sha=$(sha256sum "${source_bin}" | awk '{print $1}')
target_sha=$(sha256sum "${target_bin}" 2>/dev/null | awk '{print $1}')

if [ -n "${target_sha}" ] && [ "${target_sha}" = "${source_sha}" ]; then
  sha256sum "${target_bin}" > /opt/cancilico-openshell/runtime/openshell-sandbox.sha256
  printf 'supervisor binary already installed on host\n'
  exit 0
fi

install -m 0755 "${source_bin}" "${target_bin}"
sha256sum "${target_bin}"
ls -l "${target_bin}"
EOF
