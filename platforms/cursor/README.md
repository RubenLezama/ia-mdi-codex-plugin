# Cursor

Plugin oficial de **Cursor** en `plugins/ia-mdi-cursor`.

Incluye `.cursor-plugin/plugin.json`, `mcp.json` con los 7 servidores MCP remotos, la variable de plugin `IA_MDI_TOKEN` y las 6 skills de IA MDI.

## Instalación

Descarga el ZIP público y copia el plugin en la carpeta local de Cursor:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
mkdir -p "$HOME/.cursor/plugins/local"
rm -rf "$HOME/.cursor/plugins/local/ia-mdi"
cp -R "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-cursor" "$HOME/.cursor/plugins/local/ia-mdi"
```

Windows PowerShell:

```powershell
Invoke-WebRequest -Uri "https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip" -OutFile "$env:TEMP\ia-mdi-codex-plugin.zip"
Expand-Archive -Path "$env:TEMP\ia-mdi-codex-plugin.zip" -DestinationPath $env:USERPROFILE -Force
New-Item -ItemType Directory -Force "$env:USERPROFILE\.cursor\plugins\local" | Out-Null
Remove-Item -Recurse -Force "$env:USERPROFILE\.cursor\plugins\local\ia-mdi" -ErrorAction SilentlyContinue
Copy-Item -Recurse -Force "$env:USERPROFILE\ia-mdi-codex-plugin-main\plugins\ia-mdi-cursor" "$env:USERPROFILE\.cursor\plugins\local\ia-mdi"
```

Reinicia Cursor o ejecuta **Developer: Reload Window**. En **Customize → Plugins**, configura la variable `IA_MDI_TOKEN` con el token de `ia-mdi-token.txt` y activa el plugin.

El repositorio también publica `.cursor-plugin/marketplace.json` para importarlo como marketplace.

## Verificar

Pide a Cursor:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```
