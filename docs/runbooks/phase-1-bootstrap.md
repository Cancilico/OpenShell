# Phase 1 Bootstrap Runbook

## Goal

Create a clean phase 1 scaffold for `cancilico-openshell` with pinned upstream inputs and a predictable directory structure.

## Expected outputs

- repo structure exists
- upstream refs are pinned in docs
- validation script passes
- no fork has been introduced

## Structure checklist

- `README.md`
- `docs/design-summary.md`
- `docs/upstream-consumption.md`
- `docs/runbooks/phase-1-bootstrap.md`
- `bootstrap/host/README.md`
- `gateway/README.md`
- `gateway/values/upstream-lock.yaml`
- `gateway/manifests/README.md`
- `images/openshell-opencode/README.md`
- `images/openshell-openclaw/README.md`
- `policies/hardened/README.md`
- `policies/flex/README.md`
- `profiles/opencode/README.md`
- `profiles/openclaw/README.md`
- `scripts/validate-phase-1.sh`

## Validation

Run:

```bash
./scripts/validate-phase-1.sh
```

Expected result:

- script exits successfully
- all required directories and baseline files are present

## Exit criteria

- phase 1 scaffold is in place
- upstream refs are documented
- next work can start on host provisioning without repo churn

## Follow-on

Phase 2 begins by satisfying the host contract in:

- `bootstrap/host/openshell-host-contract.md`
