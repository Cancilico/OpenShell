# Phase 9 Enrollment API Runbook

## Goal

Move OpenShell client enrollment away from the shared host-side `openshell-client-tls` secret and toward per-user, per-device OpenBao-issued client certificates.

## Current first slice

- enrollment API host: `https://openshell-enroll.cancilico.dev`
- API auth path: existing Oathkeeper + Kratos/Keto route protection
- certificate issuer: OpenBao `pki/issue/openshell-gateway-client`
- local registration helper: `scripts/enroll-mtls-gateway.sh`
- browser handoff: loopback PKCE-style exchange to the local workstation
- device lifecycle: inventory, renew, revoke

## Host trust rotation

The gateway host bootstrap now expects the OpenBao client CA and writes it into the `openshell-server-client-ca` secret instead of minting a private shared client CA locally.

Example:

```bash
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
export OPENBAO_CLIENT_CA_FILE=/opt/cancilico-openshell/runtime/pki/openshell-client-auth-ca.crt
bash scripts/bootstrap-gateway-mtls-on-host.sh
```

If that file is not already present, also set either:

- `OPENBAO_ADDR` plus `OPENBAO_TOKEN`, or
- `OPENBAO_ADDR` plus `OPENBAO_TOKEN_FILE`

## Current caveat

This slice replaces shared client certificate distribution first.

It does not yet fully replace gateway server CA distribution. Until the gateway host also rotates to an OpenBao-managed or otherwise public trust path, the local helper may still need either:

- an already-known `ca.crt` from an existing workstation registration, or
- `OPENSHELL_GATEWAY_CA_PATH=/path/to/ca.crt`

## Example

```bash
export OPENSHELL_GATEWAY_CA_PATH="$HOME/.config/openshell/gateways/cancilico-host/mtls/ca.crt"
./scripts/enroll-mtls-gateway.sh
```

The helper opens a browser to the protected enrollment route, receives a loopback callback on `127.0.0.1`, and exchanges the short-lived authorization code with a PKCE verifier.

## Additional commands

```bash
./scripts/enroll-mtls-gateway.sh renew
./scripts/enroll-mtls-gateway.sh revoke
./scripts/enroll-mtls-gateway.sh list
```

## What this writes

- `~/.config/openshell/gateways/cancilico-host/metadata.json`
- `~/.config/openshell/gateways/cancilico-host/mtls/ca.crt`
- `~/.config/openshell/gateways/cancilico-host/mtls/tls.crt`
- `~/.config/openshell/gateways/cancilico-host/mtls/tls.key`

## Follow-up work

1. switch the gateway host trust bundle to the OpenBao client CA
2. embed or replace the gateway server CA path so fresh laptops do not need a preexisting `ca.crt`
3. add a thin browser UI on top of the new JSON inventory and lifecycle endpoints
