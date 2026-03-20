# Host Bootstrap

This directory will hold the dedicated OpenShell host bootstrap assets.

Current contents:
- `openshell-host-contract.md` - required host capabilities and validation gates
- `validate-host-contract.sh` - on-host validation helper

Phase status:
- phase 2 host contract established

Implementation note:
- Terraform and cloud-init that provision the host live in `cancilico-virtual-infrastructure-k3s`
- this repo owns the runtime-side contract those assets must satisfy
