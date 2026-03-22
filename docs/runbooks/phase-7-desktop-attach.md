# Phase 7 Desktop Attach Runbook

## Goal

Make desktop `VS Code` / `Cursor` the first-class supported attachment path for the `cvision` sandbox.

## Primary sandbox target

- sandbox: `cancilico-opencode-cvision`
- endpoint: `https://openshell-host.cancilico.dev:30051`
- auth mode: OpenShell native mTLS

## Current implementation contract

- gateway registered locally as `cancilico-host`
- OpenShell Python SDK and CLI both use stored mTLS materials under `~/.config/openshell/gateways/cancilico-host/mtls/`
- sandbox creation still uses the accepted no-fork Python SDK wrapper
- desktop attach uses standard OpenShell SSH config / editor integration on top of that gateway

## Preparation

### 1. Reconfigure the gateway for mTLS

On the OpenShell host:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
bash scripts/bootstrap-gateway-mtls-on-host.sh
```

### 2. Register the mTLS gateway locally

```bash
./scripts/register-mtls-gateway.sh
```

This should populate:

- `~/.config/openshell/gateways/cancilico-host/metadata.json`
- `~/.config/openshell/gateways/cancilico-host/mtls/ca.crt`
- `~/.config/openshell/gateways/cancilico-host/mtls/tls.crt`
- `~/.config/openshell/gateways/cancilico-host/mtls/tls.key`

## Prepare the `cvision` sandbox

Optional, but recommended before first attach:

```bash
export GITHUB_TOKEN=$(gh auth token)
./scripts/prepare-cvision-sandbox.sh
```

This ensures:

- `cancilico-opencode-cvision` exists
- the `cvision_superrepo` checkout is present at `/sandbox/workspace/cvision_superrepo`
- desktop SSH attachment works

## Desktop attach validation

### 1. Verify gateway health

```bash
openshell status -g cancilico-host
```

### 2. Verify cvision sandbox exists

```bash
openshell sandbox list -g cancilico-host
```

### 3. Generate SSH config

```bash
openshell sandbox ssh-config -g cancilico-host cancilico-opencode-cvision
```

### 4. Desktop editor path

Expected supported commands:

```bash
openshell sandbox connect -g cancilico-host cancilico-opencode-cvision --editor vscode
openshell sandbox connect -g cancilico-host cancilico-opencode-cvision --editor cursor
```

Convenience wrappers:

```bash
./scripts/connect-cvision-vscode.sh
./scripts/connect-cvision-cursor.sh
```

### 5. Fallback shell attach

```bash
openshell sandbox connect -g cancilico-host cancilico-opencode-cvision
```

## Current role of browser fallback

Browser `code-server` remains a later fallback path for weak/external/fresh machines.

Desktop editor attach is the default supported developer workflow.
