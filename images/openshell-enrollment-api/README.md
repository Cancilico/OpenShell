# OpenShell Enrollment API Image

Small HTTP service that turns Oathkeeper-authenticated developer identity into per-user, per-device OpenShell client certificates from OpenBao PKI.

## Current scope

- expects browser-backed user identity via `X-User-*` headers from Oathkeeper
- authenticates to OpenBao through Kubernetes auth
- issues `openshell-gateway-client` certificates
- stores PKCE auth codes and per-user device inventory in OpenBao KV
- supports enrollment, renewal, revocation, and inventory listing
- returns client certificate material plus gateway metadata for local registration helpers

## Build

```bash
docker buildx build \
  --file images/openshell-enrollment-api/Dockerfile \
  --provenance=false --sbom=false \
  --output type=image,name=registry.cancilico.dev/openshell-enrollment-api:0.2.1,push=true,oci-mediatypes=true \
  .
```

## Validation

```bash
python3 -m unittest images/openshell-enrollment-api/test_server.py
```
