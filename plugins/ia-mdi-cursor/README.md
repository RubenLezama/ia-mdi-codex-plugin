# IA MDI para Cursor

Plugin oficial de **Cursor** (`.cursor-plugin/plugin.json`). Incluye:

- las 6 skills de IA MDI;
- los 7 servidores MCP remotos en `mcp.json`;
- variable de plugin `IA_MDI_TOKEN` declarada en el manifiesto (el token no se guarda en el repo).

## Instalación

Descarga el ZIP público y copia el plugin en la carpeta local de Cursor:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
mkdir -p "$HOME/.cursor/plugins/local"
rm -rf "$HOME/.cursor/plugins/local/ia-mdi"
cp -R "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-cursor" "$HOME/.cursor/plugins/local/ia-mdi"
```

Reinicia Cursor o ejecuta **Developer: Reload Window**. En **Customize → Plugins**, configura la variable `IA_MDI_TOKEN` con el token de `ia-mdi-token.txt` y activa el plugin.

También se puede instalar desde el marketplace del repositorio (`.cursor-plugin/marketplace.json`).

## Verificar

Pide a Cursor:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```
