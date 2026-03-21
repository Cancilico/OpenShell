#!/usr/bin/env bash
set -euo pipefail

required_dirs=(
  /opt/cancilico-openshell
  /opt/cancilico-openshell/bootstrap
  /opt/cancilico-openshell/runtime
  /opt/cancilico-openshell/charts
  /opt/openshell/bin
  /var/lib/rancher/k3s/server/manifests
)

for dir in "${required_dirs[@]}"; do
  if [ ! -d "${dir}" ]; then
    printf 'missing directory: %s\n' "${dir}" >&2
    exit 1
  fi
done

if ! command -v k3s >/dev/null 2>&1; then
  printf 'k3s binary not found\n' >&2
  exit 1
fi

if ! systemctl is-active --quiet k3s; then
  printf 'k3s service is not active\n' >&2
  exit 1
fi

if ! kubectl get nodes >/dev/null 2>&1; then
  printf 'kubectl cannot reach local k3s cluster\n' >&2
  exit 1
fi

if [ ! -x /opt/openshell/bin/openshell-sandbox ]; then
  printf 'openshell supervisor binary missing\n' >&2
  exit 1
fi

if [ ! -x /usr/local/sbin/install-openshell-supervisor.sh ]; then
  printf 'host-local supervisor install helper missing\n' >&2
  exit 1
fi

if [ ! -f /opt/cancilico-openshell/runtime/openshell-sandbox.sha256 ]; then
  printf 'openshell supervisor checksum marker missing\n' >&2
  exit 1
fi

printf 'openshell host contract validation passed\n'
