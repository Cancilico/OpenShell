#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

required_paths=(
  "README.md"
  "Makefile"
  ".gitignore"
  "docs/README.md"
  "docs/design-summary.md"
  "docs/upstream-consumption.md"
  "docs/runbooks/phase-1-bootstrap.md"
  "bootstrap/host/README.md"
  "gateway/README.md"
  "gateway/values/upstream-lock.yaml"
  "gateway/manifests/README.md"
  "images/openshell-opencode/README.md"
  "images/openshell-openclaw/README.md"
  "policies/hardened/README.md"
  "policies/flex/README.md"
  "profiles/opencode/README.md"
  "profiles/openclaw/README.md"
  "scripts/README.md"
  "scripts/validate-phase-1.sh"
)

missing=0

for rel in "${required_paths[@]}"; do
  if [ ! -e "${ROOT_DIR}/${rel}" ]; then
    printf 'missing: %s\n' "${rel}"
    missing=1
  fi
done

if ! grep -q '5e4d0a0b6121643b538a5776fe5c60c27c858849' "${ROOT_DIR}/docs/upstream-consumption.md"; then
  printf 'missing upstream OpenShell pin in docs/upstream-consumption.md\n'
  missing=1
fi

if ! grep -q '88812df7c77c3ca995629dd7cd18904de7fa988a' "${ROOT_DIR}/docs/upstream-consumption.md"; then
  printf 'missing OpenShell Community pin in docs/upstream-consumption.md\n'
  missing=1
fi

if [ "${missing}" -ne 0 ]; then
  exit 1
fi

printf 'phase 1 validation passed\n'
