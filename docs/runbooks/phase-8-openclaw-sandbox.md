# Phase 8 OpenClaw Sandbox Runbook

> This runbook now serves as the exploratory proof that OpenClaw can run on OpenShell.
> The preferred DevEx direction is the developer-sandbox archetype in `phase-8-developer-sandbox.md`.

## Goal

Bring up the first OpenClaw sandbox family on the OpenShell runtime and compare it against the existing `cancilico-openclaw` path.

## Current image

- `registry.cancilico.dev/openshell-openclaw:0.1.4`

## Current profile

- `cancilico-openclaw-flex`

## Validation flow

### 1. Build and push the image

```bash
docker buildx build --builder oci-builder \
  --file images/openshell-openclaw/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-openclaw:0.1.4,push=true,oci-mediatypes=true \
  .
```

### 2. Create the sandbox

```bash
./profiles/openclaw/create-flex.sh
```

### 3. Local browser path via OpenShell port forwarding

```bash
./scripts/publish-openclaw-ui.sh cancilico-openclaw-flex
./scripts/get-openclaw-browser-url.sh cancilico-openclaw-flex
```

Then open:

- the printed `http://openshell-host.cancilico.dev:31879/#token=...` URL

## Initial migration-gap checklist vs current `cancilico-openclaw`

Not yet migrated in this phase:

- existing external OpenClaw gateway host/bridge setup
- `open-terminal` FastAPI shell API behavior
- current workflow ingress objects under `cancilico-openclaw`
- current OpenBao secret and Hydra client plumbing
- current cluster-side OpenClaw bridge services
- direct external browser ingress for the OpenClaw UI
- token distribution and pairing policy for multi-user/shared inbox use

This phase only proves that OpenClaw can run as an OpenShell sandbox family.

## Current validation result

Current proven behavior on `openshell-1`:

- `cancilico-openclaw-flex` sandbox reaches `Ready`
- `openclaw-start` can onboard non-interactively using a synthetic provider profile
- local gateway process starts inside the sandbox
- local browser-control port answers on `127.0.0.1:18791` with `401 Unauthorized`, which confirms the UI is up and token-protected

Current caveat:

- this path starts a host-local `kubectl port-forward` on `openshell-1` bound to `0.0.0.0:31879`
- it is admin-IP gated at the host firewall layer, but not yet routed through the main cluster edge or Oathkeeper
