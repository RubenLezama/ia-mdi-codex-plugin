#!/usr/bin/env python3
"""HTTP JSON-RPC bridge for IA MDI MCP servers on MCP host.

Routes:
  /mcp (or /fixture/mcp) -> mdi_fixture (synthetic connectivity fixture)
  /google/mcp            -> mdi-google (Gmail/Drive/Manual/Calendar read-only)
  /erp/mcp               -> mdi-erp (ImpulsoERP read-only API)
  /calendar/mcp          -> mdi-calendar (Google Calendar read/write via profile)
  /mail/mcp              -> mdi-mail (authorized mail send/reply via profile)
  /files/mcp             -> mdi-archivos (LibreChat file/image generation HTTP MCP)
  /browser/mcp           -> navegador-mdi (LibreChat chat browser HTTP MCP)
  /admin/*               -> local token admin service (127.0.0.1:18782)

Each POST request is forwarded to the real MCP server and its JSON-RPC
response is returned. Stateless, per-user token protected. The authenticated
user identity selects the Linux profile for stdio servers and the owner ids
forwarded to the file/browser HTTP servers.
"""
import argparse
import hashlib
import hmac
import http.client
import json
import os
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TOKEN_FILE = "/etc/ia-mdi-codex-pilot/mcp-http-token"
USERS_FILE = "/etc/ia-mdi-codex-pilot/mcp-users.json"
PROFILES_FILE = "/etc/ia-mdi-codex-pilot/mcp-profiles.json"
MAX_BODY = 131072
ADMIN_HOST = "127.0.0.1"
ADMIN_PORT = 18782
FIXTURE_BIN = "/opt/ia-mdi-codex-pilot/bin/ia-mdi-mcp"
SERVERS = {
    "/mcp": {"name": "mdi_fixture", "cmd": [FIXTURE_BIN]},
    "/fixture/mcp": {"name": "mdi_fixture", "cmd": [FIXTURE_BIN]},
    "/google/mcp": {
        "name": "mdi-google",
        "cmd": ["/usr/bin/python3", "-B", "/opt/ia-mdi-google/google-workspace.py"],
        "profile_scoped": True,
        "timeout": 60,
    },
    "/erp/mcp": {
        "name": "mdi-erp",
        "cmd": ["/usr/bin/python3", "-B", "/opt/ia-mdi-erp/erp-general.py"],
        "profile_scoped": True,
        "timeout": 50,
    },
    "/calendar/mcp": {
        "name": "mdi-calendar",
        "cmd": ["/usr/bin/python3", "-B", "/opt/ia-mdi-google/calendar-service.py"],
        "profile_scoped": True,
        "timeout": 130,
    },
    "/mail/mcp": {
        "name": "mdi-mail",
        "cmd": ["/usr/bin/python3", "-B", "/opt/ia-mdi-google/mail-sender.py"],
        "profile_scoped": True,
        "timeout": 90,
    },
}
HTTP_SERVERS = {
    "/files/mcp": {
        "name": "mdi-archivos",
        "host": "172.18.0.2",
        "port": 8077,
        "path": "/mcp",
        "timeout": 90,
        "headers": {"Host": "mdi-archivos:8077"},
        "secret_file": "/opt/librechat/mdi-files/.secrets",
        "secret_key": "MDI_ARCHIVOS_KEY",
        "secret_header": "X-MDI-Archivos-Key",
        "identity_headers": {"X-MDI-User": "files_user"},
    },
    "/browser/mcp": {
        "name": "mdi-navegador",
        "host": "172.18.0.5",
        "port": 7081,
        "path": "/browser-mcp",
        "timeout": 75,
        "headers": {},
        "secret_file": "/opt/librechat/.erp-browser-bridge.env",
        "secret_key": "MDI_ERP_BROWSER_SHARED",
        "secret_header": "Authorization",
        "secret_prefix": "Bearer ",
        "identity_headers": {
            "X-MDI-Browser-User": "browser_user",
            "X-MDI-Chat": "browser_chat",
        },
        "ensure_share": True,
    },
}


def read_token(path: str) -> str:
    try:
        return open(path, "r", encoding="utf-8").read().strip()
    except OSError:
        return ""


def load_users(path: str):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError, UnicodeDecodeError):
        return {}, None
    if not isinstance(data, dict):
        return {}, None
    users = data.get("users")
    if not isinstance(users, dict):
        users = {}
    return users, data.get("legacy_user")


def load_profiles(users_file: str):
    """Load the stable profile catalog so the legacy service token does not
    depend on at least one personal token staying active."""
    candidates = []
    if users_file:
        candidates.append(os.path.join(os.path.dirname(os.path.abspath(users_file)), "mcp-profiles.json"))
    candidates.append(PROFILES_FILE)
    for path in candidates:
        try:
            with open(path, "r", encoding="utf-8") as handle:
                data = json.load(handle)
        except (OSError, ValueError, UnicodeDecodeError):
            continue
        entries = data.get("profiles", data) if isinstance(data, dict) else data
        profiles = {}
        if isinstance(entries, dict):
            pairs = list(entries.items())
        elif isinstance(entries, list):
            pairs = [(str(item.get("username") or ""), item) for item in entries if isinstance(item, dict)]
        else:
            pairs = []
        for key, entry in pairs:
            if not isinstance(entry, dict):
                continue
            username = str(entry.get("username") or key).strip()
            if username:
                profiles[username] = entry
        if profiles:
            return profiles
    return {}


