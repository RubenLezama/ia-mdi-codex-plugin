#!/usr/bin/env python3
"""Admin helper for issuing and revoking IA MDI MCP bearer tokens on MCP host."""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import secrets
import shutil
import sys

USERS_PATH = Path("/etc/ia-mdi-codex-pilot/mcp-users.json")
TOKENS_PATH = Path("/root/ia-mdi-codex-tokens.txt")


def backup(path: Path) -> None:
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%d-%H%M%S")
    shutil.copy2(path, path.with_name(f"{path.name}.bak-{stamp}"))


def load_users() -> dict:
    return json.loads(USERS_PATH.read_text(encoding="utf-8"))


def save_users(data: dict) -> None:
    USERS_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.chmod(USERS_PATH, 0o600)


def list_profiles(data: dict) -> list[str]:
    names = set()
    for identity in data.get("users", {}).values():
        if isinstance(identity, dict) and identity.get("username"):
            names.add(str(identity["username"]))
    return sorted(names)


def issue(username: str, label: str) -> str:
    data = load_users()
    users = data.get("users", {})
    base = None
    for identity in users.values():
        if isinstance(identity, dict) and identity.get("username") == username:
            base = dict(identity)
            break
    if base is None:
        raise SystemExit(f"Perfil desconocido: {username}. Disponibles: {', '.join(list_profiles(data))}")

    backup(USERS_PATH)
    backup(TOKENS_PATH)

    token = secrets.token_urlsafe(32)
    digest = hashlib.sha256(token.encode("utf-8")).hexdigest()
    base["created_at"] = dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")
    users[digest] = base
    save_users(data)

    section = label or f"{username}-{dt.datetime.now(dt.timezone.utc).strftime('%Y%m%d-%H%M%S')}"
    lines = [
        f"[{section}]",
        f"email = {base.get('email', '')}",
        f"profile = {base.get('profile', '')}",
        f"token = {token}",
    ]
    with TOKENS_PATH.open("a", encoding="utf-8") as handle:
        handle.write("\n" + "\n".join(lines) + "\n")
    os.chmod(TOKENS_PATH, 0o600)
    return token


def revoke_prefix(prefix: str) -> int:
    if len(prefix) < 8:
        raise SystemExit("Usa al menos 8 caracteres del prefijo del hash.")
    data = load_users()
    users = data.get("users", {})
    matches = [h for h in users if h.startswith(prefix)]
    if not matches:
        raise SystemExit("No hay ningún hash que empiece por ese prefijo.")
    if len(matches) > 1:
        raise SystemExit(f"Prefijo ambiguo ({len(matches)} coincidencias); usa más caracteres.")
    backup(USERS_PATH)
    del users[matches[0]]
    save_users(data)
    return len(matches)


def main() -> None:
    parser = argparse.ArgumentParser(description="Emite o revoca tokens MCP de IA MDI.")
    sub = parser.add_subparsers(dest="command", required=True)

    p_issue = sub.add_parser("issue", help="Emite un token nuevo para un perfil")
    p_issue.add_argument("username", help="Perfil: perfil1, perfil2, perfil3...")
    p_issue.add_argument("--label", help="Etiqueta para /root/ia-mdi-codex-tokens.txt")

    p_list = sub.add_parser("list", help="Lista perfiles disponibles")

    p_revoke = sub.add_parser("revoke", help="Revoca un token por prefijo de hash SHA-256")
    p_revoke.add_argument("hash_prefix")

    args = parser.parse_args()
    if os.geteuid() != 0:
        raise SystemExit("Ejecuta como root.")

    if args.command == "issue":
        print(issue(args.username, args.label))
    elif args.command == "list":
        data = load_users()
        print("\n".join(list_profiles(data)))
    elif args.command == "revoke":
        count = revoke_prefix(args.hash_prefix)
        print(f"Revocados: {count}")


if __name__ == "__main__":
    main()
