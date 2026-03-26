#!/usr/bin/env python3
import base64
import hashlib
import json
import logging
import os
import re
import secrets
import time
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import dataclass
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


LOG = logging.getLogger("openshell-enrollment-api")


def slugify(value, fallback="value"):
    slug = re.sub(r"[^a-z0-9]+", "-", value.lower()).strip("-")
    return slug[:48] or fallback


def clamp_ttl_hours(requested_hours, default_hours, max_hours):
    if requested_hours is None:
        return default_hours
    return max(1, min(int(requested_hours), max_hours))


def build_common_name(user_id, device_name):
    device_slug = slugify(device_name, fallback="device")
    user_slug = slugify(user_id, fallback="user")
    return f"{device_slug}.{user_slug}.openshell-client.cancilico.dev"


def build_uri_san(user_id, device_name):
    device_slug = slugify(device_name, fallback="device")
    return f"spiffe://cancilico.dev/openshell/user/{user_id}/device/{device_slug}"


def now_ts():
    return int(time.time())


def random_token(num_bytes=24):
    return secrets.token_urlsafe(num_bytes)


def pkce_challenge_from_verifier(verifier):
    digest = hashlib.sha256(verifier.encode("utf-8")).digest()
    return base64.urlsafe_b64encode(digest).decode("utf-8").rstrip("=")


def normalize_redirect_uri(value):
    parsed = urllib.parse.urlparse(value)
    if parsed.scheme != "http":
        raise ValueError("redirect_uri must use http")
    if parsed.hostname not in {"127.0.0.1", "localhost"}:
        raise ValueError("redirect_uri host must be localhost or 127.0.0.1")
    if not parsed.port:
        raise ValueError("redirect_uri must include a port")
    path = parsed.path or "/callback"
    sanitized = parsed._replace(path=path, params="", fragment="")
    return urllib.parse.urlunparse(sanitized)


@dataclass(frozen=True)
class Identity:
    user_id: str
    email: str
    display_name: str


def extract_identity_from_headers(headers):
    user_id = headers.get("X-User-Id", "").strip()
    email = headers.get("X-User-Email", "").strip()
    display_name = headers.get("X-User-Name", "").strip()
    if not user_id:
        raise PermissionError("missing forwarded identity")
    if not email or email.endswith("@m2m"):
        raise PermissionError("interactive user identity required")
    return Identity(user_id=user_id, email=email, display_name=display_name)


@dataclass(frozen=True)
class Config:
    listen_host: str
    listen_port: int
    openbao_addr: str
    openbao_k8s_auth_path: str
    openbao_k8s_role: str
    openbao_kv_mount: str
    openbao_kv_prefix: str
    openbao_pki_mount: str
    openbao_pki_role: str
    service_account_token_file: str
    gateway_endpoint: str
    gateway_name: str
    gateway_ca_pem: str
    gateway_ca_pem_file: str
    default_ttl_hours: int
    max_ttl_hours: int
    pkce_code_ttl_seconds: int
    request_timeout_seconds: int

    @classmethod
    def from_env(cls):
        return cls(
            listen_host=os.getenv("LISTEN_HOST", "0.0.0.0"),
            listen_port=int(os.getenv("LISTEN_PORT", "8080")),
            openbao_addr=os.getenv("OPENBAO_ADDR", "http://openbao-vault.secrets.svc:8200").rstrip("/"),
            openbao_k8s_auth_path=os.getenv("OPENBAO_K8S_AUTH_PATH", "kubernetes").strip("/"),
            openbao_k8s_role=os.getenv("OPENBAO_K8S_ROLE", "openshell-enrollment-api"),
            openbao_kv_mount=os.getenv("OPENBAO_KV_MOUNT", "kv").strip("/"),
            openbao_kv_prefix=os.getenv("OPENBAO_ENROLLMENT_KV_PREFIX", "sandbox/openshell-enrollment").strip("/"),
            openbao_pki_mount=os.getenv("OPENBAO_PKI_MOUNT", "pki").strip("/"),
            openbao_pki_role=os.getenv("OPENBAO_PKI_ROLE", "openshell-gateway-client"),
            service_account_token_file=os.getenv(
                "K8S_SERVICE_ACCOUNT_TOKEN_FILE",
                "/var/run/secrets/kubernetes.io/serviceaccount/token",
            ),
            gateway_endpoint=os.getenv("OPENSHELL_GATEWAY_ENDPOINT", "https://openshell-host.cancilico.dev:30051"),
            gateway_name=os.getenv("OPENSHELL_GATEWAY_NAME", "cancilico-host"),
            gateway_ca_pem=os.getenv("OPENSHELL_GATEWAY_CA_PEM", ""),
            gateway_ca_pem_file=os.getenv("OPENSHELL_GATEWAY_CA_PEM_FILE", ""),
            default_ttl_hours=int(os.getenv("OPENSHELL_CLIENT_CERT_DEFAULT_TTL_HOURS", "720")),
            max_ttl_hours=int(os.getenv("OPENSHELL_CLIENT_CERT_MAX_TTL_HOURS", "2160")),
            pkce_code_ttl_seconds=int(os.getenv("OPENSHELL_PKCE_CODE_TTL_SECONDS", "300")),
            request_timeout_seconds=int(os.getenv("REQUEST_TIMEOUT_SECONDS", "15")),
        )

    def resolved_gateway_ca_pem(self):
        if self.gateway_ca_pem.strip():
            return self.gateway_ca_pem.strip()
        if self.gateway_ca_pem_file:
            try:
                with open(self.gateway_ca_pem_file, "r", encoding="utf-8") as handle:
                    return handle.read().strip()
            except FileNotFoundError:
                return ""
        return ""