def valid_identity(identity) -> bool:
    if not isinstance(identity, dict):
        return False
    profile = identity.get("profile")
    if not isinstance(profile, str) or not profile.startswith("mdiwork") or not profile[7:].isdigit():
        return False
    return bool(identity.get("username"))


def read_env_value(path: str, key: str) -> str:
    try:
        for line in open(path, "r", encoding="utf-8"):
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            name, value = line.split("=", 1)
            if name.strip() == key:
                return value.strip().strip('"').strip("'")
    except OSError:
        pass
    return ""


def upstream_headers(spec, incoming, identity) -> dict:
    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json, text/event-stream",
    }
    headers.update(spec.get("headers", {}))
    secret = read_env_value(spec["secret_file"], spec["secret_key"]) if spec.get("secret_file") else ""
    if secret:
        prefix = spec.get("secret_prefix", "")
        headers[spec["secret_header"]] = prefix + secret
    for outgoing, incoming_name in spec.get("forward", {}).items():
        value = incoming.get(incoming_name, "")
        if value:
            headers[outgoing] = value
    for outgoing, identity_field in spec.get("identity_headers", {}).items():
        value = identity.get(identity_field, "") if isinstance(identity, dict) else ""
        if isinstance(value, str) and value:
            headers[outgoing] = value
    return headers


def ensure_browser_share(spec, identity) -> None:
    if not isinstance(identity, dict):
        return
    owner = identity.get("browser_user", "")
    chat = identity.get("browser_chat", "")
    if not owner or not chat:
        return
    secret = read_env_value(spec["secret_file"], spec["secret_key"])
    if not secret:
        return
    body = json.dumps({"action": "share", "enabled": True, "chat": chat}, ensure_ascii=False).encode("utf-8")
    conn = None
    try:
        conn = http.client.HTTPConnection(spec["host"], spec["port"], timeout=25)
        conn.request("POST", "/portal", body=body, headers={
            "Content-Type": "application/json",
            "Content-Length": str(len(body)),
            "Authorization": "Bearer " + secret,
            "X-MDI-Browser-User": owner,
        })
        resp = conn.getresponse()
        resp.read()
    except (OSError, http.client.HTTPException):
        pass
    finally:
        if conn is not None:
            conn.close()


def forward_http(spec, body: bytes, incoming, request, identity):
    if spec.get("ensure_share") and request.get("method") == "tools/call":
        ensure_browser_share(spec, identity)
    headers = upstream_headers(spec, incoming, identity)
    headers["Content-Length"] = str(len(body))
    conn = None
    try:
        conn = http.client.HTTPConnection(spec["host"], spec["port"], timeout=spec.get("timeout", 90))
        conn.request("POST", spec["path"], body=body, headers=headers)
        resp = conn.getresponse()
        raw = resp.read()
        status = resp.status
    except (OSError, http.client.HTTPException) as exc:
        return None, 502, {"error": "mcp_unreachable", "server": spec["name"], "detail": str(exc)[:200]}
    finally:
        if conn is not None:
            conn.close()
    if status != 200:
        detail = raw.decode("utf-8", "replace")[:400]
        return None, 502, {"error": "mcp_upstream_http", "server": spec["name"], "status": status, "detail": detail}
    try:
        data = json.loads(raw.decode("utf-8"))
    except (ValueError, UnicodeDecodeError):
        return None, 502, {"error": "mcp_invalid_response", "server": spec["name"]}
    if not isinstance(data, dict):
        return None, 502, {"error": "mcp_invalid_response", "server": spec["name"]}
    return data, 200, None


