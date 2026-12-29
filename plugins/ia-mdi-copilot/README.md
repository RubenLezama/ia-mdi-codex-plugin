# IA MDI para GitHub Copilot

Extensión oficial IA MDI para **VS Code Copilot harness** y **GitHub Copilot CLI** local. Incluye las 6 skills de IA MDI y la configuración portable de los 7 servidores MCP remotos.

## Instalación

Descarga el ZIP público y descomprímelo:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
```

En VS Code: **Chat: Open Customizations → Plugins → añadir plugin desde carpeta local** y selecciona `plugins/ia-mdi-copilot`.

Copia la configuración MCP portable:

```bash
mkdir -p ~/.copilot
cp "$HOME/ia-mdi-codex-plugin-main/platforms/copilot/mcp-config.json" ~/.copilot/mcp-config.json
```

Carga `IA_MDI_TOKEN` desde tu `ia-mdi-token.txt` antes de abrir VS Code/Copilot CLI.

## Verificar

```bash
copilot mcp list
```

Pide en Copilot:

```text
Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante.
```
