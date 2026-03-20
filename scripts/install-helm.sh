#!/usr/bin/env bash
set -euo pipefail

HELM_VERSION="${HELM_VERSION:-v3.16.4}"

if command -v helm >/dev/null 2>&1; then
  helm version --short
  exit 0
fi

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

curl -fsSL "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" -o "$tmpdir/helm.tgz"
tar -xzf "$tmpdir/helm.tgz" -C "$tmpdir"
install -m 0755 "$tmpdir/linux-amd64/helm" /usr/local/bin/helm
helm version --short
