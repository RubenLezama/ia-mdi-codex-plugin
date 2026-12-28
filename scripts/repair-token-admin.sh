#!/usr/bin/env bash
# Repair the IA MDI token admin service on the MCP host (run as root).
#
# 1. Updates mcp_token_admin.py so profiles come from a stable catalog file
#    instead of being derived only from active tokens.
# 2. Rebuilds /etc/ia-mdi-codex-pilot/mcp-profiles.json from the profile
#    templates found in mcp-users.json and its backups.
# 3. Restores the most complete pre-revoke token snapshot from backups
#    (excluding the temporary "ERP module QA" test token), so existing
#    clients such as the ERP chat widget keep working, and future token
#    revocations no longer delete profiles.
# 4. Restarts mdi-token-admin.service and checks the profile list.
set -euo pipefail

if [ "${IA_MDI_ALLOW_NONROOT:-0}" != "1" ]; then
  [ "$(id -u)" = "0" ] || { echo "Run this script as root on the IA MDI host." >&2; exit 1; }
fi

RAW_BASE="${IA_MDI_RAW_BASE:-https://raw.githubusercontent.com/RubenLezama/ia-mdi-codex-plugin/main}"
ADMIN_PY="${IA_MDI_ADMIN_PY:-/opt/ia-mdi-codex-pilot/mcp_token_admin.py}"
USERS_DIR="${IA_MDI_USERS_DIR:-/etc/ia-mdi-codex-pilot}"
TOKENS_FILE="${IA_MDI_TOKENS_FILE:-/root/ia-mdi-codex-tokens.txt}"
PROFILES_FILE="$USERS_DIR/mcp-profiles.json"
SERVICE="${IA_MDI_TOKEN_SERVICE:-mdi-token-admin.service}"

if [ ! -f "$ADMIN_PY" ]; then
  echo "Missing $ADMIN_PY; is this the IA MDI host?" >&2
  exit 1
fi

STAMP="$(date -u +%Y%m%d-%H%M%S)"
if [ "${IA_MDI_SKIP_DOWNLOAD:-0}" != "1" ]; then
  cp -a "$ADMIN_PY" "$ADMIN_PY.bak-$STAMP"
  curl -fsSL "$RAW_BASE/server/mcp_token_admin.py" -o "$ADMIN_PY.new"
  python3 -m py_compile "$ADMIN_PY.new"
  mv "$ADMIN_PY.new" "$ADMIN_PY"
  chmod 0644 "$ADMIN_PY"
  chown root:root "$ADMIN_PY"
fi

python3 - "$USERS_DIR" "$PROFILES_FILE" "$TOKENS_FILE" "$STAMP" <<'PY'
import hashlib
import json
import os
import pathlib
import re
import shutil
import sys

users_dir = pathlib.Path(sys.argv[1])
out_path = pathlib.Path(sys.argv[2])
tokens_file = pathlib.Path(sys.argv[3])
stamp = sys.argv[4]

TEMPLATE_KEYS = ("username", "email", "profile", "files_user", "browser_user", "browser_chat", "erp_user_id", "erp_username", "display_name")


def is_qa(identity: dict) -> bool:
    if str(identity.get("issued_by") or "").strip().lower() == "erp-qa":
        return True
    return "erp module qa" in str(identity.get("label") or "").strip().lower()


def valid_identity(identity) -> bool:
    if not isinstance(identity, dict) or is_qa(identity):
        return False
    username = str(identity.get("username") or "").strip()
    profile = str(identity.get("profile") or "").strip()
    return bool(
        username
        and re.fullmatch(r"mdiwork\d+", profile)
        and str(identity.get("files_user") or "")
        and str(identity.get("browser_user") or "")
        and str(identity.get("browser_chat") or "")
    )


def load_json(path: pathlib.Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError, UnicodeDecodeError):
        return {}
    return data if isinstance(data, dict) else {}


current_path = users_dir / "mcp-users.json"
current_data = load_json(current_path)
backup_paths = sorted(
    users_dir.glob("mcp-users.json.bak-*"),
    key=lambda p: (p.stat().st_mtime, p.name),
    reverse=True,
)

profiles: dict[str, dict] = {}


def add_identity(identity) -> None:
    if not valid_identity(identity):
        return
    username = str(identity.get("username") or "").strip()
    if username in profiles:
        return
    profiles[username] = {
        **{key: str(identity.get(key) or "") for key in TEMPLATE_KEYS if key != "erp_user_id"},
        "erp_user_id": int(identity.get("erp_user_id") or 0),
    }


