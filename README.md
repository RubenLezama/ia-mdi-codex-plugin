# IA MDI · Codex plugin

Universal Codex app plugin for Mar de Impulsos. It connects the user's normal Codex app to the company IA MDI MCP services over HTTPS through Tailscale:

- ImpulsoERP (read-only)
- Google Workspace (Drive, Gmail, Manual Maestro; read-only)
- Google Calendar (read/write with explicit confirmation and idempotency)
- Authorized mail send/reply (with explicit confirmation and idempotency)
- Downloadable files and images
- Read-only browser for public HTTPS pages requested by the user
- Installation verification fixture

The plugin contains only manifests, skills and remote MCP declarations. It has no executables, no local scripts, no OS-specific paths and no bundled credentials. It works the same on Windows, macOS and Linux with any Codex app installation.

## Requirements

1. Codex app installed.
2. Tailscale installed, connected and logged into the company tailnet, so `mcp-host.invalid` is reachable.
3. A personal `IA_MDI_TOKEN` issued by the administrator.
4. Access to this private repository (GitHub collaborator access or a local checkout supplied by the administrator).

## Install

### Codex app UI

Add the marketplace from `RubenLezama/ia-mdi-codex-plugin` (or from a local clone path), then install and enable the plugin `ia-mdi` from the `mar-de-impulsos` marketplace.

### Codex CLI (same commands on Windows, macOS and Linux)

```bash
codex plugin marketplace add RubenLezama/ia-mdi-codex-plugin --ref main
codex plugin add ia-mdi@mar-de-impulsos
```

If you already have a local checkout:

```bash
codex plugin marketplace add /path/to/ia-mdi-codex-plugin
codex plugin add ia-mdi@mar-de-impulsos
```

The private repository needs an authenticated GitHub session for your account, or use a local checkout. Never commit tokens or personal configuration.

## Configure the personal token

The plugin reads the bearer token from the environment variable `IA_MDI_TOKEN`. The token identifies the user on the server; it is not shared between users.

### Windows

Open PowerShell and run:

```powershell
setx IA_MDI_TOKEN "your-personal-token"
```

Fully quit Codex app (including the system tray icon) and start it again. `setx` applies to new processes, so an already-open app will not see the variable.

You can also set it from **System Properties → Environment Variables → User variables → New** with name `IA_MDI_TOKEN`.

### macOS

For a GUI app launched from Finder, export the variable into the GUI session and restart the app:

```bash
launchctl setenv IA_MDI_TOKEN "your-personal-token"
```

You can also add `export IA_MDI_TOKEN="your-personal-token"` to your shell profile if you launch Codex from a terminal.

### Linux

Add the export to your desktop session or shell profile:

```bash
export IA_MDI_TOKEN="your-personal-token"
```

Then log out/in (or restart Codex app from a shell that has the variable). Do not paste tokens into chats, repositories or scripts committed to Git.

## Verify

1. Open Codex app and confirm that the plugin `IA MDI` is enabled.
2. Ask Codex to use the `comprobar-ia-mdi` skill, or run:
   `Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.`
3. The expected result is a receipt such as `MDI21-receipt` (the MCP server host receipt).
4. Then try read-only checks:
   - `consultar_google` with `accion: "drive_listar"` (Drive listing).
   - `erp_catalogo` (ERP catalog; requires the ImpulsoERP API to be responsive).
   - `calendarios_listar` (Calendar listing).

If the plugin reports `unauthorized`, check that Tailscale is connected, `IA_MDI_TOKEN` contains the personal token and Codex app was restarted after setting it.

## Permissions and safety

- ERP and Google Workspace MCP servers are read-only.
- Mail send/reply and Calendar event creation require an explicit user request and confirmation. The server applies idempotency keys (`clave_envio` / `clave_operacion`) and per-profile allowed destinations/calendars.
- File and browser ownership uses the user's existing IA MDI account ID, so files and browser state stay isolated per user.
- Image generation is subject to the account permission configured on the files service.
- The plugin never contains credentials. Personal tokens are stored only on the server (hashed) and in the user's local environment.

## Remote endpoints

All endpoints are HTTPS on the private Tailscale host `mcp-host.invalid:8447` and require the personal bearer token:

| MCP server | Endpoint | Capability |
| --- | --- | --- |
| `mdi_fixture` | `/fixture/mcp` | Connectivity receipt |
| `mdi_erp` | `/erp/mcp` | ImpulsoERP read-only API |
| `mdi_google` | `/google/mcp` | Drive, Gmail, Manual Maestro read-only |
| `mdi_calendar` | `/calendar/mcp` | Calendar read/write |
| `mdi_mail` | `/mail/mcp` | Authorized send/reply |
| `mdi_archivos` | `/files/mcp` | File/image generation |
| `mdi_navegador` | `/browser/mcp` | Read-only chat browser |

The server maps each token hash to the user's Linux profile and IA MDI account ID (`perfil1`, `perfil2`, `perfil3`). Token hashes are kept in `/etc/ia-mdi-codex-pilot/mcp-users.json` on `MCP host`; plaintext tokens are kept only in root-owned `/root/ia-mdi-codex-tokens.txt`.

## Repository layout

```text
.agents/plugins/marketplace.json      Codex marketplace `mar-de-impulsos`
plugins/ia-mdi/
  .codex-plugin/plugin.json           Plugin manifest
  .mcp.json                           Remote HTTP MCP server declarations
  assets/marca.png                    Plugin logo
  skills/ia-mdi/SKILL.md              General rules and server guide
  skills/comprobar-ia-mdi/SKILL.md    Installation check
  skills/impulsoerp/SKILL.md          ERP workflow
  skills/google-workspace/SKILL.md    Google workflow
  skills/calendario-correo/SKILL.md   Calendar and mail workflow
  skills/archivos-navegador/SKILL.md  Files, images and browser workflow
```
