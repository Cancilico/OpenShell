# Phase 3 Gateway Bring-Up Runbook

## Goal

Bring up a working OpenShell gateway on the dedicated host using the pinned upstream chart and a minimal external-host bootstrap values file.

## Current phase choice

Use a bootstrap-friendly configuration first:

- `service.type=NodePort`
- `service.nodePort=30051`
- `disableTls=true`
- `disableGatewayAuth=true`

This keeps phase 3 focused on proving the gateway can run on the dedicated host before cluster-facing ingress/auth is layered in phase 4.

## Inputs

- host satisfies `bootstrap/host/openshell-host-contract.md`
- upstream refs pinned in `docs/upstream-consumption.md`
- values template at `gateway/values/external-host-bootstrap.values.yaml`
- helper scripts in `scripts/`

## Steps

### 1. Copy or clone `cancilico-openshell` access onto the host

- the host needs access to the scripts and values template
- runtime install itself still clones pinned upstream OpenShell directly

### 2. Bootstrap Helm and gateway resources

Run on the host:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
bash scripts/bootstrap-gateway-on-host.sh
```

### 3. Validate gateway health

Run on the host:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
bash scripts/validate-gateway-host.sh
```

## Expected outputs

- namespace `openshell`
- namespace `agent-sandbox-system`
- healthy gateway pod
- healthy `agent-sandbox-controller` pod
- CRD `sandboxes.agents.x-k8s.io`
- service `openshell` reachable inside the host cluster and exposed on host port `30051`
- generated rendered values file under `/opt/cancilico-openshell/runtime/`

## Follow-on

Once the gateway is healthy, phase 4 can define:

- cluster-side bridge shape
- ingress and auth
- Argo registration
