# Phase 2 Host Provisioning Runbook

## Goal

Provision the dedicated OpenShell host and verify it satisfies the runtime-side contract before attempting gateway bring-up.

## Repos involved

- `cancilico-virtual-infrastructure-k3s`
- `cancilico-openshell`

## Contract source

The authoritative runtime-side contract is:

- `bootstrap/host/openshell-host-contract.md`

## Infra-side assets

Expected provisioning assets:

- Terraform host resource in `cancilico-virtual-infrastructure-k3s`
- cloud-init template in `terraform/environments/production/cloud-init/openshell.yaml.tpl`

## Validation sequence

### 1. Infra render and plan

- run `terraform fmt`
- run `terraform validate`
- run `terraform plan`

### 2. Host after apply

- confirm SSH access from admin source IPs
- confirm k3s is healthy locally
- confirm `/opt/openshell/bin/openshell-sandbox` exists
- confirm `/usr/local/sbin/install-openshell-supervisor.sh` exists
- confirm `/opt/cancilico-openshell/runtime/openshell-sandbox.sha256` exists
- confirm required directories exist
- confirm gateway port exposure matches the expected restricted source set

### 3. Runtime-side contract validation

On the host, run:

```bash
sudo bash /opt/cancilico-openshell/bootstrap/validate-host-contract.sh
```

If that path is not yet copied to the host, run the repo-local script manually after syncing it.

## Exit criteria

- host exists
- k3s is healthy
- contract validation passes
- no unexpected public exposure exists beyond the approved firewall rules

## Follow-on

Once phase 2 passes, continue to phase 3:

- gateway bootstrap
- TLS/bootstrap secret handling
- first healthy OpenShell gateway process
