#!/usr/bin/env bash
set -euo pipefail

VENV_DIR="${VENV_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.venv-sdk}"
OPENSHELL_SDK_VERSION="${OPENSHELL_SDK_VERSION:-0.0.11}"

if [ ! -x "${VENV_DIR}/bin/python" ]; then
  python3 -m venv "${VENV_DIR}"
fi

"${VENV_DIR}/bin/pip" install -q "openshell==${OPENSHELL_SDK_VERSION}"
printf '%s\n' "${VENV_DIR}/bin/python"
