# IA MDI · Plugins multi-plataforma

Plugins y conectores de Mar de Impulsos para clientes de IA locales. Conectan el cliente del usuario a los servicios MCP remotos de IA MDI por HTTPS público en `mcp.ideidev.com` (Cloudflare Tunnel):

- ImpulsoERP (solo lectura)
- Google Workspace (Drive, Gmail, Manual Maestro; solo lectura)
- Google Calendar (lectura/escritura con confirmación explícita e idempotencia)
- Envío y respuesta de correo autorizados (con confirmación explícita e idempotencia)
- Archivos descargables e imágenes
- Navegador de solo lectura para páginas HTTPS públicas pedidas por el usuario
- Fixture de verificación de instalación

Los paquetes contienen manifiestos, skills y configuración MCP remota. No incluyen ejecutables, rutas específicas de sistema operativo ni credenciales.

## Requisitos

1. Cliente compatible instalado (Codex/ChatGPT desktop, Claude Code, Gemini CLI, Kimi Code CLI, Qwen Code, GitHub Copilot local, Grok Build u OpenCode).
2. Conexión a internet y un `IA_MDI_TOKEN` personal emitido desde el ERP (no hace falta Tailscale para Codex/ChatGPT escritorio).
3. A personal `IA_MDI_TOKEN` generated in Impulsos ERP → **Trabajo → Extensiones IA MDI** (or issued by an administrator).
4. Acceso al repositorio público de GitHub `RubenLezama/ia-mdi-codex-plugin` (o un checkout local).

## Matriz de plataformas

