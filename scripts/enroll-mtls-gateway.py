#!/usr/bin/env python3
import argparse
import json
import os
import secrets
import stat
import sys
import threading
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


def pkce_challenge(verifier):
    import base64
    import hashlib

    digest = hashlib.sha256(verifier.encode("utf-8")).digest()
    return base64.urlsafe_b64encode(digest).decode("utf-8").rstrip("=")


class CallbackState:
    def __init__(self):
        self.event = threading.Event()
        self.code = None
        self.state = None
        self.error = None


def callback_handler_factory(callback_state):
    class CallbackHandler(BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            return

        def do_GET(self):
            parsed = urllib.parse.urlparse(self.path)
            params = urllib.parse.parse_qs(parsed.query, keep_blank_values=False)
            callback_state.code = (params.get("code", [None])[0] or None)
            callback_state.state = (params.get("state", [None])[0] or None)
            callback_state.error = (params.get("error", [None])[0] or None)
            callback_state.event.set()
            body = b"OpenShell enrollment completed. You can close this tab.\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

    return CallbackHandler


def start_callback_server():
    callback_state = CallbackState()
    server = ThreadingHTTPServer(("127.0.0.1", 0), callback_handler_factory(callback_state))
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    return server, callback_state


def make_request(url, payload):
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            raw = response.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace").strip()
        message = body[:400] if body else f"HTTP {exc.code}"
        raise SystemExit(f"enrollment token exchange failed: {message}") from exc
    except urllib.error.URLError as exc:
        raise SystemExit(f"enrollment token exchange failed: {exc}") from exc

    try:
        return json.loads(raw)
    except json.JSONDecodeError as exc:
        preview = raw.strip()[:400] or "<empty response>"
        raise SystemExit(f"enrollment token exchange returned non-JSON: {preview}") from exc


def load_json(path):
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path, payload):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def metadata_path_for_gateway(gateway_name):
    return (
        Path(os.getenv("XDG_CONFIG_HOME", str(Path.home() / ".config")))
        / "openshell"
        / "gateways"
        / gateway_name
        / "metadata.json"
    )


