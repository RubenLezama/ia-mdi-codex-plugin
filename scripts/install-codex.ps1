# Friendly Codex installer for IA MDI (Windows PowerShell).
#
# Can run interactively (hidden token prompt), from a downloaded token file, or
# from the GitHub release asset. The token is never printed and is validated
# before being stored in the user profile.
param(
    [string]$TokenFile = $env:IA_MDI_TOKEN_FILE,
    [string]$Source = $env:IA_MDI_SOURCE,
    [string]$Ref = $(if ($env:IA_MDI_MARKETPLACE_REF) { $env:IA_MDI_MARKETPLACE_REF } else { "main" }),
    [switch]$Help
)

$ErrorActionPreference = "Stop"

if ($Help) {
    Write-Host "Usage: install-codex.ps1 [-TokenFile PATH] [-Source SOURCE] [-Ref REF]"
    Write-Host "Environment variables: IA_MDI_TOKEN_FILE, IA_MDI_TOKEN, IA_MDI_SOURCE, IA_MDI_MARKETPLACE_REF, CODEX_BIN"
    Write-Host "If no token file is given, looks for ia-mdi-token.txt in Downloads, Descargas, current folder and TEMP."
    exit 0
}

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
    throw "Codex CLI not found. Install Codex or open the ChatGPT/Codex desktop app once."
}

$Codex = Find-Codex

if (-not $Source) {
    if (Test-Path (Join-Path $RepoRoot ".agents\plugins\marketplace.json")) {
        $Source = $RepoRoot
    } else {
        $Source = "RubenLezama/ia-mdi-codex-plugin"
    }
}

$Token = $env:IA_MDI_TOKEN
if (-not $Token -and -not $TokenFile) {
    $candidates = @(
        (Join-Path $env:USERPROFILE "Downloads\ia-mdi-token.txt"),
        (Join-Path $env:USERPROFILE "Descargas\ia-mdi-token.txt"),
        (Join-Path (Get-Location).Path "ia-mdi-token.txt"),
        (Join-Path $env:TEMP "ia-mdi-token.txt")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            $TokenFile = $candidate
            Write-Host "Using token file: $TokenFile"
            break
        }
    }
}

if ($Token) {
    Remove-Item Env:IA_MDI_TOKEN -ErrorAction SilentlyContinue
} elseif ($TokenFile) {
    if (-not (Test-Path $TokenFile)) { throw "Token file not found: $TokenFile" }
    $Token = ([IO.File]::ReadAllText($TokenFile)).Trim()
} else {
    try { $interactive = -not [Console]::IsInputRedirected } catch { $interactive = $false }
    if (-not $interactive) {
        throw "No token provided. Save the token file from the ERP in Downloads\ia-mdi-token.txt or run with -TokenFile `"$env:USERPROFILE\Downloads\ia-mdi-token.txt`"."
    }
    $secure = Read-Host "Paste your IA MDI personal token (hidden, not printed)" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $Token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

if (-not $Token) { throw "Missing personal IA MDI token." }
$Token = $Token.Trim()
if ($Token -match "\s") { throw "The token cannot contain spaces or line breaks." }

try {
    $body = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"ia-mdi-installer","version":"1.0"}}}'
    $headers = @{
        "Authorization" = "Bearer $Token"
        "Accept" = "application/json, text/event-stream"
    }
    $resp = Invoke-WebRequest -Uri "https://mcp.ideidev.com/fixture/mcp" -Method Post -ContentType "application/json" -Headers $headers -Body $body -TimeoutSec 15 -UseBasicParsing
    if ($resp.StatusCode -ne 200) { throw "HTTP $($resp.StatusCode)" }
    Write-Host "Token validated against IA MDI."
} catch {
    throw "The IA MDI server rejected the token or is not reachable. Check your internet connection and the token, then try again. Detail: $($_.Exception.Message)"
}

Write-Host "Adding Mar de Impulsos marketplace..."
if ($Source -match "^[^/\\]+/[^/\\]+$") {
    & $Codex plugin marketplace add $Source --ref $Ref
} else {
    & $Codex plugin marketplace add $Source
}

Write-Host "Installing IA MDI plugin..."
& $Codex plugin add ia-mdi@mar-de-impulsos

$ConfigDir = Join-Path $env:USERPROFILE ".config\ia-mdi"
New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
$TokenPath = Join-Path $ConfigDir "token"
[IO.File]::WriteAllText($TokenPath, $Token, [System.Text.Encoding]::ASCII)
icacls $TokenPath /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null

[Environment]::SetEnvironmentVariable("IA_MDI_TOKEN", $Token, "User")
$env:IA_MDI_TOKEN = $Token

Write-Host ""
Write-Host "IA MDI installed in Codex."
Write-Host "Token stored in $TokenPath and in the user environment variable IA_MDI_TOKEN."
if ($TokenFile) {
    Write-Host "Delete the downloaded token file after installation: $TokenFile"
}
Write-Host "Close and reopen the ChatGPT/Codex app so it picks up the token."
Write-Host "Then ask Codex:"
Write-Host "  Call confirmar_fixture from mdi_fixture with valor sentinela-mdi and show me the receipt."
