# Upstream Consumption

## Current strategy

Use upstream OpenShell directly and pin explicit revisions.

Do not fork in phase 1.

## Pinned upstreams

- OpenShell:
  - repo: `https://github.com/NVIDIA/OpenShell.git`
  - ref: `5e4d0a0b6121643b538a5776fe5c60c27c858849`
- OpenShell Community:
  - repo: `https://github.com/NVIDIA/OpenShell-Community.git`
  - ref: `88812df7c77c3ca995629dd7cd18904de7fa988a`

## What we customize here

- host bootstrap and runtime install flow
- gateway values and deployment wrappers
- custom sandbox images
- policy bundles
- runtime profiles
- operator runbooks

## What stays upstream-first for now

- OpenShell gateway runtime behavior
- OpenShell Helm chart structure
- OpenShell sandbox supervision model
- community base sandbox images and examples as inputs

## Current publishing exception

The live cluster integration currently points at:

- repo: `https://github.com/Cancilico/OpenShell.git`
- branch: `cancilico-external-runtime`

Reason:

- the current Cancilico GitHub OpenShell repository already exists as an upstream fork
- our integration work is being carried on a dedicated branch instead of replacing upstream-oriented `main`

Treat this as a bootstrap exception, not the desired final repo strategy.

## Fork triggers

Fork upstream OpenShell only if one of these becomes unavoidable:

- gateway or chart changes cannot be expressed as values or wrapper manifests
- sandbox supervision or sandbox pod generation must change materially
- long-lived TLS, auth, or bootstrap patches are needed
- the node-side supervisor install model must be replaced rather than wrapped

If a fork happens later, record:

- upstream commit forked from
- exact reason for fork
- expected rebase or contribution plan
