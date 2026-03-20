#!/usr/bin/env bash
set -euo pipefail

SANDBOX_NAME="${1:?sandbox name required}"
REMOTE_HOST="${REMOTE_HOST:-root@116.203.158.110}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/cancilico_k3s_ed25519}"

tmp_json="$(mktemp)"
tmp_patched="$(mktemp)"
trap 'rm -f "${tmp_json}" "${tmp_patched}"' EXIT

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl get sandbox ${SANDBOX_NAME} -n openshell -o json" > "${tmp_json}"

python3 - <<'PY' "${tmp_json}" "${tmp_patched}"
import json, sys
src, dst = sys.argv[1], sys.argv[2]
with open(src) as f:
    obj = json.load(f)

spec = obj.setdefault("spec", {}).setdefault("podTemplate", {}).setdefault("spec", {})
containers = spec.setdefault("containers", [])
if not containers:
    raise SystemExit("sandbox has no containers to patch")

container = containers[0]
sc = container.setdefault("securityContext", {})
sc["privileged"] = True
sc["runAsUser"] = 0
caps = sc.setdefault("capabilities", {})
caps["add"] = ["SYS_ADMIN", "NET_ADMIN", "SYS_PTRACE", "SYSLOG"]

volumes = spec.setdefault("volumes", [])
if not any(v.get("name") == "host-run-netns" for v in volumes):
    volumes.append({
        "name": "host-run-netns",
        "hostPath": {"path": "/run/netns", "type": "DirectoryOrCreate"},
    })

mounts = container.setdefault("volumeMounts", [])
if not any(m.get("name") == "host-run-netns" for m in mounts):
    mounts.append({
        "name": "host-run-netns",
        "mountPath": "/run/netns",
        "mountPropagation": "Bidirectional",
    })

for key in ["status", "managedFields"]:
    obj.get("metadata", {}).pop(key, None)
obj.pop("status", None)

with open(dst, "w") as f:
    json.dump(obj, f)
PY

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "mkdir -p /run/netns && export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl apply -f -" < "${tmp_patched}"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl delete pod -n openshell ${SANDBOX_NAME} --ignore-not-found=true >/dev/null || true"

ssh -i "${SSH_KEY}" "${REMOTE_HOST}" \
  "export KUBECONFIG=/etc/rancher/k3s/k3s.yaml && kubectl wait --for=jsonpath='{.status.phase}'=Running pod/${SANDBOX_NAME} -n openshell --timeout=300s >/dev/null"

printf 'patched sandbox %s with privileged=true\n' "${SANDBOX_NAME}"