| Plataforma | Paquete / configuración | MCP remoto HTTPS | Instrucciones |
| --- | --- | --- | --- |
| Codex / ChatGPT desktop | `plugins/ia-mdi` + `.agents/plugins/marketplace.json` | Sí (`mcp.ideidev.com`) | [README](README.md#codex--chatgpt-desktop) |
| ChatGPT web | Marketplace Codex importado por admin | Limitado: skills sí; MCP requiere túnel público/OAuth | [platforms/chatgpt](platforms/chatgpt/README.md) |
| Claude Code | `plugins/ia-mdi-claude` + `.claude-plugin/marketplace.json` | Sí (`mcp.ideidev.com`) | [platforms/claude](platforms/claude/README.md) |
| claude.ai / Claude Desktop | `plugins/ia-mdi-claude` como ZIP | Limitado: skills sí; MCP requiere endpoint público/OAuth | [platforms/claude](platforms/claude/README.md) |
| Gemini CLI | `plugins/ia-mdi-gemini` | Sí (`mcp.ideidev.com`) | [platforms/gemini](platforms/gemini/README.md) |
| Kimi Code CLI | `plugins/ia-mdi-kimi` | Sí (`mcp.ideidev.com`) | [platforms/kimi](platforms/kimi/README.md) |
| Qwen Code | `plugins/ia-mdi-qwen` + `platforms/qwen/settings.example.json` | Sí (`mcp.ideidev.com`) | [platforms/qwen](platforms/qwen/README.md) |
| GitHub Copilot (VS Code / Copilot CLI) | `plugins/ia-mdi-copilot` + `platforms/copilot/mcp-config.json` | Sí (`mcp.ideidev.com`) | [platforms/copilot](platforms/copilot/README.md) |
| Grok Build (Agents Window / TUI) | `plugins/ia-mdi-grok` + `platforms/grok/config.toml` | Sí (`mcp.ideidev.com`) | [platforms/grok](platforms/grok/README.md) |
| Perplexity Computer | `plugins/ia-mdi-perplexity` + `platforms/perplexity/connectors.json` | Limitado: requiere endpoint público/túnel | [platforms/perplexity](platforms/perplexity/README.md) |
| OpenCode | `plugins/ia-mdi-opencode` | Sí (`mcp.ideidev.com`) | [platforms/opencode](platforms/opencode/README.md) |
| DeepSeek Harness (dsh) | `plugins/ia-mdi-deepseek` (bundle + skills) | Sí (`mcp.ideidev.com`) | [platforms/deepseek](platforms/deepseek/README.md) |
| Cursor | `plugins/ia-mdi-cursor` | Sí (`mcp.ideidev.com`) | [platforms/cursor](platforms/cursor/README.md) |
| Antigravity | `plugins/ia-mdi-antigravity` | Sí (`mcp.ideidev.com`) | [platforms/antigravity](platforms/antigravity/README.md) |

> Importante: los clientes locales (CLI, IDE, desktop) alcanzan `https://mcp.ideidev.com` por HTTPS sin VPN. Los conectores MCP de apps web/cloud (ChatGPT web, claude.ai, Perplexity Computer, Grok web/API) también alcanzan el endpoint público, aunque algunos proveedores exigen OAuth/SSO en lugar de una API key fija (`IA_MDI_TOKEN`).

## Codex / ChatGPT desktop

### Recommended flow: ask Codex to install it

Users no longer need SSH or manual configuration. The personal token is generated from the ERP:

1. Open Impulsos ERP → **Trabajo → Extensiones IA MDI** (`/ia/tokens_mdi.php`).
   - Authorized token managers can assign profiles to active employees and issue or revoke their tokens.
   - The full token is shown **once**. Copy it or download `ia-mdi-token.txt` and keep it private.
2. In Codex, ask:

```text
Install the IA MDI plugin from the Mar de Impulsos marketplace (GitHub repository
RubenLezama/ia-mdi-codex-plugin) and configure my personal token from the
ia-mdi-token file I downloaded. Do not print the token, do not paste it into chat,
and verify the installation with mdi_fixture.
```

Codex can run the published installer itself. The equivalent commands are:

Linux / macOS:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/releases/latest/download/install-codex.sh -o /tmp/install-codex.sh
bash /tmp/install-codex.sh
```

Windows PowerShell:

```powershell
Invoke-WebRequest -Uri "https://github.com/RubenLezama/ia-mdi-codex-plugin/releases/latest/download/install-codex.ps1" -OutFile "$env:TEMP\install-codex.ps1"
powershell -ExecutionPolicy Bypass -File "$env:TEMP\install-codex.ps1"
```

The repository and release assets are public, so Codex can download the installer and plugin without a GitHub account. The installer never prints the token.

What the installer does:

1. Adds the Mar de Impulsos marketplace and installs `ia-mdi@mar-de-impulsos`.
2. Reads the personal token from the downloaded token file (or asks for it at a hidden prompt when run interactively).
3. Validates the token against `mdi_fixture` before storing it.
4. Stores the token locally with `600` permissions and configures `IA_MDI_TOKEN` for the desktop app and shell.
5. Verifies that all seven IA MDI MCP servers are enabled before reporting success.
6. Reminds the user to delete the downloaded token file and restart ChatGPT/Codex.

On Windows, the installer downloads the public marketplace as a ZIP and does not require Git. If any step fails or any `mdi_*` server is missing, it exits with an error instead of claiming success.

After restarting the app, ask Codex:

```text
Call confirmar_fixture from mdi_fixture with valor sentinela-mdi and show me the receipt.
```

### Token lifecycle from the ERP

- Generate, list and revoke tokens from **Impulsos ERP → Trabajo → Extensiones IA MDI**.
- Each issued token is stored on the IA MDI server only as a SHA-256 hash; the ERP never stores the plaintext token.
- Revoking a token takes effect immediately for all AI clients using it.
- The server keeps an internal support CLI for administrators; it is not needed for normal operation.

### Manual installation (alternative for developers)

```bash
git clone https://github.com/RubenLezama/ia-mdi-codex-plugin.git
cd ia-mdi-codex-plugin
bash scripts/install-codex.sh --token-file /path/to/ia-mdi-token.txt
```

Or without the installer:

```bash
codex plugin marketplace add RubenLezama/ia-mdi-codex-plugin --ref main
codex plugin add ia-mdi@mar-de-impulsos
```

In the ChatGPT desktop / Codex app: **Plugins** → install `IA MDI` from the local marketplace or from GitHub (`RubenLezama/ia-mdi-codex-plugin`).

The plugin reads the token from `IA_MDI_TOKEN` in the process environment. Restart the ChatGPT desktop / Codex app after configuring the variable.

## Configurar el token personal

El token identifica al usuario en el servidor; no se comparte entre usuarios.

### Windows

```powershell
setx IA_MDI_TOKEN "your-personal-token"
```

Cerrar por completo Codex/ChatGPT desktop (incluido el icono de bandeja) y volver a abrirlo.

### macOS

```bash
launchctl setenv IA_MDI_TOKEN "your-personal-token"
```

También se puede añadir `export IA_MDI_TOKEN="your-personal-token"` al perfil de shell si se arranca desde terminal.

### Linux

```bash
export IA_MDI_TOKEN="your-personal-token"
```

Añadirlo al perfil de shell o a la sesión de escritorio; después reiniciar el cliente. No pegar tokens en chats, repositorios ni scripts commiteados.

## Verificar

1. Abrir el cliente y confirmar que `IA MDI` está activo.
2. Pedir:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

3. Resultado esperado: el comprobante que devuelve `mdi_fixture`.
4. Pruebas de solo lectura:
   - `consultar_google` con `accion: "drive_listar"`.
   - `erp_catalogo`.
   - `calendarios_listar`.
5. O invocar la skill `comprobar-ia-mdi`.

Si devuelve `unauthorized`, comprobar la conexión a internet, `IA_MDI_TOKEN` y reinicio del cliente.

## Permisos y seguridad

- ERP y Google Workspace son solo lectura.
- Enviar/responder correo y crear eventos de Calendar requieren petición explícita y confirmación del usuario. El servidor aplica claves de idempotencia (`clave_envio` / `clave_operacion`) y destinos/calendarios permitidos por perfil.
- Archivos y navegador usan el ID de cuenta IA MDI del usuario; el estado queda aislado por usuario.
- La generación de imágenes está disponible para los perfiles IA MDI autorizados.
- Los plugins nunca contienen credenciales. Los tokens personales se guardan solo en el servidor (hasheados) y en el entorno/config local del usuario.

## Endpoints remotos

Todos los endpoints son HTTPS públicos en `mcp.ideidev.com` (Cloudflare Tunnel) y requieren el token personal como Bearer:

| Servidor MCP | Endpoint | Capacidad |
| --- | --- | --- |
| `mdi_fixture` | `/fixture/mcp` | Recibo de conectividad |
| `mdi_erp` | `/erp/mcp` | API ImpulsoERP solo lectura |
| `mdi_google` | `/google/mcp` | Drive, Gmail, Manual Maestro solo lectura |
| `mdi_calendar` | `/calendar/mcp` | Calendar lectura/escritura |
| `mdi_mail` | `/mail/mcp` | Envío/respuesta autorizados |
| `mdi_archivos` | `/files/mcp` | Generación de archivos/imágenes |
| `mdi_navegador` | `/browser/mcp` | Navegador de solo lectura |

El servidor asigna cada token a un perfil IA MDI aislado y guarda únicamente su hash SHA-256 en almacenamiento privado. Los tokens en claro se muestran una sola vez al emitirlos y no están incluidos en este repositorio.

## Estructura del repositorio

```text
.agents/plugins/marketplace.json        Marketplace Codex / ChatGPT
.claude-plugin/marketplace.json         Marketplace Claude / Grok TUI / VS Code
.cursor-plugin/marketplace.json         Marketplace Grok Build
plugins/ia-mdi/                         Plugin Codex (compatibilidad ChatGPT desktop)
plugins/ia-mdi-claude/                  Plugin Claude Code (userConfig api_token)
plugins/ia-mdi-gemini/                  Extensión Gemini CLI (settings IA_MDI_TOKEN)
plugins/ia-mdi-kimi/                    Plugin Kimi Code CLI (bearerTokenEnvVar)
plugins/ia-mdi-grok/                    Plugin Grok Build (variables + mcp.json)
plugins/ia-mdi-agent/                   Agent Plugins 1.0 (skills para Qwen/Copilot/Perplexity)
plugins/ia-mdi-deepseek/                Extensión DeepSeek Harness (bundle + skills)
plugins/ia-mdi-qwen/                    Extensión Qwen Code (Agent Plugins + skills)
plugins/ia-mdi-copilot/                 Extensión GitHub Copilot (Agent Plugins + skills)
plugins/ia-mdi-perplexity/              Extensión Perplexity Computer (Agent Plugins + skills)
plugins/ia-mdi-cursor/                  Plugin Cursor (.cursor-plugin + MCP + skills)
plugins/ia-mdi-antigravity/             Plugin nativo Antigravity (MCP + skills + reglas)
plugins/ia-mdi-opencode/                Extensión OpenCode (opencode.json + skills)
platforms/chatgpt/README.md             Guía ChatGPT
platforms/claude/README.md              Guía Claude
platforms/gemini/README.md              Guía Gemini CLI
platforms/kimi/README.md                Guía Kimi Code CLI
platforms/qwen/README.md                Guía Qwen Code + settings.example.json
platforms/copilot/README.md             Guía GitHub Copilot + mcp-config.json
platforms/grok/README.md                Guía Grok Build + config.toml
platforms/perplexity/README.md          Guía Perplexity + connectors.json
platforms/opencode/README.md            Guía OpenCode + opencode.json
platforms/deepseek/README.md            Guía DeepSeek Harness (dsh)
platforms/cursor/README.md              Guía Cursor
platforms/antigravity/README.md         Guía Google Antigravity
scripts/sync_plugin_skills.py           Sincroniza skills/assets desde plugins/ia-mdi
scripts/install-codex.sh                Friendly Codex installer (Linux/macOS; supports --token-file)
scripts/install-codex.ps1               Friendly Codex installer (Windows; supports -TokenFile)
scripts/ia-mdi-token-admin.py           Admin CLI helper (issue/list/revoke)
server/mcp_http.py                      MCP HTTP bridge (+ /admin proxy to the token admin service)
server/mcp_token_admin.py               Token admin HTTP service (profiles/tokens/issue/revoke)
server/mcp-profiles.example.json        Stable IA MDI profile catalog template (profiles independent from tokens)
scripts/build-release-assets.sh         Builds release assets (installers + plugin ZIP + SHA256SUMS)
```

Las skills canónicas están en `plugins/ia-mdi/skills`. Tras editarlas, ejecutar `python3 scripts/sync_plugin_skills.py` para actualizar los paquetes de plataforma.
