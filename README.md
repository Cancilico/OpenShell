# cancilico-openshell

External OpenShell runtime host for Cancilico.

This repo is the runtime-side companion to the cluster integration work in `cancilico-virtual-infrastructure-k3s`.

Current phase:
- phase 1 scaffold complete
- phase 2 host provisioning contract in progress
- upstream-first, no fork yet
- external dedicated host model
- separate browser workbench model

Current GitHub publishing exception:
- cluster integration currently publishes from branch `cancilico-external-runtime` on `Cancilico/OpenShell`
- this is a temporary bootstrap path until a clean long-term repo/default-branch strategy is chosen

Scope:
- OpenShell gateway/runtime host bootstrap
- OpenCode sandbox family
- OpenClaw sandbox family
- developer sandbox archetype with multiple repos + one OpenClaw control plane
- active devbox OpenCode workflows for `cvision`, `infra`, `knowledge_base`, and `agent_meta`
- Telegram mirror layering on top of OpenCode sandboxes
- `flex` and `hardened` sandbox classes

Repo map:
- `gitops/apps/openshell/` - cluster-facing bridge and ingress package for Argo
- `docs/` - design notes, upstream consumption, runbooks
- `bootstrap/host/` - host bootstrap assets
- `gateway/` - OpenShell gateway values, wrappers, manifest notes
- `images/openshell-opencode/` - OpenCode sandbox image family
- `images/openshell-openclaw/` - OpenClaw sandbox image family
- `images/openshell-devbox/` - combined developer sandbox image family
- `policies/hardened/` - hardened sandbox policy bundles
- `policies/flex/` - flex sandbox policy bundles
- `profiles/opencode/` - OpenCode runtime profiles
- `profiles/openclaw/` - OpenClaw runtime profiles
- `profiles/devbox/` - developer sandbox profiles
- `scripts/` - validation and operator helpers

Validation:

```bash
./scripts/validate-phase-1.sh
```

Next implementation target:
- phase 5 OpenCode sandbox image and profile family
