# OpenShell Host Contract

## Purpose

Define what the dedicated OpenShell host must provide before gateway bring-up.

This is the contract between:

- `cancilico-virtual-infrastructure-k3s` host provisioning
- `cancilico-openshell` runtime bootstrap and gateway installation

## Host role

- dedicated external runtime host
- not part of the main Cancilico production k3s cluster
- runs its own single-node k3s for OpenShell gateway and sandbox workloads

## Baseline operating assumptions

- provider: Hetzner Cloud
- OS: Ubuntu 24.04
- location: `nbg1`
- initial server class: `cpx42`
- SSH access restricted to admin IPs
- OpenShell gateway access restricted to Cancilico k3s node public IPs until browser/operator ingress is layered through the main cluster

## Required host capabilities

- single-node k3s server installed and enabled
- `traefik` disabled in the dedicated host cluster
- `servicelb` disabled in the dedicated host cluster
- OpenShell supervisor binary installed at `/opt/openshell/bin/openshell-sandbox` during first-boot host provisioning
- host-local reinstall helper present at `/usr/local/sbin/install-openshell-supervisor.sh`
- kubeconfig available to operators on-host
- persistent directory for runtime and bootstrap state
- space reserved for:
  - Helm chart artifacts
  - generated TLS/bootstrap secrets
  - runtime docs and helper scripts

## Required filesystem paths

- `/opt/cancilico-openshell/`
- `/opt/cancilico-openshell/bootstrap/`
- `/opt/cancilico-openshell/runtime/`
- `/opt/cancilico-openshell/charts/`
- `/opt/openshell/bin/`
- `/var/lib/rancher/k3s/server/manifests/`

## Required host markers

- `/opt/cancilico-openshell/runtime/openshell-sandbox.sha256`

## Required packages

- `curl`
- `jq`
- `git`
- `ca-certificates`
- `tar`
- `unzip`

Optional but recommended:

- `tmux`
- `htop`
- `ripgrep`

## Required k3s behavior

- service active on boot
- static manifest path available for future OpenShell HelmChart bootstrapping
- no dependency on the main Cancilico cluster
- sandbox workloads remain isolated from the production cluster failure domain

## Network posture for phase 2

Allow:

- SSH from admin IPs only
- gateway node port `30051/tcp` from:
  - Cancilico k3s node public IPs
  - operator admin source IPs

Do not expose broader public ingress yet.

## Validation checklist

- SSH works from admin source IPs
- k3s server is healthy
- `kubectl get nodes` works locally on the host
- required directories exist
- no unexpected public ports are open besides the explicitly approved ones
