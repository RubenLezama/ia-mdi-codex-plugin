#!/usr/bin/env bash
# Friendly Codex installer for IA MDI (Linux/macOS).
#
# Can run interactively (hidden token prompt), from a downloaded token file, or
# from the GitHub release asset. The token is never printed and is validated
# before being stored with 600 permissions.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MARKETPLACE_REF="${IA_MDI_MARKETPLACE_REF:-main}"
TOKEN_FILE="${IA_MDI_TOKEN_FILE:-}"
SOURCE_OVERRIDE="${IA_MDI_SOURCE:-}"

usage() {
  cat <<'EOF'
Usage: install-codex.sh [--token-file PATH] [--source SOURCE] [--ref REF]

Environment variables:
  IA_MDI_TOKEN_FILE   Path to a file containing the personal token (one line).
  IA_MDI_TOKEN        Personal token (prefer the token file to avoid shell history).
  IA_MDI_SOURCE       Marketplace repo (owner/repo) or local marketplace folder.
  IA_MDI_MARKETPLACE_REF  Git ref for the GitHub marketplace (default: main).
  CODEX_BIN           Explicit path to the Codex CLI binary.

If no token file is given, the installer looks for ia-mdi-token.txt in
~/Downloads, ~/Descargas, the current folder and /tmp (in that order).

The installer adds the Mar de Impulsos marketplace, installs ia-mdi@mar-de-impulsos,
validates the personal token against mdi_fixture, stores it locally with 600
permissions and configures IA_MDI_TOKEN for the desktop app and shell.
EOF
}

fail() {
  echo "Error: $*" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --token-file)
      [ $# -ge 2 ] || fail "--token-file needs a path."
      TOKEN_FILE="$2"
      shift 2
      ;;
    --source)
      [ $# -ge 2 ] || fail "--source needs a value."
      SOURCE_OVERRIDE="$2"
      shift 2
      ;;
    --ref)
      [ $# -ge 2 ] || fail "--ref needs a value."
      MARKETPLACE_REF="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      fail "Unknown option: $1 (use --help)"
      ;;
  esac
done

find_codex() {
  if [ -n "${CODEX_BIN:-}" ] && [ -x "$CODEX_BIN" ]; then
    printf '%s' "$CODEX_BIN"
    return 0
  fi
  if command -v codex >/dev/null 2>&1; then
    command -v codex
    return 0
  fi
  local fallback="$HOME/.codex/plugins/.plugin-appserver/codex"
  if [ -x "$fallback" ]; then
    printf '%s' "$fallback"
    return 0
  fi
  return 1
}

CODEX="$(find_codex || true)"
[ -n "$CODEX" ] || fail "Codex CLI not found. Install Codex or open the ChatGPT/Codex desktop app once."

if [ -n "$SOURCE_OVERRIDE" ]; then
  SOURCE="$SOURCE_OVERRIDE"
elif [ -f "$REPO_ROOT/.agents/plugins/marketplace.json" ]; then
  SOURCE="$REPO_ROOT"
else
  SOURCE="RubenLezama/ia-mdi-codex-plugin"
fi

if [ -z "${IA_MDI_TOKEN:-}" ] && [ -z "$TOKEN_FILE" ]; then
  for candidate in \
    "$HOME/Downloads/ia-mdi-token.txt" \
    "$HOME/Descargas/ia-mdi-token.txt" \
    "$PWD/ia-mdi-token.txt" \
    "/tmp/ia-mdi-token.txt"; do
    if [ -r "$candidate" ]; then
      TOKEN_FILE="$candidate"
      echo "Using token file: $TOKEN_FILE"
      break
    fi
  done
fi

TOKEN=""
if [ -n "${IA_MDI_TOKEN:-}" ]; then
  TOKEN="$IA_MDI_TOKEN"
  unset IA_MDI_TOKEN
elif [ -n "$TOKEN_FILE" ]; then
  [ -r "$TOKEN_FILE" ] || fail "Token file is not readable: $TOKEN_FILE"
  TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
else
  if [ ! -t 0 ]; then
    fail "No token provided. Save the token file from the ERP in ~/Downloads/ia-mdi-token.txt or run with --token-file /path/to/ia-mdi-token.txt."
  fi
  printf 'Paste your IA MDI personal token (hidden, not printed): '
  IFS= read -r -s TOKEN
  printf '\n'
fi

TOKEN="$(printf '%s' "$TOKEN" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
[ -n "$TOKEN" ] || fail "Missing personal IA MDI token."
case "$TOKEN" in
  *[[:space:]]*) fail "The token cannot contain spaces or line breaks." ;;
esac

if command -v curl >/dev/null 2>&1; then
  HTTP_CODE="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 15 \
    -X POST "https://mcp.ideidev.com/fixture/mcp" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -H "Authorization: Bearer $TOKEN" \
    --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"ia-mdi-installer","version":"1.0"}}}' || true)"
  if [ "$HTTP_CODE" != "200" ]; then
    fail "The IA MDI server rejected the token (HTTP ${HTTP_CODE:-000}). Check your internet connection and the token, then try again."
  fi
  echo "Token validated against IA MDI."
