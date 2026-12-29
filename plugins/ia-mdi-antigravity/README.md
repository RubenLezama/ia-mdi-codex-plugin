# IA MDI para Google Antigravity

Plugin nativo de **Google Antigravity** (`plugin.json` + `mcp_config.json`). Incluye:

- las 6 skills de IA MDI;
- los 7 servidores MCP remotos con la variable de plugin `IA_MDI_TOKEN`;
- reglas persistentes de uso de IA MDI.

## Instalación

Descarga el ZIP público y descomprímelo:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
```

Instala con la CLI de Antigravity:

```bash
agy plugin install "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-antigravity"
```

O copia la carpeta manualmente a `~/.gemini/config/plugins/ia-mdi-antigravity` (Windows: `%USERPROFILE%\.gemini\config\plugins\ia-mdi-antigravity`).

Abre **Plugins → Installed** en Antigravity, activa el plugin e introduce tu `IA_MDI_TOKEN` de `ia-mdi-token.txt` en la pantalla de configuración de variables.

## Verificar

Pide a Antigravity:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```
