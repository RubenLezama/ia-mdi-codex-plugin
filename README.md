# IA MDI · Plugins multi-plataforma

Plugins y conectores de Mar de Impulsos para clientes de IA locales. Conectan el cliente del usuario a los servicios MCP remotos de IA MDI por HTTPS a través de Tailscale:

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
2. Tailscale instalado, conectado e iniciado sesión en el tailnet de la empresa para alcanzar `mcp-host.invalid`.
3. Un `IA_MDI_TOKEN` personal emitido por el administrador.
4. Acceso al repositorio privado `RubenLezama/ia-mdi-codex-plugin` o un checkout local.

## Matriz de plataformas

| Plataforma | Paquete / configuración | MCP local con Tailscale | Instrucciones |
| --- | --- | --- | --- |
| Codex / ChatGPT desktop | `plugins/ia-mdi` + `.agents/plugins/marketplace.json` | Sí | [README](README.md#codex--chatgpt-desktop) |
| ChatGPT web | Marketplace Codex importado por admin | Limitado: skills sí; MCP requiere túnel público/OAuth | [platforms/chatgpt](platforms/chatgpt/README.md) |
| Claude Code | `plugins/ia-mdi-claude` + `.claude-plugin/marketplace.json` | Sí | [platforms/claude](platforms/claude/README.md) |
| claude.ai / Claude Desktop | `plugins/ia-mdi-claude` como ZIP | Limitado: skills sí; MCP requiere endpoint público/OAuth | [platforms/claude](platforms/claude/README.md) |
| Gemini CLI | `plugins/ia-mdi-gemini` | Sí | [platforms/gemini](platforms/gemini/README.md) |
| Kimi Code CLI | `plugins/ia-mdi-kimi` | Sí | [platforms/kimi](platforms/kimi/README.md) |
| Qwen Code | `plugins/ia-mdi-agent` + `platforms/qwen/settings.example.json` | Sí | [platforms/qwen](platforms/qwen/README.md) |
| GitHub Copilot (VS Code / Copilot CLI) | `plugins/ia-mdi-agent` + `platforms/copilot/mcp-config.json` | Sí | [platforms/copilot](platforms/copilot/README.md) |
| Grok Build (Agents Window / TUI) | `plugins/ia-mdi-grok` + `platforms/grok/config.toml` | Sí | [platforms/grok](platforms/grok/README.md) |
| Perplexity Computer | `plugins/ia-mdi-agent` + `platforms/perplexity/connectors.json` | Limitado: requiere endpoint público/túnel | [platforms/perplexity](platforms/perplexity/README.md) |
| OpenCode | `platforms/opencode/opencode.json` + skills | Sí | [platforms/opencode](platforms/opencode/README.md) |

> Importante: los clientes locales (CLI, IDE, desktop) se ejecutan en el equipo conectado a Tailscale y alcanzan `mcp-host.invalid`. Los conectores MCP de apps web/cloud (ChatGPT web, claude.ai, Perplexity Computer, Grok web/API) se ejecutan desde la nube del proveedor y **no alcanzan hosts privados de Tailscale** sin un túnel público o Secure MCP Tunnel. Además, algunos conectores cloud no admiten API key fija (`IA_MDI_TOKEN`).

## Codex / ChatGPT desktop

### Instalación amigable para usuarios

El administrador emite un token personal (no hace falta que el usuario entre por SSH al servidor):

```bash
internal admin CLI
```

El comando imprime un token nuevo una sola vez; el admin lo envía por un canal privado (WhatsApp, email interno, 1Password...). El usuario nunca entra al servidor.

El usuario clona el repo (necesita acceso GitHub) y ejecuta el instalador:

```bash
git clone https://github.com/RubenLezama/ia-mdi-codex-plugin.git
cd ia-mdi-codex-plugin
bash scripts/install-codex.sh
```

En Windows PowerShell:

```powershell
git clone https://github.com/RubenLezama/ia-mdi-codex-plugin.git
cd ia-mdi-codex-plugin
powershell -ExecutionPolicy Bypass -File scripts\install-codex.ps1
```

El instalador:

1. Añade el marketplace e instala `ia-mdi@mar-de-impulsos`.
2. Pide el token sin mostrarlo en pantalla.
3. Lo valida contra `mdi_fixture` antes de guardarlo.
4. Guarda el token localmente con permisos `600` y configura `IA_MDI_TOKEN` para escritorio/shell.
5. Indica reiniciar la app ChatGPT/Codex.

Después solo hay que pedir en Codex:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```

### Instalación manual (alternativa)

```bash
codex plugin marketplace add $HOME/ia-mdi-codex-plugin
codex plugin add ia-mdi@mar-de-impulsos
```

En la app ChatGPT desktop / Codex: **Plugins** → instalar `IA MDI` desde el marketplace local o desde GitHub (`RubenLezama/ia-mdi-codex-plugin`).

El plugin lee el token de `IA_MDI_TOKEN` en el entorno del proceso. Para ChatGPT desktop/Codex hay que reiniciar la app después de configurar la variable.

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

3. Resultado esperado: comprobante como `MDI21-receipt` (recibo del host MCP).
4. Pruebas de solo lectura:
   - `consultar_google` con `accion: "drive_listar"`.
   - `erp_catalogo`.
   - `calendarios_listar`.
5. O invocar la skill `comprobar-ia-mdi`.

Si devuelve `unauthorized`, comprobar Tailscale, `IA_MDI_TOKEN` y reinicio del cliente.

## Permisos y seguridad

- ERP y Google Workspace son solo lectura.
- Enviar/responder correo y crear eventos de Calendar requieren petición explícita y confirmación del usuario. El servidor aplica claves de idempotencia (`clave_envio` / `clave_operacion`) y destinos/calendarios permitidos por perfil.
- Archivos y navegador usan el ID de cuenta IA MDI del usuario; el estado queda aislado por usuario.
- La generación de imágenes depende del permiso configurado en el servicio de archivos.
- Los plugins nunca contienen credenciales. Los tokens personales se guardan solo en el servidor (hasheados) y en el entorno/config local del usuario.

## Endpoints remotos

Todos los endpoints son HTTPS en el host privado de Tailscale `mcp-host.invalid:8447` y requieren el token personal como Bearer:

| Servidor MCP | Endpoint | Capacidad |
| --- | --- | --- |
| `mdi_fixture` | `/fixture/mcp` | Recibo de conectividad |
| `mdi_erp` | `/erp/mcp` | API ImpulsoERP solo lectura |
| `mdi_google` | `/google/mcp` | Drive, Gmail, Manual Maestro solo lectura |
| `mdi_calendar` | `/calendar/mcp` | Calendar lectura/escritura |
| `mdi_mail` | `/mail/mcp` | Envío/respuesta autorizados |
| `mdi_archivos` | `/files/mcp` | Generación de archivos/imágenes |
| `mdi_navegador` | `/browser/mcp` | Navegador de solo lectura |

El servidor mapea el hash de cada token al perfil Linux y cuenta IA MDI del usuario (`perfil1`, `perfil2`, `perfil3`). Los hashes están en `/etc/ia-mdi-codex-pilot/mcp-users.json` en `MCP host`; los tokens en claro solo en `/root/ia-mdi-codex-tokens.txt` propiedad de root.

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
platforms/chatgpt/README.md             Guía ChatGPT
platforms/claude/README.md              Guía Claude
platforms/gemini/README.md              Guía Gemini CLI
platforms/kimi/README.md                Guía Kimi Code CLI
platforms/qwen/README.md                Guía Qwen Code + settings.example.json
platforms/copilot/README.md             Guía GitHub Copilot + mcp-config.json
platforms/grok/README.md                Guía Grok Build + config.toml
platforms/perplexity/README.md          Guía Perplexity + connectors.json
platforms/opencode/README.md            Guía OpenCode + opencode.json
scripts/sync_plugin_skills.py           Sincroniza skills/assets desde plugins/ia-mdi
scripts/install-codex.sh                Instalador amigable Codex (Linux/macOS)
scripts/install-codex.ps1               Instalador amigable Codex (Windows)
scripts/ia-mdi-token-admin.py           Helper admin de tokens (issue/list/revoke; copia en MCP host como ia-mdi-issue-token)
```

Las skills canónicas están en `plugins/ia-mdi/skills`. Tras editarlas, ejecutar `python3 scripts/sync_plugin_skills.py` para actualizar los paquetes de plataforma.