class OpenBaoError(RuntimeError):
    pass


class OpenBaoClient:
    def __init__(self, config):
        self.config = config

    def _request(self, method, path, payload=None, token=None):
        body = None
        headers = {}
        if payload is not None:
            body = json.dumps(payload).encode("utf-8")
            headers["Content-Type"] = "application/json"
        if token:
            headers["X-Vault-Token"] = token
        request = urllib.request.Request(
            f"{self.config.openbao_addr}{path}",
            data=body,
            headers=headers,
            method=method,
        )
        try:
            with urllib.request.urlopen(request, timeout=self.config.request_timeout_seconds) as response:
                raw = response.read().decode("utf-8")
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8", errors="replace")
            raise OpenBaoError(f"OpenBao request failed: {exc.code} {detail}") from exc
        except urllib.error.URLError as exc:
            raise OpenBaoError(f"OpenBao request failed: {exc}") from exc
        return json.loads(raw or "{}")

    def login_kubernetes(self):
        with open(self.config.service_account_token_file, "r", encoding="utf-8") as handle:
            jwt = handle.read().strip()
        payload = {"jwt": jwt, "role": self.config.openbao_k8s_role}
        response = self._request(
            "POST",
            f"/v1/auth/{self.config.openbao_k8s_auth_path}/login",
            payload=payload,
        )
        token = response.get("auth", {}).get("client_token", "")
        if not token:
            raise OpenBaoError("OpenBao Kubernetes login returned no client token")
        return token

    def kv_path(self, relative_path):
        return f"{self.config.openbao_kv_prefix}/{relative_path.strip('/')}"

    def kv_read(self, token, relative_path):
        response = self._request(
            "GET",
            f"/v1/{self.config.openbao_kv_mount}/data/{self.kv_path(relative_path)}",
            token=token,
        )
        return response.get("data", {}).get("data", {})

    def kv_write(self, token, relative_path, data):
        self._request(
            "POST",
            f"/v1/{self.config.openbao_kv_mount}/data/{self.kv_path(relative_path)}",
            payload={"data": data},
            token=token,
        )

    def kv_delete(self, token, relative_path):
        self._request(
            "DELETE",
            f"/v1/{self.config.openbao_kv_mount}/data/{self.kv_path(relative_path)}",
            token=token,
        )

    def issue_client_bundle(self, token, identity, device_name, requested_ttl_hours):
        ttl_hours = clamp_ttl_hours(requested_ttl_hours, self.config.default_ttl_hours, self.config.max_ttl_hours)
        common_name = build_common_name(identity.user_id, device_name)
        uri_san = build_uri_san(identity.user_id, device_name)
        payload = {
            "common_name": common_name,
            "ttl": f"{ttl_hours}h",
            "format": "pem",
            "private_key_format": "pkcs8",
            "uri_sans": uri_san,
        }
        response = self._request(
            "POST",
            f"/v1/{self.config.openbao_pki_mount}/issue/{self.config.openbao_pki_role}",
            payload=payload,
            token=token,
        )
        data = response.get("data", {})
        certificate_pem = data.get("certificate", "")
        private_key_pem = data.get("private_key", "")
        if not certificate_pem or not private_key_pem:
            raise OpenBaoError("OpenBao PKI issue response was missing certificate material")
        client_ca_chain = data.get("ca_chain") or []
        if not client_ca_chain and data.get("issuing_ca"):
            client_ca_chain = [data["issuing_ca"]]
        return {
            "certificate_pem": certificate_pem,
            "private_key_pem": private_key_pem,
            "client_ca_pem": "\n".join(client_ca_chain).strip(),
            "common_name": common_name,
            "uri_sans": [uri_san],
            "serial_number": data.get("serial_number", ""),
            "expires_at": data.get("expiration"),
            "ttl_hours": ttl_hours,
        }

    def revoke_certificate(self, token, serial_number):
        if not serial_number:
            return
        self._request(
            "POST",
            f"/v1/{self.config.openbao_pki_mount}/revoke",
            payload={"serial_number": serial_number},
            token=token,
        )


