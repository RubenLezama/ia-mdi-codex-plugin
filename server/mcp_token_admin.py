#!/usr/bin/env python3
"""HTTP admin service for issuing, listing and revoking IA MDI bearer tokens.

Runs on MCP host behind the existing reverse SSH tunnel. The ERP reaches it
through mcp_http.py under /admin/* and authenticates with X-MDI-Admin-Token.
The plaintext token is returned only once by /issue; mcp-users.json keeps
only its SHA-256 hash.
"""

from __future__ import annotations

import argparse
import datetime as dt
import fcntl
import hashlib
import hmac
import json
import os
import pwd
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import re
import secrets
import shutil
import uuid

DEFAULT_USERS = "/etc/ia-mdi-codex-pilot/mcp-users.json"
DEFAULT_PROFILES = "/etc/ia-mdi-codex-pilot/mcp-profiles.json"
DEFAULT_TOKENS = "/root/ia-mdi-codex-tokens.txt"
DEFAULT_SECRET = "/etc/ia-mdi-codex-pilot/token-admin-token"
DEFAULT_LOCK = "/etc/ia-mdi-codex-pilot/.token-admin.lock"
MAX_BODY = 16384


def read_secret(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8").strip()
    except OSError:
        return ""


def clean_text(value: object, limit: int) -> str:
    text = str(value or "").strip()
    if len(text) > limit:
        raise ValueError("text_too_long")
    if any(ord(ch) < 32 or ord(ch) == 127 for ch in text):
        raise ValueError("invalid_characters")
    return text


class TokenStore:
    def __init__(self, users_path: Path, tokens_path: Path, lock_path: Path, profiles_path: Path | None = None):
        self.users_path = users_path
        self.tokens_path = tokens_path
        self.lock_path = lock_path
        self.profiles_path = profiles_path or users_path.with_name("mcp-profiles.json")

    def _lock(self):
        self.lock_path.parent.mkdir(parents=True, exist_ok=True)
        handle = self.lock_path.open("a+", encoding="utf-8")
        os.chmod(self.lock_path, 0o600)
        fcntl.flock(handle.fileno(), fcntl.LOCK_EX)
        return handle

    def _load_users(self) -> dict:
        if not self.users_path.exists():
            return {"users": {}}
        data = json.loads(self.users_path.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            raise ValueError("invalid_store")
        users = data.get("users")
        if not isinstance(users, dict):
            data["users"] = {}
        return data

    def _save_users(self, data: dict) -> None:
        tmp = self.users_path.with_name(self.users_path.name + ".tmp")
        tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        os.chmod(tmp, 0o600)
        os.replace(tmp, self.users_path)

    def _backup(self, path: Path) -> None:
        if not path.exists():
            return
        stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%d-%H%M%S-%f")
        dst = path.with_name(f"{path.name}.bak-{stamp}")
        shutil.copy2(path, dst)
        os.chmod(dst, 0o600)

    def _load_catalog(self) -> dict[str, dict]:
        if not self.profiles_path or not self.profiles_path.exists():
            return {}
        try:
            data = json.loads(self.profiles_path.read_text(encoding="utf-8"))
        except (OSError, ValueError, UnicodeDecodeError):
            return {}
        entries = data.get("profiles", data) if isinstance(data, dict) else data
        catalog: dict[str, dict] = {}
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
            if not username:
                continue
            catalog[username] = {
                "username": username,
                "email": str(entry.get("email") or ""),
                "profile": str(entry.get("profile") or ""),
                "files_user": str(entry.get("files_user") or ""),
                "browser_user": str(entry.get("browser_user") or ""),
                "browser_chat": str(entry.get("browser_chat") or ""),
                "erp_user_id": int(entry.get("erp_user_id") or 0),
                "erp_username": str(entry.get("erp_username") or ""),
                "display_name": str(entry.get("display_name") or ""),
            }
        return catalog

    def _save_catalog(self, catalog: dict[str, dict]) -> None:
        payload = {"profiles": {
            username: {
                "username": username,
                "email": template.get("email", ""),
                "profile": template.get("profile", ""),
                "files_user": template.get("files_user", ""),
                "browser_user": template.get("browser_user", ""),
                "browser_chat": template.get("browser_chat", ""),
                "erp_user_id": int(template.get("erp_user_id") or 0),
                "erp_username": template.get("erp_username", ""),
                "display_name": template.get("display_name", ""),
            }
            for username, template in sorted(catalog.items())
        }}
        self.profiles_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.profiles_path.with_name(self.profiles_path.name + ".tmp")
        tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        os.chmod(tmp, 0o600)
        self._backup(self.profiles_path)
        os.replace(tmp, self.profiles_path)

    def _identity_template(self, data: dict, username: str) -> dict | None:
        catalog_entry = self._load_catalog().get(username)
        if catalog_entry is not None:
            return dict(catalog_entry)
        users = data.get("users")
        if not isinstance(users, dict):
            return None
        for identity in users.values():
            if isinstance(identity, dict) and identity.get("username") == username:
                return {
                    key: value
                    for key, value in identity.items()
                    if key not in ("label", "issued_by", "created_at", "source")
                }
        return None

    def profiles(self) -> list[dict]:
        data = self._load_users()
        users = data.get("users", {})
        counts: dict[str, int] = {}
        for identity in users.values():
            if not isinstance(identity, dict):
                continue
            username = str(identity.get("username") or "").strip()
            if username:
                counts[username] = counts.get(username, 0) + 1
        found: dict[str, dict] = {}
        for username, template in self._load_catalog().items():
            found[username] = {
                "username": username,
                "email": template.get("email", ""),
                "profile": template.get("profile", ""),
                "tokens": counts.get(username, 0),
                "erp_user_id": int(template.get("erp_user_id") or 0),
                "erp_username": template.get("erp_username", ""),
                "display_name": template.get("display_name", ""),
            }
        for identity in users.values():
            if not isinstance(identity, dict):
                continue
            username = str(identity.get("username") or "").strip()
            if not username or username in found:
                continue
            found[username] = {
                "username": username,
                "email": str(identity.get("email") or ""),
                "profile": str(identity.get("profile") or ""),
                "tokens": counts.get(username, 0),
            }
        return [found[name] for name in sorted(found)]

    def _parse_sections(self) -> tuple[list[str], list[list[str]]]:
        text = self.tokens_path.read_text(encoding="utf-8") if self.tokens_path.exists() else ""
        preamble: list[str] = []
        sections: list[list[str]] = []
        current: list[str] | None = None
        for line in text.splitlines():
            stripped = line.strip()
            if stripped.startswith("[") and stripped.endswith("]"):
                if current is not None:
                    sections.append(current)
                current = [line]
            elif current is None:
                preamble.append(line)
            else:
                current.append(line)
        if current is not None:
            sections.append(current)
        return preamble, sections

    @staticmethod
    def _section_token(section: list[str]) -> str:
        for line in section[1:]:
            if "=" not in line:
                continue
            key, value = line.split("=", 1)
            if key.strip().lower() == "token":
                return value.strip()
        return ""

    def _write_sections(self, preamble: list[str], sections: list[list[str]]) -> None:
        pre = "\n".join(preamble).rstrip()
        body = "\n\n".join("\n".join(sec).rstrip() for sec in sections)
        content = (pre + "\n\n" if pre else "") + body + ("\n" if body else "")
        tmp = self.tokens_path.with_name(self.tokens_path.name + ".tmp")
        tmp.write_text(content, encoding="utf-8")
        os.chmod(tmp, 0o600)
        os.replace(tmp, self.tokens_path)

    def _append_token_section(self, identity: dict, label: str, token: str) -> str:
        preamble, sections = self._parse_sections()
        username = str(identity.get("username") or "token")
        slug = re.sub(r"[^A-Za-z0-9._-]+", "-", label).strip("-") or "token"
        stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%d-%H%M%S")
        section = f"{username}-{slug}-{stamp}"
        sections.append([
            f"[{section}]",
            f"email = {identity.get('email', '')}",
            f"profile = {identity.get('profile', '')}",
            f"token = {token}",
        ])
        self._write_sections(preamble, sections)
        return section

    def _remove_token_hash(self, target_hash: str) -> int:
        preamble, sections = self._parse_sections()
        kept: list[list[str]] = []
        removed = 0
        for sec in sections:
            token = self._section_token(sec)
            if token and hashlib.sha256(token.encode("utf-8")).hexdigest() == target_hash:
                removed += 1
                continue
            kept.append(sec)
        self._write_sections(preamble, kept)
        return removed

    def list_tokens(self) -> list[dict]:
        data = self._load_users()
        users = data.get("users", {})
        tokens: list[dict] = []
        for digest, identity in users.items():
            if not isinstance(identity, dict):
                continue
            tokens.append({
                "hash_prefix": digest[:16],
                "username": str(identity.get("username") or ""),
                "email": str(identity.get("email") or ""),
                "profile": str(identity.get("profile") or ""),
                "label": str(identity.get("label") or ""),
                "issued_by": str(identity.get("issued_by") or ""),
                "created_at": str(identity.get("created_at") or ""),
            })
        tokens.sort(key=lambda item: (item["created_at"], item["hash_prefix"]), reverse=True)
        return tokens

    @staticmethod
    def _available_profiles() -> list[str]:
        names = set()
        try:
            names = {
                entry.pw_name
                for entry in pwd.getpwall()
                if re.fullmatch(r"mdiwork\d+", entry.pw_name)
            }
        except (KeyError, OSError):
            names = set()
        if not names:
            names = {f"mdiwork{number:02d}" for number in range(1, 13)}
        return sorted(names, key=lambda name: (int(name[7:]), name))

    def create_profile(self, erp_user_id: int, erp_username: str, email: str, display_name: str) -> dict:
        erp_username = clean_text(erp_username, 80)
        email = clean_text(email, 120)
        display_name = clean_text(display_name, 120) or erp_username
        if erp_user_id <= 0 or not erp_username:
            raise ValueError("invalid_employee")
        lock = self._lock()
        try:
            catalog = self._load_catalog()
            for existing in catalog.values():
                if int(existing.get("erp_user_id") or 0) == erp_user_id:
                    raise ValueError("already_linked")
                if not int(existing.get("erp_user_id") or 0) and str(existing.get("username") or "").lower() == erp_username.lower():
                    raise ValueError("already_linked")
            used_profiles = {str(item.get("profile") or "") for item in catalog.values()}
            chosen_profile = ""
            for candidate in self._available_profiles():
                if candidate not in used_profiles:
                    chosen_profile = candidate
                    break
            if not chosen_profile:
                raise ValueError("no_free_profile")
            slug = re.sub(r"[^A-Za-z0-9._-]+", "-", erp_username).strip("-").lower() or f"user{erp_user_id}"
            slug = slug[:48].strip("-") or f"user{erp_user_id}"
            username = slug
            suffix = 2
            while username in catalog:
                username = f"{slug}-{erp_user_id}" if suffix == 2 and f"{slug}-{erp_user_id}" not in catalog else f"{slug}-{suffix}"
                username = username[:64].rstrip("-")
                suffix += 1
            seed = f"ia-mdi-profile:{chosen_profile}:{username}"
            owner_id = hashlib.sha256(seed.encode("utf-8")).hexdigest()[:24]
            browser_chat = str(uuid.uuid5(uuid.NAMESPACE_URL, f"ia-mdi-browser-chat:{username}"))
            entry = {
                "username": username,
                "email": email,
                "profile": chosen_profile,
                "files_user": owner_id,
                "browser_user": owner_id,
                "browser_chat": browser_chat,
                "erp_user_id": erp_user_id,
                "erp_username": erp_username,
                "display_name": display_name,
            }
            catalog[username] = entry
            self._save_catalog(catalog)
            return {"ok": True, "profile": {**entry, "tokens": 0}}
        finally:
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
            lock.close()

    def remove_profile(self, username: str) -> dict:
        username = username.strip()
        if not re.fullmatch(r"[A-Za-z0-9._-]{1,64}", username):
            raise ValueError("invalid_username")
        lock = self._lock()
        try:
            catalog = self._load_catalog()
            if username not in catalog:
                raise ValueError("unknown_profile")
            del catalog[username]
            self._save_catalog(catalog)
            data = self._load_users()
            users = data.get("users", {})
            removed_hashes = [h for h, identity in users.items() if isinstance(identity, dict) and str(identity.get("username") or "") == username]
            if removed_hashes:
                self._backup(self.users_path)
                self._backup(self.tokens_path)
                for digest in removed_hashes:
                    users.pop(digest, None)
                self._save_users(data)
                for digest in removed_hashes:
                    self._remove_token_hash(digest)
            return {"ok": True, "removed": username, "tokens_revoked": len(removed_hashes)}
        finally:
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
            lock.close()

    def issue(self, username: str, label: str, issued_by: str) -> dict:
        username = username.strip()
        label = clean_text(label, 80)
        issued_by = clean_text(issued_by, 80)
        if not re.fullmatch(r"[A-Za-z0-9._-]{1,64}", username):
            raise ValueError("invalid_username")
        lock = self._lock()
        try:
            data = self._load_users()
            base = self._identity_template(data, username)
            if base is None:
                raise ValueError("unknown_profile")
            if not re.fullmatch(r"mdiwork\d+", str(base.get("profile") or "")):
                raise ValueError("invalid_profile_template")
            base["username"] = username
            token = secrets.token_urlsafe(32)
            digest = hashlib.sha256(token.encode("utf-8")).hexdigest()
            base["created_at"] = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
            base["label"] = label
            base["issued_by"] = issued_by
            base["source"] = "erp"
            data.setdefault("users", {})[digest] = base
            self._backup(self.users_path)
            self._backup(self.tokens_path)
            self._save_users(data)
            section = self._append_token_section(base, label, token)
            return {
                "ok": True,
                "token": token,
                "hash_prefix": digest[:16],
                "username": username,
                "email": base.get("email", ""),
                "profile": base.get("profile", ""),
                "label": label,
                "issued_by": issued_by,
                "created_at": base["created_at"],
                "section": section,
            }
        finally:
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
            lock.close()

    def revoke(self, raw_hash: str) -> dict:
        raw_hash = raw_hash.strip().lower()
        if not re.fullmatch(r"[a-f0-9]{12,64}", raw_hash):
            raise ValueError("invalid_hash")
        lock = self._lock()
        try:
            data = self._load_users()
            users = data.get("users", {})
            matches = [h for h in users if h.startswith(raw_hash)]
            if not matches:
                return {"ok": True, "revoked": 0}
            if len(matches) > 1:
                raise ValueError("ambiguous_hash")
            target = matches[0]
            identity = users.get(target) or {}
            self._backup(self.users_path)
            self._backup(self.tokens_path)
            del users[target]
            self._save_users(data)
            removed_sections = self._remove_token_hash(target)
            return {
                "ok": True,
                "revoked": 1,
                "hash_prefix": target[:16],
                "username": str(identity.get("username") or ""),
                "removed_sections": removed_sections,
            }
        finally:
            fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
            lock.close()


class Handler(BaseHTTPRequestHandler):
    server_version = "MDI-Token-Admin"
    sys_version = ""

    def log_message(self, *_args):
        pass

    def send_json(self, status: int, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def authorized(self) -> bool:
        expected = read_secret(self.server.secret_path)
        provided = self.headers.get("X-MDI-Admin-Token", "").strip()
        return (
            bool(expected)
            and len(provided) == len(expected)
            and hmac.compare_digest(expected.encode("utf-8"), provided.encode("utf-8"))
        )

    def read_json(self) -> dict:
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = 0
        if length <= 0 or length > MAX_BODY:
            raise ValueError("invalid_body_length")
        raw = self.rfile.read(length)
        try:
            parsed = json.loads(raw.decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            raise ValueError("invalid_json")
        if not isinstance(parsed, dict):
            raise ValueError("json_object_required")
        return parsed

    def do_GET(self) -> None:
        path = self.path.split("?", 1)[0].rstrip("/")
        if path == "/health":
            self.send_json(200, {"ok": True, "service": "mdi-token-admin"})
            return
        if not self.authorized():
            self.send_json(401, {"ok": False, "error": "unauthorized"})
            return
        if path in ("", "/profiles"):
            self.send_json(200, {"ok": True, "profiles": self.server.store.profiles()})
            return
        if path == "/tokens":
            self.send_json(200, {"ok": True, "tokens": self.server.store.list_tokens()})
            return
        if path == "/overview":
            self.send_json(200, {
                "ok": True,
                "profiles": self.server.store.profiles(),
                "tokens": self.server.store.list_tokens(),
            })
            return
        self.send_json(404, {"ok": False, "error": "not_found"})

    def do_HEAD(self) -> None:
        self.do_GET()

    def do_POST(self) -> None:
        path = self.path.split("?", 1)[0].rstrip("/")
        if not self.authorized():
            self.send_json(401, {"ok": False, "error": "unauthorized"})
            return
        try:
            payload = self.read_json()
            if path == "/issue":
                result = self.server.store.issue(
                    str(payload.get("username", "")),
                    str(payload.get("label", "")),
                    str(payload.get("issued_by", "")),
                )
            elif path == "/revoke":
                hash_value = str(payload.get("hash") or payload.get("hash_prefix") or "")
                result = self.server.store.revoke(hash_value)
            elif path == "/profile/create":
                result = self.server.store.create_profile(
                    int(payload.get("erp_user_id") or 0),
                    str(payload.get("erp_username") or ""),
                    str(payload.get("email") or ""),
                    str(payload.get("display_name") or ""),
                )
            elif path == "/profile/remove":
                result = self.server.store.remove_profile(str(payload.get("username") or ""))
            else:
                self.send_json(404, {"ok": False, "error": "not_found"})
                return
            self.send_json(200, result)
        except ValueError as exc:
            self.send_json(400, {"ok": False, "error": str(exc)})
        except Exception as exc:  # pragma: no cover - defensive API boundary
            self.send_json(500, {"ok": False, "error": "internal_error", "detail": str(exc)[:160]})


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18782)
    parser.add_argument("--users-file", default=DEFAULT_USERS)
    parser.add_argument("--profiles-file", default=DEFAULT_PROFILES)
    parser.add_argument("--tokens-file", default=DEFAULT_TOKENS)
    parser.add_argument("--secret-file", default=DEFAULT_SECRET)
    parser.add_argument("--lock-file", default=DEFAULT_LOCK)
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), Handler)
    server.daemon_threads = True
    server.secret_path = Path(args.secret_file)
    server.store = TokenStore(Path(args.users_file), Path(args.tokens_file), Path(args.lock_file), Path(args.profiles_file))
    server.serve_forever()


if __name__ == "__main__":
    main()
