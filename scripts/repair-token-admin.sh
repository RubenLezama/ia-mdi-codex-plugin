#!/usr/bin/env bash
# Repair the IA MDI token admin service on MCP host (run as root).
#
# 1. Updates mcp_token_admin.py so profiles come from a stable catalog file
#    instead of being derived only from active tokens.
# 2. Rebuilds /etc/ia-mdi-codex-pilot/mcp-profiles.json from the safest
#    profile templates found in mcp-users.json and its backups (no tokens
#    are restored or copied).
# 3. Restarts mdi-token-admin.service and checks the profile list.
set -euo pipefail

[ "$(id -u)" = "0" ] || { echo "Run this script as root on MCP host." >&2; exit 1; }

RAW_BASE="${IA_MDI_RAW_BASE:-https://raw.githubusercontent.com/RubenLezama/ia-mdi-codex-plugin/main}"
ADMIN_PY="${IA_MDI_ADMIN_PY:-/opt/ia-mdi-codex-pilot/mcp_token_admin.py}"
USERS_DIR="${IA_MDI_USERS_DIR:-/etc/ia-mdi-codex-pilot}"
PROFILES_FILE="$USERS_DIR/mcp-profiles.json"
SERVICE="${IA_MDI_TOKEN_SERVICE:-mdi-token-admin.service}"

if [ ! -f "$ADMIN_PY" ]; then
  echo "Missing $ADMIN_PY; is this MCP host?" >&2
  exit 1
fi

STAMP="$(date -u +%Y%m%d-%H%M%S)"
cp -a "$ADMIN_PY" "$ADMIN_PY.bak-$STAMP"
curl -fsSL "$RAW_BASE/server/mcp_token_admin.py" -o "$ADMIN_PY.new"
python3 -m py_compile "$ADMIN_PY.new"
mv "$ADMIN_PY.new" "$ADMIN_PY"
chmod 0644 "$ADMIN_PY"
chown root:root "$ADMIN_PY"

python3 - "$USERS_DIR" "$PROFILES_FILE" <<'PY'
import json
import os
import pathlib
import sys

users_dir = pathlib.Path(sys.argv[1])
out_path = pathlib.Path(sys.argv[2])
profiles: dict[str, dict] = {}

paths = []
current = users_dir / "mcp-users.json"
if current.exists():
    paths.append(current)
paths.extend(sorted(users_dir.glob("mcp-users.json.bak-*"), key=lambda p: p.stat().st_mtime, reverse=True))

def add_identity(identity) -> None:
    if not isinstance(identity, dict):
        return
    username = str(identity.get("username") or "").strip()
    profile = str(identity.get("profile") or "").strip()
    if not username or username in profiles or not profile.startswith("mdiwork"):
        return
    record = {key: str(identity.get(key) or "") for key in (
        "username", "email", "profile", "files_user", "browser_user", "browser_chat"
    )}
    if not record["files_user"] or not record["browser_user"] or not record["browser_chat"]:
        return
    profiles[username] = record

for path in paths:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError, UnicodeDecodeError):
        continue
    users = data.get("users") if isinstance(data, dict) else None
    if isinstance(users, dict):
        for identity in users.values():
            add_identity(identity)

if out_path.exists():
    try:
        existing = json.loads(out_path.read_text(encoding="utf-8"))
    except (OSError, ValueError, UnicodeDecodeError):
        existing = {}
    entries = existing.get("profiles", existing) if isinstance(existing, dict) else existing
    if isinstance(entries, dict):
        for key, value in entries.items():
            if isinstance(value, dict):
                username = str(value.get("username") or key).strip()
                if username and username not in profiles:
                    profiles[username] = {k: str(value.get(k) or "") for k in (
                        "username", "email", "profile", "files_user", "browser_user", "browser_chat"
                    )}
    elif isinstance(entries, list):
        for value in entries:
            if isinstance(value, dict):
                username = str(value.get("username") or "").strip()
                if username and username not in profiles:
                    profiles[username] = {k: str(value.get(k) or "") for k in (
                        "username", "email", "profile", "files_user", "browser_user", "browser_chat"
                    )}

if not profiles:
    raise SystemExit("No profile templates found in mcp-users.json or backups; nothing changed.")

tmp = out_path.with_name(out_path.name + ".tmp")
tmp.write_text(json.dumps({"profiles": profiles}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
os.chmod(tmp, 0o600)
os.replace(tmp, out_path)
print("profiles restored:", ", ".join(sorted(profiles)))
PY

systemctl restart "$SERVICE"
sleep 1
systemctl is-active "$SERVICE"

if [ -s "$USERS_DIR/token-admin-token" ]; then
  SECRET="$(cat "$USERS_DIR/token-admin-token")"
  curl -s -H "X-MDI-Admin-Token: $SECRET" http://127.0.0.1:18782/profiles \
    | python3 -c 'import json,sys; d=json.load(sys.stdin); print("profiles_online:", len(d.get("profiles", [])))'
fi

echo "Token admin repair complete."