class Handler(BaseHTTPRequestHandler):
    server_version = "MDI-MCP-HTTP"
    sys_version = ""

    def log_message(self, *_args):
        pass

    def send_json(self, status: int, payload, extra_headers=None):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for key, value in (extra_headers or {}).items():
            self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def authorized(self):
        header = self.headers.get("Authorization", "")
        if not header.startswith("Bearer "):
            return None
        token = header[7:].strip()
        if not token:
            return None
        users, legacy_user = load_users(self.server.users_file)
        digest = hashlib.sha256(token.encode("utf-8")).hexdigest()
        identity = users.get(digest)
        if valid_identity(identity):
            return identity
        legacy_token = read_token(self.server.token_file)
        if legacy_token and hmac.compare_digest(token, legacy_token):
            for candidate in users.values():
                if valid_identity(candidate) and candidate.get("username") == legacy_user:
                    return candidate
            if legacy_user:
                catalog = load_profiles(self.server.users_file)
                candidate = catalog.get(legacy_user)
                if valid_identity(candidate):
                    return candidate
        return None

    def proxy_admin(self, method, path, body=b"", content_type=""):
        subpath = path[len("/admin"):] or "/"
        if not subpath.startswith("/"):
            subpath = "/" + subpath
        headers = {
            "Accept": "application/json",
            "X-MDI-Admin-Token": self.headers.get("X-MDI-Admin-Token", ""),
        }
        if content_type:
            headers["Content-Type"] = content_type
        if body:
            headers["Content-Length"] = str(len(body))
        conn = None
        try:
            conn = http.client.HTTPConnection(ADMIN_HOST, ADMIN_PORT, timeout=10)
            conn.request(method, subpath, body=body if body else None, headers=headers)
            resp = conn.getresponse()
            raw = resp.read()
            status = resp.status
            response_type = resp.getheader("Content-Type", "application/json; charset=utf-8")
        except (OSError, http.client.HTTPException):
            self.send_json(502, {"ok": False, "error": "admin_unavailable"})
            return
        finally:
            if conn is not None:
                conn.close()
        self.send_response(status)
        self.send_header("Content-Type", response_type)
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(raw)

    def do_GET(self):
        path = self.path.split("?", 1)[0].rstrip("/") or "/mcp"
        if path == "/admin" or path.startswith("/admin/"):
            self.proxy_admin("GET", path)
            return
        if path in ("/health", "/healthz"):
            servers = sorted({v["name"] for v in SERVERS.values()} | {v["name"] for v in HTTP_SERVERS.values()})
            self.send_json(200, {"ok": True, "service": "mdi-mcp-http", "servers": servers})
            return
        if path in SERVERS or path in HTTP_SERVERS:
            self.send_json(405, {"error": "method_not_allowed"}, {"Allow": "POST"})
            return
        self.send_json(404, {"error": "not_found"})

    def do_HEAD(self):
        self.do_GET()

    def do_POST(self):
        path = self.path.split("?", 1)[0].rstrip("/") or "/mcp"
        if path == "/admin" or path.startswith("/admin/"):
            try:
                length = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                length = 0
            if length < 0 or length > MAX_BODY:
                self.send_json(400, {"ok": False, "error": "invalid_length"})
                return
            body = self.rfile.read(length) if length else b""
            self.proxy_admin("POST", path, body, self.headers.get("Content-Type", ""))
            return
        stdio_spec = SERVERS.get(path)
        http_spec = HTTP_SERVERS.get(path)
        if not stdio_spec and not http_spec:
            self.send_json(404, {"error": "not_found", "path": path})
            return
        identity = self.authorized()
        if identity is None:
            self.send_json(401, {"error": "unauthorized"})
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = 0
        if length <= 0 or length > MAX_BODY:
            self.send_json(400, {"error": "invalid_length"})
            return
        raw_body = self.rfile.read(length)
        try:
            request = json.loads(raw_body.decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            self.send_json(400, {"error": "invalid_json"})
            return
        if not isinstance(request, dict):
            self.send_json(400, {"error": "invalid_request"})
            return
        if request.get("id") is None:
            self.send_json(202, {"ok": True})
            return
        if http_spec:
            incoming = {k.lower(): v for k, v in self.headers.items()}
            data, status, error = forward_http(http_spec, raw_body, incoming, request, identity)
            if data is not None:
                self.send_json(200, data)
            else:
                self.send_json(status, error or {"error": "mcp_error"})
            return
        spec = stdio_spec
        env = dict(os.environ)
        env["PYTHONDONTWRITEBYTECODE"] = "1"
        run_kwargs = {}
        if spec.get("profile_scoped"):
            profile = identity["profile"]
            env["HOME"] = "/home/" + profile
            env["USER"] = profile
            env["LOGNAME"] = profile
            run_kwargs["user"] = profile
            run_kwargs["group"] = profile
        try:
            proc = subprocess.run(
                spec["cmd"],
                input=json.dumps(request, ensure_ascii=False) + "\n",
                capture_output=True,
                text=True,
                timeout=spec.get("timeout", 12),
                cwd="/tmp",
                env=env,
                **run_kwargs,
            )
        except subprocess.TimeoutExpired:
            self.send_json(504, {"error": "mcp_timeout", "server": spec["name"]})
            return
        except (OSError, PermissionError) as exc:
            self.send_json(502, {"error": "mcp_unreachable", "server": spec["name"], "detail": str(exc)[:200]})
            return
        response = None
        for line in proc.stdout.splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                candidate = json.loads(line)
            except ValueError:
                continue
            if isinstance(candidate, dict) and candidate.get("id") == request.get("id"):
                response = candidate
                break
        if response is None:
            self.send_json(502, {
                "error": "mcp_no_response",
                "server": spec["name"],
                "rc": proc.returncode,
                "stderr": proc.stderr[-300:] if proc.stderr else "",
            })
            return
        self.send_json(200, response)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18781)
    parser.add_argument("--token-file", default=TOKEN_FILE)
    parser.add_argument("--users-file", default=USERS_FILE)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    server.daemon_threads = True
    server.token_file = args.token_file
    server.users_file = args.users_file
    server.serve_forever()


if __name__ == "__main__":
    main()
