# IA MDI para DeepSeek Harness

Extensión oficial de IA MDI para **DeepSeek Harness (dsh)**. Incluye:

- las 6 skills de IA MDI (`ia-mdi`, `impulsoerp`, `google-workspace`, `calendario-correo`, `archivos-navegador`, `comprobar-ia-mdi`);
- los 7 servidores MCP remotos de `https://mcp.ideidev.com` con `Authorization: Bearer $IA_MDI_TOKEN`.

No contiene credenciales: el token se lee de la variable de entorno `IA_MDI_TOKEN`.

## 1. Token personal

Descarga `ia-mdi-token.txt` desde Impulsos ERP → **Trabajo → Extensiones IA MDI** y cárgalo en el entorno antes de abrir DeepSeek Harness.

```bash
# Linux/macOS
TOKEN_FILE="$HOME/Downloads/ia-mdi-token.txt"; [ -f "$TOKEN_FILE" ] || TOKEN_FILE="$HOME/Descargas/ia-mdi-token.txt"
export IA_MDI_TOKEN="$(tr -d '\r\n' < "$TOKEN_FILE")"
```

```powershell
# Windows PowerShell
$TokenFile = "$env:USERPROFILE\Downloads\ia-mdi-token.txt"
if (-not (Test-Path $TokenFile)) { $TokenFile = "$env:USERPROFILE\Descargas\ia-mdi-token.txt" }
$env:IA_MDI_TOKEN = (Get-Content $TokenFile -Raw).Trim()
```

`IA_MDI_TOKEN` debe estar presente en el proceso que arranca DeepSeek Harness (Web, CLI o la app Desktop).

## 2. Instalar la extensión

Descarga el ZIP público del repositorio (`https://github.com/RubenLezama/ia-mdi-codex-plugin/archive/refs/heads/main.zip`), descomprímelo y apunta al directorio `plugins/ia-mdi-deepseek`.

### Web / CLI

```bash
dsh plugin --profile web add "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-deepseek"
dsh web
```

### App Desktop

Abre la app una vez para inicializar su perfil, ciérrala completamente y después ejecuta:

```bash
dsh plugin --profile desktop add "$HOME/ia-mdi-codex-plugin-main/plugins/ia-mdi-deepseek"
```

Vuelve a abrir DeepSeek Harness.

No hace falta Git ni compilar: el paquete es un bundle de configuración + JavaScript ESM sin dependencias externas.

## 3. Comprobar

En DeepSeek Harness pide:

```text
Usa la skill comprobar-ia-mdi y llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi. Muéstrame el comprobante.
```

Debe aparecer el comprobante de `mdi_fixture` y las herramientas `mcp__mdi_*__*` en la sesión.

## Desinstalar

```bash
dsh plugin --profile web remove ia-mdi-deepseek
# o, para escritorio:
dsh plugin --profile desktop remove ia-mdi-deepseek
```

## Seguridad

- ERP y Google son solo lectura.
- Correo y Calendar requieren petición explícita y confirmación del usuario.
- El token se guarda solo en el entorno local; no lo pegues en chats, YAML ni configuración compartida.
- Si revocas el token en el ERP, deja de funcionar inmediatamente.