def write_bundle(gateway_name, response, gateway_ca_path=None):
    config_root = Path(os.getenv("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "openshell"
    gateway_dir = config_root / "gateways" / gateway_name
    mtls_dir = gateway_dir / "mtls"
    metadata_path = gateway_dir / "metadata.json"
    existing_metadata = load_json(metadata_path)

    gateway = response["gateway"]
    certificate = response["certificate"]
    device = response["device"]

    gateway_ca_pem = (gateway.get("ca_pem") or "").strip()
    if not gateway_ca_pem and gateway_ca_path:
        gateway_ca_pem = Path(gateway_ca_path).read_text(encoding="utf-8").strip()
    existing_ca = mtls_dir / "ca.crt"
    if not gateway_ca_pem and existing_ca.exists():
        gateway_ca_pem = existing_ca.read_text(encoding="utf-8").strip()
    if not gateway_ca_pem:
        raise SystemExit(
            "missing gateway CA bundle: set OPENSHELL_GATEWAY_CA_PATH or reuse an existing registration before enrolling"
        )

    mtls_dir.mkdir(parents=True, exist_ok=True)
    (mtls_dir / "ca.crt").write_text(gateway_ca_pem + "\n", encoding="utf-8")
    (mtls_dir / "tls.crt").write_text(certificate["certificate_pem"].strip() + "\n", encoding="utf-8")
    tls_key_path = mtls_dir / "tls.key"
    tls_key_path.write_text(certificate["private_key_pem"].strip() + "\n", encoding="utf-8")
    tls_key_path.chmod(stat.S_IRUSR | stat.S_IWUSR)

    parsed = urllib.parse.urlparse(gateway["endpoint"])
    metadata = dict(existing_metadata)
    metadata.update(
        {
            "name": gateway["name"],
            "gateway_endpoint": gateway["endpoint"],
            "is_remote": True,
            "gateway_port": parsed.port or 443,
            "remote_host": parsed.hostname or gateway["endpoint"],
            "resolved_host": parsed.hostname or gateway["endpoint"],
            "auth_mode": "mtls",
            "enrollment_source": "openshell-enrollment-api-pkce",
            "certificate_serial_number": certificate.get("serial_number", ""),
            "certificate_expires_at": certificate.get("expires_at"),
            "certificate_common_name": certificate.get("common_name", ""),
            "device_id": device.get("device_id", ""),
            "device_name": device.get("device_name", ""),
            "device_status": device.get("status", "active"),
        }
    )
    write_json(metadata_path, metadata)
    config_root.mkdir(parents=True, exist_ok=True)
    (config_root / "active_gateway").write_text(gateway["name"] + "\n", encoding="utf-8")


def revoke_local_material(gateway_name, response):
    config_root = Path(os.getenv("XDG_CONFIG_HOME", str(Path.home() / ".config"))) / "openshell"
    gateway_dir = config_root / "gateways" / gateway_name
    mtls_dir = gateway_dir / "mtls"
    metadata_path = gateway_dir / "metadata.json"
    metadata = load_json(metadata_path)
    device = response.get("device", {})
    if metadata.get("device_id") == device.get("device_id"):
        for name in ("tls.crt", "tls.key"):
            target = mtls_dir / name
            if target.exists():
                target.unlink()
    if metadata:
        metadata["device_status"] = device.get("status", metadata.get("device_status", "revoked"))
        metadata["revoked_at"] = response.get("revoked_at")
        write_json(metadata_path, metadata)


def maybe_open_browser(url):
    if webbrowser.open(url, new=1):
        return
    print(url)


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", nargs="?", default="enroll", choices=["enroll", "renew", "revoke", "list"])
    parser.add_argument("--gateway-name", default=os.getenv("GATEWAY_NAME", "cancilico-host"))
    parser.add_argument("--device-name", default=os.getenv("DEVICE_NAME", os.uname().nodename))
    parser.add_argument("--device-id", default=os.getenv("DEVICE_ID", ""))
    parser.add_argument("--requested-ttl-hours", type=int, default=int(os.getenv("REQUESTED_TTL_HOURS", "720")))
    parser.add_argument("--base-url", default=os.getenv("ENROLLMENT_BASE_URL", "https://openshell-enroll.cancilico.dev"))
    parser.add_argument("--gateway-ca-path", default=os.getenv("OPENSHELL_GATEWAY_CA_PATH", ""))
    parser.add_argument("--timeout-seconds", type=int, default=int(os.getenv("OPENSHELL_ENROLL_TIMEOUT_SECONDS", "300")))
    parser.add_argument("--print-url-only", action="store_true")
    return parser.parse_args()


def main():
    args = parse_args()
    callback_server, callback_state = start_callback_server()
    redirect_uri = f"http://127.0.0.1:{callback_server.server_port}/callback"
    code_verifier = secrets.token_urlsafe(48)
    state = secrets.token_urlsafe(24)
    query = {
        "action": args.action,
        "code_challenge": pkce_challenge(code_verifier),
        "code_challenge_method": "S256",
        "gateway_name": args.gateway_name,
        "redirect_uri": redirect_uri,
        "state": state,
    }
    if args.action == "enroll":
        query["device_name"] = args.device_name
        query["requested_ttl_hours"] = str(args.requested_ttl_hours)
    if args.action == "renew":
        query["device_id"] = args.device_id or load_json(metadata_path_for_gateway(args.gateway_name)).get("device_id", "")
        query["requested_ttl_hours"] = str(args.requested_ttl_hours)
    if args.action == "revoke":
        query["device_id"] = args.device_id or load_json(metadata_path_for_gateway(args.gateway_name)).get("device_id", "")
    if args.action in {"renew", "revoke"} and not query.get("device_id"):
        callback_server.shutdown()
        raise SystemExit("missing device_id; enroll first or pass --device-id")
    authorize_url = args.base_url.rstrip("/") + "/v1/pkce/authorize?" + urllib.parse.urlencode(query)
    if args.print_url_only:
        callback_server.shutdown()
        print(authorize_url)
        return 0

    try:
        maybe_open_browser(authorize_url)
        if not callback_state.event.wait(args.timeout_seconds):
            raise SystemExit("timed out waiting for browser callback")
        if callback_state.error:
            raise SystemExit(callback_state.error)
        if callback_state.state != state:
            raise SystemExit("state mismatch")
        if not callback_state.code:
            raise SystemExit("missing authorization code")

        token_url = args.base_url.rstrip("/") + "/v1/pkce/token"
        response = make_request(token_url, {"code": callback_state.code, "code_verifier": code_verifier})
    finally:
        callback_server.shutdown()

    if args.action in {"enroll", "renew"}:
        write_bundle(args.gateway_name, response, gateway_ca_path=args.gateway_ca_path or None)
        print(f"{args.action}ed mTLS gateway {args.gateway_name}")
        return 0
    if args.action == "revoke":
        revoke_local_material(args.gateway_name, response)
        print(f"revoked device {response['device']['device_id']}")
        return 0
    print(json.dumps(response, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    sys.exit(main())
