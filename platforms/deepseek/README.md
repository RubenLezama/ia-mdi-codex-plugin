# DeepSeek Harness

Extensión oficial para **DeepSeek Harness (dsh)**: paquete `plugins/ia-mdi-deepseek`.

Incluye las 6 skills de IA MDI y los 7 servidores MCP remotos (`mcp.ideidev.com`) mediante `@deepseek-ai/dsh-mcp-client`. No necesita Git, compilación ni dependencias npm adicionales.

## 1. Token personal

Genera o descarga `ia-mdi-token.txt` desde Impulsos ERP → **Trabajo → Extensiones IA MDI**.

Linux/macOS:

```bash
TOKEN_FILE="$HOME/Downloads/ia-mdi-token.txt"; [ -f "$TOKEN_FILE" ] || TOKEN_FILE="$HOME/Descargas/ia-mdi-token.txt"
export IA_MDI_TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
```

Windows PowerShell:

```powershell
$TokenFile = "$env:USERPROFILE\Downloads\ia-mdi-token.txt"
if (-not (Test-Path $TokenFile)) { $TokenFile = "$env:USERPROFILE\Descargas\ia-mdi-token.txt" }
$env:IA_MDI_TOKEN = (Get-Content $TokenFile -Raw).Trim()
```

La variable `IA_MDI_TOKEN` debe estar en el entorno del proceso que arranca DeepSeek Harness.

## 2. Descargar e instalar

Descarga el ZIP público y descomprímelo:

```bash
curl -fsSL https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip -o /tmp/ia-mdi-codex-plugin.zip
unzip -qo /tmp/ia-mdi-codex-plugin.zip -d "$HOME"
```

Windows PowerShell:

```powershell
Invoke-WebRequest -Uri "https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip" -OutFile "$env:TEMP\ia-mdi-codex-plugin.zip"
Expand-Archive -Path "$env:TEMP\ia-mdi-codex-plugin.zip" -DestinationPath $env:USERPROFILE -Force
```

### Perfil Web / CLI

```bash
dsh plugin --profile web add "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-deepseek"
dsh web
```

### App Desktop

Abre DeepSeek Harness Desktop una vez para inicializar el perfil `desktop`, ciérralo por completo y ejecuta:

```bash
dsh plugin --profile desktop add "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-deepseek"
```

Después vuelve a abrir la app. En Windows sustituye `$HOME` por `$env:USERPROFILE`.

## 3. Verificar

Comprueba que DeepSeek Harness lista las herramientas `mcp__mdi_*__*` y pide:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```

Si no aparecen las herramientas:

1. Confirma que `IA_MDI_TOKEN` está definido en la misma terminal/proceso que arrancó `dsh`.
2. Comprueba que el perfil es el correcto (`web` o `desktop`).
3. Reinicia DeepSeek Harness después de instalar la extensión.
4. Ejecuta `dsh --profile web --dump-config` (o `desktop`) y busca las filas `mcp-mdi-*`.

## 4. Desinstalar

```bash
dsh plugin --profile web remove ia-mdi-deepseek
dsh plugin --profile desktop remove ia-mdi-deepseek
```

## Seguridad

- No hay credenciales dentro del paquete.
- ERP y Google son solo lectura.
- Correo y Calendar requieren petición explícita y confirmación.
- El token se lee de `process.env.IA_MDI_TOKEN`; no lo escribas en `cordis.patch.yml`.