class EnrollmentHandler(BaseHTTPRequestHandler):
    server_version = "OpenShellEnrollment/0.2"

    def log_message(self, fmt, *args):
        LOG.info("%s - %s", self.address_string(), fmt % args)

    @property
    def app(self):
        return self.server.app

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/healthz":
            self._json(200, {"ok": True})
            return
        if parsed.path == "/v1/config":
            self._json(200, self.app.public_config())
            return
        if parsed.path == "/v1/whoami":
            try:
                identity = extract_identity_from_headers(self.headers)
            except PermissionError as exc:
                self._json(403, {"error": str(exc)})
                return
            self._json(200, {"identity": self.app.identity_payload(identity)})
            return
        if parsed.path == "/v1/devices":
            try:
                identity = extract_identity_from_headers(self.headers)
                response = self.app.list_devices(identity)
            except PermissionError as exc:
                self._json(403, {"error": str(exc)})
                return
            self._json(200, response)
            return
        if parsed.path == "/v1/pkce/authorize":
            try:
                identity = extract_identity_from_headers(self.headers)
                redirect_url = self.app.create_pkce_redirect(identity, urllib.parse.parse_qs(parsed.query, keep_blank_values=False))
            except PermissionError as exc:
                self._json(403, {"error": str(exc)})
                return
            except ValueError as exc:
                self._json(400, {"error": str(exc)})
                return
            self.send_response(302)
            self.send_header("Location", redirect_url)
            self.end_headers()
            return
        self._json(404, {"error": "not found"})

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        try:
            payload = self._load_json_body()
            if parsed.path == "/v1/enroll":
                identity = extract_identity_from_headers(self.headers)
                response = self.app.enroll(identity, payload)
            elif parsed.path == "/v1/devices/renew":
                identity = extract_identity_from_headers(self.headers)
                response = self.app.renew_device(identity, payload)
            elif parsed.path == "/v1/devices/revoke":
                identity = extract_identity_from_headers(self.headers)
                response = self.app.revoke_device(identity, payload)
            elif parsed.path == "/v1/pkce/token":
                response = self.app.exchange_pkce_token(payload)
            else:
                self._json(404, {"error": "not found"})
                return
        except PermissionError as exc:
            self._json(403, {"error": str(exc)})
            return
        except ValueError as exc:
            self._json(400, {"error": str(exc)})
            return
        except OpenBaoError as exc:
            LOG.exception("request failed")
            self._json(502, {"error": str(exc)})
            return
        except Exception as exc:
            LOG.exception("unexpected failure")
            self._json(500, {"error": f"unexpected error: {exc}"})
            return
        self._json(200, response)

    def _load_json_body(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0:
            return {}
        raw = self.rfile.read(length).decode("utf-8")
        return json.loads(raw)

    def _json(self, status, payload):
        body = json.dumps(payload, sort_keys=True).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


class EnrollmentApp:
    def __init__(self, config):
        self.config = config
        self.openbao = OpenBaoClient(config)

    def identity_payload(self, identity):
        return {
            "user_id": identity.user_id,
            "email": identity.email,
            "display_name": identity.display_name,
        }

    def public_config(self):
        return {
            "gateway": {
                "name": self.config.gateway_name,
                "endpoint": self.config.gateway_endpoint,
                "has_embedded_ca": bool(self.config.resolved_gateway_ca_pem()),
            },
            "certificate_policy": {
                "default_ttl_hours": self.config.default_ttl_hours,
                "max_ttl_hours": self.config.max_ttl_hours,
            },
            "pkce": {"code_ttl_seconds": self.config.pkce_code_ttl_seconds},
        }

    def user_inventory_path(self, identity):
        return f"users/{identity.user_id}"

    def auth_code_path(self, code):
        return f"auth-codes/{code}"

    def load_inventory(self, token, identity):
        try:
            data = self.openbao.kv_read(token, self.user_inventory_path(identity))
        except OpenBaoError as exc:
            if "404" in str(exc):
                data = {}
            else:
                raise
        devices = data.get("devices", {}) if isinstance(data.get("devices", {}), dict) else {}
        return {
            "user_id": identity.user_id,
            "email": identity.email,
            "display_name": identity.display_name,
            "devices": devices,
        }

    def save_inventory(self, token, inventory):
        self.openbao.kv_write(token, f"users/{inventory['user_id']}", inventory)

    def sorted_devices(self, inventory):
        devices = list(inventory.get("devices", {}).values())
        devices.sort(key=lambda item: (item.get("device_name", ""), item.get("device_id", "")))
        return devices

    def list_devices(self, identity):
        token = self.openbao.login_kubernetes()
        inventory = self.load_inventory(token, identity)
        return {"identity": self.identity_payload(identity), "devices": self.sorted_devices(inventory)}

    def build_device_record(self, identity, device_id, device_name, certificate, gateway_name, status="active"):
        return {
            "device_id": device_id,
            "device_name": device_name,
            "device_slug": slugify(device_name, fallback="device"),
            "gateway_name": gateway_name,
            "status": status,
            "common_name": certificate.get("common_name", ""),
            "uri_sans": certificate.get("uri_sans", []),
            "current_serial_number": certificate.get("serial_number", ""),
            "current_certificate_expires_at": certificate.get("expires_at"),
            "current_certificate_ttl_hours": certificate.get("ttl_hours"),
            "issued_at": now_ts(),
            "updated_at": now_ts(),
            "user_id": identity.user_id,
            "user_email": identity.email,
        }

    def upsert_device(self, token, identity, device_name, gateway_name, requested_ttl_hours, device_id=None):
        inventory = self.load_inventory(token, identity)
        device_id = (device_id or "").strip() or f"{slugify(device_name, fallback='device')}-{secrets.token_hex(4)}"
        existing = inventory["devices"].get(device_id)
        if existing and existing.get("current_serial_number") and existing.get("status") == "active":
            self.openbao.revoke_certificate(token, existing.get("current_serial_number"))
        certificate = self.openbao.issue_client_bundle(token, identity, device_name, requested_ttl_hours)
        device_record = self.build_device_record(identity, device_id, device_name, certificate, gateway_name)
        if existing:
            previous_serials = list(existing.get("previous_serial_numbers", []))
            if existing.get("current_serial_number"):
                previous_serials.append(existing["current_serial_number"])
            device_record["created_at"] = existing.get("created_at", now_ts())
            device_record["previous_serial_numbers"] = previous_serials[-10:]
        else:
            device_record["created_at"] = now_ts()
            device_record["previous_serial_numbers"] = []
        inventory["devices"][device_id] = device_record
        self.save_inventory(token, inventory)
        return certificate, device_record

    def revoke_existing_device(self, token, identity, device_id):
        inventory = self.load_inventory(token, identity)
        device = inventory["devices"].get(device_id)
        if not device:
            raise ValueError(f"unknown device_id: {device_id}")
        if device.get("current_serial_number") and device.get("status") == "active":
            self.openbao.revoke_certificate(token, device.get("current_serial_number"))
        device["status"] = "revoked"
        device["revoked_at"] = now_ts()
        device["updated_at"] = now_ts()
        inventory["devices"][device_id] = device
        self.save_inventory(token, inventory)
        return device

    def build_bundle_response(self, identity, certificate, device_record):
        return {
            "identity": self.identity_payload(identity),
            "gateway": {
                "name": self.config.gateway_name,
                "endpoint": self.config.gateway_endpoint,
                "ca_pem": self.config.resolved_gateway_ca_pem(),
            },
            "device": device_record,
            "certificate": certificate,
            "issued_at": now_ts(),
        }

    def enroll(self, identity, payload):
        device_name = str(payload.get("device_name") or "").strip()
        if not device_name:
            raise ValueError("device_name is required")
        requested_gateway_name = str(payload.get("gateway_name") or self.config.gateway_name).strip()
        if requested_gateway_name != self.config.gateway_name:
            raise ValueError(f"unsupported gateway_name: {requested_gateway_name}")
        token = self.openbao.login_kubernetes()
        certificate, device_record = self.upsert_device(
            token,
            identity,
            device_name,
            requested_gateway_name,
            payload.get("requested_ttl_hours"),
            device_id=payload.get("device_id"),
        )
        return self.build_bundle_response(identity, certificate, device_record)

    def renew_device(self, identity, payload):
        device_id = str(payload.get("device_id") or "").strip()
        if not device_id:
            raise ValueError("device_id is required")
        token = self.openbao.login_kubernetes()
        inventory = self.load_inventory(token, identity)
        device = inventory["devices"].get(device_id)
        if not device:
            raise ValueError(f"unknown device_id: {device_id}")
        certificate, device_record = self.upsert_device(
            token,
            identity,
            device.get("device_name", "device"),
            device.get("gateway_name", self.config.gateway_name),
            payload.get("requested_ttl_hours"),
            device_id=device_id,
        )
        return self.build_bundle_response(identity, certificate, device_record)

    def revoke_device(self, identity, payload):
        device_id = str(payload.get("device_id") or "").strip()
        if not device_id:
            raise ValueError("device_id is required")
        token = self.openbao.login_kubernetes()
        device = self.revoke_existing_device(token, identity, device_id)
        return {
            "identity": self.identity_payload(identity),
            "device": device,
            "revoked_at": now_ts(),
        }

    def create_pkce_redirect(self, identity, query):
        action = (query.get("action", ["enroll"])[0] or "enroll").strip()
        if action not in {"enroll", "renew", "revoke", "list"}:
            raise ValueError(f"unsupported action: {action}")
        code_challenge = (query.get("code_challenge", [""])[0] or "").strip()
        if not code_challenge:
            raise ValueError("code_challenge is required")
        code_challenge_method = (query.get("code_challenge_method", ["S256"])[0] or "S256").strip()
        if code_challenge_method != "S256":
            raise ValueError("code_challenge_method must be S256")
        redirect_uri = normalize_redirect_uri((query.get("redirect_uri", [""])[0] or "").strip())
        state = (query.get("state", [""])[0] or "").strip()
        if not state:
            raise ValueError("state is required")
        gateway_name = (query.get("gateway_name", [self.config.gateway_name])[0] or self.config.gateway_name).strip()
        if gateway_name != self.config.gateway_name:
            raise ValueError(f"unsupported gateway_name: {gateway_name}")
        requested_ttl_hours = query.get("requested_ttl_hours", [None])[0]
        device_name = (query.get("device_name", [""])[0] or "").strip()
        device_id = (query.get("device_id", [""])[0] or "").strip()
        if action == "enroll" and not device_name:
            raise ValueError("device_name is required for enroll")
        if action in {"renew", "revoke"} and not device_id:
            raise ValueError("device_id is required for this action")

        token = self.openbao.login_kubernetes()
        code = random_token(24)
        self.openbao.kv_write(
            token,
            self.auth_code_path(code),
            {
                "action": action,
                "code_challenge": code_challenge,
                "code_challenge_method": code_challenge_method,
                "created_at": now_ts(),
                "device_id": device_id,
                "device_name": device_name,
                "expires_at": now_ts() + self.config.pkce_code_ttl_seconds,
                "gateway_name": gateway_name,
                "identity": self.identity_payload(identity),
                "redirect_uri": redirect_uri,
                "requested_ttl_hours": requested_ttl_hours,
                "state": state,
            },
        )
        parsed = urllib.parse.urlparse(redirect_uri)
        existing_query = urllib.parse.parse_qsl(parsed.query, keep_blank_values=True)
        existing_query.extend([("code", code), ("state", state)])
        redirected = parsed._replace(query=urllib.parse.urlencode(existing_query))
        return urllib.parse.urlunparse(redirected)

    def exchange_pkce_token(self, payload):
        code = str(payload.get("code") or "").strip()
        code_verifier = str(payload.get("code_verifier") or "").strip()
        if not code or not code_verifier:
            raise ValueError("code and code_verifier are required")

        token = self.openbao.login_kubernetes()
        try:
            auth_code = self.openbao.kv_read(token, self.auth_code_path(code))
        except OpenBaoError as exc:
            if "404" in str(exc):
                raise PermissionError("invalid authorization code") from exc
            raise
        self.openbao.kv_delete(token, self.auth_code_path(code))

        if not auth_code:
            raise PermissionError("invalid authorization code")
        if auth_code.get("expires_at", 0) < now_ts():
            raise PermissionError("authorization code expired")
        if auth_code.get("code_challenge_method") != "S256":
            raise PermissionError("unsupported code challenge method")
        expected_challenge = auth_code.get("code_challenge", "")
        actual_challenge = pkce_challenge_from_verifier(code_verifier)
        if actual_challenge != expected_challenge:
            raise PermissionError("invalid code verifier")

        identity_data = auth_code.get("identity", {})
        identity = Identity(
            user_id=identity_data.get("user_id", ""),
            email=identity_data.get("email", ""),
            display_name=identity_data.get("display_name", ""),
        )
        action = auth_code.get("action", "enroll")
        if action == "list":
            return self.list_devices(identity)
        if action == "revoke":
            device = self.revoke_existing_device(token, identity, auth_code.get("device_id", ""))
            return {
                "identity": self.identity_payload(identity),
                "device": device,
                "revoked_at": now_ts(),
            }
        if action == "renew":
            inventory = self.load_inventory(token, identity)
            existing = inventory["devices"].get(auth_code.get("device_id", ""))
            if not existing:
                raise ValueError(f"unknown device_id: {auth_code.get('device_id', '')}")
            certificate, device_record = self.upsert_device(
                token,
                identity,
                existing.get("device_name", "device"),
                existing.get("gateway_name", self.config.gateway_name),
                auth_code.get("requested_ttl_hours"),
                device_id=auth_code.get("device_id", ""),
            )
            return self.build_bundle_response(identity, certificate, device_record)
        certificate, device_record = self.upsert_device(
            token,
            identity,
            auth_code.get("device_name", "device"),
            auth_code.get("gateway_name", self.config.gateway_name),
            auth_code.get("requested_ttl_hours"),
            device_id=auth_code.get("device_id", ""),
        )
        return self.build_bundle_response(identity, certificate, device_record)


def main():
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    config = Config.from_env()
    app = EnrollmentApp(config)
    server = ThreadingHTTPServer((config.listen_host, config.listen_port), EnrollmentHandler)
    server.app = app
    LOG.info(
        "listening on %s:%s gateway=%s endpoint=%s",
        config.listen_host,
        config.listen_port,
        config.gateway_name,
        config.gateway_endpoint,
    )
    server.serve_forever()


if __name__ == "__main__":
    main()