for identity in (current_data.get("users") or {}).values():
    add_identity(identity)
for path in backup_paths:
    for identity in (load_json(path).get("users") or {}).values():
        add_identity(identity)

if out_path.exists():
    existing = load_json(out_path)
    entries = existing.get("profiles", existing) if isinstance(existing, dict) else existing
    if isinstance(entries, dict):
        for key, value in entries.items():
            if isinstance(value, dict):
                username = str(value.get("username") or key).strip()
                if username and username not in profiles:
                    profiles[username] = {
                        **{k: str(value.get(k) or "") for k in TEMPLATE_KEYS if k != "erp_user_id"},
                        "erp_user_id": int(value.get("erp_user_id") or 0),
                    }
    elif isinstance(entries, list):
        for value in entries:
            if isinstance(value, dict):
                username = str(value.get("username") or "").strip()
                if username and username not in profiles:
                    profiles[username] = {
                        **{k: str(value.get(k) or "") for k in TEMPLATE_KEYS if k != "erp_user_id"},
                        "erp_user_id": int(value.get("erp_user_id") or 0),
                    }

if not profiles:
    raise SystemExit("No profile templates found in mcp-users.json or backups; nothing changed.")

tmp = out_path.with_name(out_path.name + ".tmp")
tmp.write_text(json.dumps({"profiles": profiles}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
os.chmod(tmp, 0o600)
os.replace(tmp, out_path)
print("profiles restored:", ", ".join(sorted(profiles)))

# Restore the most complete pre-revoke snapshot, excluding our QA test token.
best_path = None
best_users: dict[str, dict] = {}
best_score = 0
for path in backup_paths:
    data = load_json(path)
    users = data.get("users") if isinstance(data.get("users"), dict) else {}
    kept = {h: ident for h, ident in users.items() if valid_identity(ident)}
    score = len(kept)
    if score > best_score:
        best_score = score
        best_path = path
        best_users = kept

if best_path is not None and best_score > 0:
    snapshot = load_json(best_path)
    restore = dict(snapshot)
    restore["users"] = best_users
    if current_path.exists():
        shutil.copy2(current_path, current_path.with_name(f"mcp-users.json.pre-repair-{stamp}"))
    tmp_users = current_path.with_name(current_path.name + ".tmp")
    tmp_users.write_text(json.dumps(restore, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.chmod(tmp_users, 0o600)
    os.replace(tmp_users, current_path)
    print(f"restored active tokens: {best_score} from {best_path.name}")

    suffix = best_path.name[len("mcp-users.json.bak-"):]
    tokens_backup = tokens_file.with_name(f"{tokens_file.name}.bak-{suffix}")
    if tokens_backup.exists() and len(best_users) > 0:
        text = tokens_backup.read_text(encoding="utf-8")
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
        kept_sections = []
        for sec in sections:
            token_value = ""
            for line in sec[1:]:
                if "=" in line:
                    key, value = line.split("=", 1)
                    if key.strip().lower() == "token":
                        token_value = value.strip()
                        break
            if not token_value:
                continue
            digest = hashlib.sha256(token_value.encode("utf-8")).hexdigest()
            if digest in best_users:
                kept_sections.append(sec)
        if tokens_file.exists():
            shutil.copy2(tokens_file, tokens_file.with_name(f"{tokens_file.name}.pre-repair-{stamp}"))
        pre = "\n".join(preamble).rstrip()
        body = "\n\n".join("\n".join(sec).rstrip() for sec in kept_sections)
        tokens_file.write_text((pre + "\n\n" if pre else "") + body + ("\n" if body else ""), encoding="utf-8")
        os.chmod(tokens_file, 0o600)
PY

if [ "${IA_MDI_SKIP_SERVICE:-0}" != "1" ]; then
  systemctl restart "$SERVICE"
  sleep 1
  systemctl is-active "$SERVICE"

  if [ -s "$USERS_DIR/token-admin-token" ]; then
    SECRET="$(cat "$USERS_DIR/token-admin-token")"
    curl -s -H "X-MDI-Admin-Token: $SECRET" http://127.0.0.1:18782/overview \
      | python3 -c 'import json,sys; d=json.load(sys.stdin); print("profiles_online:", len(d.get("profiles", [])), "tokens_online:", len(d.get("tokens", [])))'
  fi
fi

echo "Token admin repair complete."
