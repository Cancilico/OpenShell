#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-openshell}"

kubectl get namespace "${NAMESPACE}" >/dev/null
kubectl get namespace agent-sandbox-system >/dev/null
kubectl get crd sandboxes.agents.x-k8s.io >/dev/null
kubectl get statefulset openshell -n "${NAMESPACE}" >/dev/null
kubectl get statefulset agent-sandbox-controller -n agent-sandbox-system >/dev/null
kubectl get service openshell -n "${NAMESPACE}" >/dev/null
kubectl rollout status statefulset/openshell -n "${NAMESPACE}" --timeout=300s >/dev/null
kubectl rollout status statefulset/agent-sandbox-controller -n agent-sandbox-system --timeout=300s >/dev/null
test -x /opt/openshell/bin/openshell-sandbox
kubectl get pods -n "${NAMESPACE}" -o wide
kubectl get pods -n agent-sandbox-system -o wide
kubectl get svc -n "${NAMESPACE}" openshell -o wide

printf 'openshell gateway host validation passed\n'
