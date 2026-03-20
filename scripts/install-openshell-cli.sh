#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="${INSTALL_DIR:-${HOME}/.local/bin}"

mkdir -p "${INSTALL_DIR}"
curl -LsSf https://raw.githubusercontent.com/NVIDIA/OpenShell/main/install.sh | OPENSHELL_INSTALL_DIR="${INSTALL_DIR}" sh

"${INSTALL_DIR}/openshell" --help >/dev/null
printf 'openshell CLI installed at %s/openshell\n' "${INSTALL_DIR}"
