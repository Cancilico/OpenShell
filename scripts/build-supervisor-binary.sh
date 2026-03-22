#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-${ROOT_DIR}/tmp/openshell-upstream}"
OUTPUT_DIR="${OUTPUT_DIR:-${ROOT_DIR}/tmp/supervisor}"
UPSTREAM_REF="$(awk '/^    ref:/ {print $2; exit}' "${ROOT_DIR}/gateway/values/upstream-lock.yaml")"

mkdir -p "${OUTPUT_DIR}"

if [ ! -d "${WORK_DIR}/.git" ]; then
  git clone https://github.com/NVIDIA/OpenShell.git "${WORK_DIR}"
fi

git -C "${WORK_DIR}" fetch --all --tags || true
git -C "${WORK_DIR}" fetch origin --tags --force
git -C "${WORK_DIR}" checkout "${UPSTREAM_REF}"

docker buildx build \
  --builder oci-builder \
  --file "${WORK_DIR}/deploy/docker/Dockerfile.images" \
  --target supervisor-output \
  --output type=local,dest="${OUTPUT_DIR}" \
  "${WORK_DIR}"

test -f "${OUTPUT_DIR}/openshell-sandbox"
printf 'supervisor binary exported to %s/openshell-sandbox\n' "${OUTPUT_DIR}"