else
  echo "curl not found; skipping remote token validation."
fi

echo "Adding Mar de Impulsos marketplace..."
if [[ "$SOURCE" == */* && "$SOURCE" != /* && "$SOURCE" != ./* && "$SOURCE" != ../* ]]; then
  "$CODEX" plugin marketplace add "$SOURCE" --ref "$MARKETPLACE_REF" >/dev/null 2>&1 || \
    "$CODEX" plugin marketplace add "$SOURCE" --ref "$MARKETPLACE_REF"
else
  "$CODEX" plugin marketplace add "$SOURCE" >/dev/null 2>&1 || \
    "$CODEX" plugin marketplace add "$SOURCE"
fi

echo "Installing IA MDI plugin..."
"$CODEX" plugin add ia-mdi@mar-de-impulsos >/dev/null 2>&1 || \
  "$CODEX" plugin add ia-mdi@mar-de-impulsos

CONFIG_DIR="$HOME/.config/ia-mdi"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
umask 077
printf '%s' "$TOKEN" > "$CONFIG_DIR/token"
chmod 600 "$CONFIG_DIR/token"

ENV_SH="$CONFIG_DIR/env.sh"
cat > "$ENV_SH" <<'EOF'
# IA MDI token loader
if [ -f "$HOME/.config/ia-mdi/token" ]; then
  IA_MDI_TOKEN="$(cat "$HOME/.config/ia-mdi/token")"
  export IA_MDI_TOKEN
fi
EOF
chmod 600 "$ENV_SH"

add_shell_loader() {
  local rc="$1"
  [ -e "$rc" ] || touch "$rc"
  if ! grep -Fq '.config/ia-mdi/env.sh' "$rc"; then
    printf '\n# IA MDI\n[ -f "$HOME/.config/ia-mdi/env.sh" ] && . "$HOME/.config/ia-mdi/env.sh"\n' >> "$rc"
  fi
}

add_shell_loader "$HOME/.profile"
[ -f "$HOME/.bashrc" ] && add_shell_loader "$HOME/.bashrc"
[ -f "$HOME/.zshrc" ] && add_shell_loader "$HOME/.zshrc"

if [ -n "$TOKEN_FILE" ] && command -v stat >/dev/null 2>&1; then
  PERM="$(stat -c '%a' "$TOKEN_FILE" 2>/dev/null || stat -f '%Lp' "$TOKEN_FILE" 2>/dev/null || true)"
  if [ -n "$PERM" ] && [ "$PERM" != "600" ] && [ "$PERM" != "400" ]; then
    echo "Warning: $TOKEN_FILE is readable by other users. Delete it after installation." >&2
  fi
fi

OS="$(uname -s)"
if [ "$OS" = "Darwin" ]; then
  launchctl setenv IA_MDI_TOKEN "$TOKEN" 2>/dev/null || true
  AGENT_DIR="$HOME/Library/LaunchAgents"
  AGENT_PLIST="$AGENT_DIR/com.mardeimpulsos.ia-mdi-env.plist"
  mkdir -p "$AGENT_DIR"
  cat > "$AGENT_PLIST" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.mardeimpulsos.ia-mdi-env</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/sh</string>
    <string>-c</string>
    <string>if [ -f "$HOME/.config/ia-mdi/token" ]; then launchctl setenv IA_MDI_TOKEN "$(cat "$HOME/.config/ia-mdi/token")"; fi</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
PLIST
  launchctl bootstrap "gui/$(id -u)" "$AGENT_PLIST" >/dev/null 2>&1 || \
    launchctl load "$AGENT_PLIST" >/dev/null 2>&1 || true
else
  ENV_DIR="$HOME/.config/environment.d"
  mkdir -p "$ENV_DIR"
  printf 'IA_MDI_TOKEN=%s\n' "$TOKEN" > "$ENV_DIR/90-ia-mdi.conf"
  chmod 600 "$ENV_DIR/90-ia-mdi.conf"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user set-environment "IA_MDI_TOKEN=$TOKEN" >/dev/null 2>&1 || true
  fi
fi

echo "Verifying IA MDI MCP servers..."
VERIFY_OUT="$("$CODEX" mcp list 2>&1 || true)"
for name in mdi_archivos mdi_calendar mdi_erp mdi_fixture mdi_google mdi_mail mdi_navegador; do
  if ! printf '%s\n' "$VERIFY_OUT" | grep -Eq "^[[:space:]]*${name}[[:space:]].*enabled"; then
    fail "IA MDI plugin was installed but MCP server ${name} is not enabled. Restart Codex and run: codex mcp list"
  fi
done
echo "Verified all 7 IA MDI MCP servers are enabled."

echo
echo "IA MDI installed in Codex."
echo "Token stored in $CONFIG_DIR/token (permissions 600)."
if [ -n "$TOKEN_FILE" ]; then
  echo "Delete the downloaded token file after installation: $TOKEN_FILE"
fi
echo "Close and reopen the ChatGPT/Codex app so it picks up IA_MDI_TOKEN."
echo "Then ask Codex:"
echo "  Call confirmar_fixture from mdi_fixture with valor sentinela-mdi and show me the receipt."
