# Friendly Codex installer for IA MDI (Windows PowerShell).
$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir

function Find-Codex {
    if ($env:CODEX_BIN -and (Test-Path $env:CODEX_BIN)) { return $env:CODEX_BIN }
    $cmd = Get-Command codex -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallback = Join-Path $env:USERPROFILE ".codex\plugins\.plugin-appserver\codex.exe"
    if (Test-Path $fallback) { return $fallback }
    $fallbackNoExt = Join-Path $env:USERPROFILE ".codex\plugins\.plugin-appserver\codex"
    if (Test-Path $fallbackNoExt) { return $fallbackNoExt }
    throw "No encontré Codex CLI. Instala Codex o abre la app ChatGPT/Codex una vez."
}

$Codex = Find-Codex

if ($env:IA_MDI_SOURCE) {
    $Source = $env:IA_MDI_SOURCE
} elseif (Test-Path (Join-Path $RepoRoot ".agents\plugins\marketplace.json")) {
    $Source = $RepoRoot
} else {
    $Source = "RubenLezama/ia-mdi-codex-plugin"
}

$Token = $env:IA_MDI_TOKEN
if (-not $Token) {
    $secure = Read-Host "Pega tu IA_MDI_TOKEN (no se mostrará)" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $Token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

if (-not $Token) { throw "Falta el token personal IA_MDI_TOKEN." }
if ($Token -match "\s") { throw "El token no puede contener espacios." }

try {
    $body = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"ia-mdi-installer","version":"1.0"}}}'
    $headers = @{
        "Authorization" = "Bearer $Token"
        "Accept" = "application/json, text/event-stream"
    }
    $resp = Invoke-WebRequest -Uri "https://mcp-host.invalid:8447/fixture/mcp" -Method Post -ContentType "application/json" -Headers $headers -Body $body -TimeoutSec 15 -UseBasicParsing
    if ($resp.StatusCode -ne 200) { throw "HTTP $($resp.StatusCode)" }
    Write-Host "Token validado contra IA MDI."
} catch {
    throw "El servidor rechazó el token o no es alcanzable. Comprueba Tailscale y el token. Detalle: $($_.Exception.Message)"
}

Write-Host "Añadiendo marketplace..."
if ($Source -match "^[^/\\]+/[^/\\]+$") {
    & $Codex plugin marketplace add $Source --ref main
} else {
    & $Codex plugin marketplace add $Source
}

Write-Host "Instalando plugin IA MDI..."
& $Codex plugin add ia-mdi@mar-de-impulsos

$ConfigDir = Join-Path $env:USERPROFILE ".config\ia-mdi"
New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
$TokenFile = Join-Path $ConfigDir "token"
Set-Content -Path $TokenFile -Value $Token -NoNewline -Encoding ascii
icacls $TokenFile /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null

[Environment]::SetEnvironmentVariable("IA_MDI_TOKEN", $Token, "User")
$env:IA_MDI_TOKEN = $Token

Write-Host ""
Write-Host "IA MDI instalado en Codex."
Write-Host "Token guardado en $TokenFile y en la variable de usuario IA_MDI_TOKEN."
Write-Host "Cierra y vuelve a abrir la app ChatGPT/Codex para que cargue el token."
Write-Host "Prueba en Codex:"
Write-Host "  Llama a confirmar_fixture de mdi_fixture con valor sentinela-mdi y muéstrame el comprobante."
