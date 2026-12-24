#!/usr/bin/env bash
# Friendly Codex installer for IA MDI (Linux/macOS).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MARKETPLACE_REF="main"

fail() {
  echo "Error: $*" >&2
  exit 1
}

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
[ -n "$CODEX" ] || fail "No encontré Codex CLI. Instala Codex o abre la app ChatGPT/Codex una vez."

if [ -n "${IA_MDI_SOURCE:-}" ]; then
  SOURCE="$IA_MDI_SOURCE"
elif [ -f "$REPO_ROOT/.agents/plugins/marketplace.json" ]; then
  SOURCE="$REPO_ROOT"
else
  SOURCE="RubenLezama/ia-mdi-codex-plugin"
fi

if [ -z "${IA_MDI_TOKEN:-}" ]; then
  printf 'Pega tu IA_MDI_TOKEN (no se mostrará): '
  IFS= read -r -s IA_MDI_TOKEN
  printf '\n'
fi

[ -n "$IA_MDI_TOKEN" ] || fail "Falta el token personal IA_MDI_TOKEN."
case "$IA_MDI_TOKEN" in
  *[[:space:]]*) fail "El token no puede contener espacios." ;;
esac

if command -v curl >/dev/null 2>&1; then
  HTTP_CODE="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 15 \
    -X POST "https://mcp-host.invalid:8447/fixture/mcp" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -H "Authorization: Bearer $IA_MDI_TOKEN" \
    --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"ia-mdi-installer","version":"1.0"}}}' || true)"
  if [ "$HTTP_CODE" != "200" ]; then
    fail "El servidor rechazó el token (HTTP $HTTP_CODE). Comprueba Tailscale y el token."
  fi
  echo "Token validado contra IA MDI."
fi

echo "Añadiendo marketplace..."
if [[ "$SOURCE" == */* && "$SOURCE" != /* && "$SOURCE" != ./* && "$SOURCE" != ../* ]]; then
  "$CODEX" plugin marketplace add "$SOURCE" --ref "$MARKETPLACE_REF" >/dev/null 2>&1 || \
    "$CODEX" plugin marketplace add "$SOURCE" --ref "$MARKETPLACE_REF"
else
  "$CODEX" plugin marketplace add "$SOURCE" >/dev/null 2>&1 || \
    "$CODEX" plugin marketplace add "$SOURCE"
fi

echo "Instalando plugin IA MDI..."
"$CODEX" plugin add ia-mdi@mar-de-impulsos >/dev/null 2>&1 || \
  "$CODEX" plugin add ia-mdi@mar-de-impulsos

CONFIG_DIR="$HOME/.config/ia-mdi"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"
umask 077
printf '%s' "$IA_MDI_TOKEN" > "$CONFIG_DIR/token"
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

OS="$(uname -s)"
if [ "$OS" = "Darwin" ]; then
  launchctl setenv IA_MDI_TOKEN "$IA_MDI_TOKEN" 2>/dev/null || true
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
  printf 'IA_MDI_TOKEN=%s\n' "$IA_MDI_TOKEN" > "$ENV_DIR/90-ia-mdi.conf"
  chmod 600 "$ENV_DIR/90-ia-mdi.conf"
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user set-environment "IA_MDI_TOKEN=$IA_MDI_TOKEN" >/dev/null 2>&1 || true
  fi
fi

echo
echo "IA MDI instalado en Codex."
echo "Token guardado en $CONFIG_DIR/token (permisos 600)."
echo "Cierra y vuelve a abrir la app ChatGPT/Codex para que cargue IA_MDI_TOKEN."
echo "Prueba en Codex:"
echo "  Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante."
