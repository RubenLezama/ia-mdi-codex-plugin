# IA MDI para OpenCode

Extensión oficial IA MDI para **OpenCode 2**. Incluye `opencode.json` con los 7 servidores MCP remotos y las 6 skills de IA MDI.

## Instalación

Descarga el ZIP público y descomprímelo:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
```

Copia las skills y fusiona la configuración MCP:

```bash
mkdir -p "$HOME/.config/opencode/skills"
cp -R "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-opencode/skills/"* "$HOME/.config/opencode/skills/"
cp "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-opencode/opencode.json" "$HOME/.config/opencode/opencode.json"
```

Si ya tienes `opencode.json`, copia solo el bloque `mcp.servers` del archivo en vez de sobrescribirlo.

Carga `IA_MDI_TOKEN` desde `ia-mdi-token.txt` antes de arrancar OpenCode:

```bash
TOKEN_FILE="$HOME/Downloads/ia-mdi-token.txt"; [ -f "$TOKEN_FILE" ] || TOKEN_FILE="$HOME/Descargas/ia-mdi-token.txt"
export IA_MDI_TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
```

## Verificar

```bash
opencode mcp list
```

Pide a OpenCode:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```
