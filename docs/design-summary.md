# Design Summary

## Runtime model

- OpenShell runs on a dedicated external host
- the cluster remains the auth, ingress, TLS, and browser integration plane
- browser workbench stays separate from runtime execution

## Runtime families

- `openshell-opencode`
- `openshell-openclaw`

## Sandbox classes

- `flex`
- `hardened`

## Responsibilities in this repo

- host bootstrap assets for OpenShell runtime host
- pinned upstream OpenShell consumption contract
- gateway values and wrapper manifests
- custom sandbox image definitions
- policy bundles
- runtime profiles
- operator validation helpers

## Responsibilities outside this repo

Cluster-side integration belongs in `cancilico-virtual-infrastructure-k3s`:

- Terraform host lifecycle if kept in infra repo
- Argo registration
- DNS/TLS
- ingress and auth
- cluster-side bridge resources

Current OpenClaw runtime remains in `cancilico-openclaw` until OpenShell-based OpenClaw reaches parity.
