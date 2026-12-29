# Friendly Codex installer for IA MDI (Windows PowerShell 5.1+).
#
# Validates a personal token, downloads the public plugin marketplace as a ZIP
# (Git is NOT required), installs the plugin, configures IA_MDI_TOKEN and
# verifies that all seven IA MDI MCP servers are enabled before reporting
# success. The token is never printed.
param(
    [string]$TokenFile = $env:IA_MDI_TOKEN_FILE,
    [string]$Source = $env:IA_MDI_SOURCE,
    [string]$Ref = $(if ($env:IA_MDI_MARKETPLACE_REF) { $env:IA_MDI_MARKETPLACE_REF } else { "main" }),
    [switch]$Help
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

if ($Help) {
    Write-Host "Usage: install-codex.ps1 [-TokenFile PATH] [-Source SOURCE] [-Ref REF]"
    Write-Host "Environment variables: IA_MDI_TOKEN_FILE, IA_MDI_TOKEN, IA_MDI_SOURCE, IA_MDI_MARKETPLACE_REF, CODEX_BIN"
    Write-Host "If no token file is given, looks for ia-mdi-token.txt in Downloads, Descargas, current folder and TEMP."
    Write-Host "Remote sources are downloaded as ZIP; Git is not required. Local source folders with .agents\\plugins\\marketplace.json are also accepted."
    exit 0
}

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $ScriptDir
$DefaultRepo = "RubenLezama/ia-mdi-codex-plugin"
$RequiredServers = @(
    "mdi_archivos",
    "mdi_calendar",
    "mdi_erp",
    "mdi_fixture",
    "mdi_google",
    "mdi_mail",
    "mdi_navegador"
)

function Find-Codex {
    if ($env:CODEX_BIN -and (Test-Path -LiteralPath $env:CODEX_BIN)) { return $env:CODEX_BIN }
    $cmd = Get-Command codex -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallback = Join-Path $env:USERPROFILE ".codex\plugins\.plugin-appserver\codex.exe"
    if (Test-Path -LiteralPath $fallback) { return $fallback }
    $fallbackNoExt = Join-Path $env:USERPROFILE ".codex\plugins\.plugin-appserver\codex"
    if (Test-Path -LiteralPath $fallbackNoExt) { return $fallbackNoExt }
    throw "Codex CLI not found. Install Codex or open the ChatGPT/Codex desktop app once."
}

function Invoke-CodexChecked {
    param([string[]]$CliArgs)
    & $Codex @CliArgs
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw ("Codex command failed (exit {0}): codex {1}" -f $exitCode, ($CliArgs -join " "))
    }
}

function Resolve-MarketplaceFolder {
    param([string]$SourceSpec, [string]$RefName)

    if ($SourceSpec -match "^[^/\\]+/[^/\\]+$") {
        $safeRef = $RefName
        if (-not $safeRef) { $safeRef = "main" }
        $url = "https://github.com/$SourceSpec/archive/$safeRef.zip"
        $zipPath = Join-Path $env:TEMP ("ia-mdi-" + [Guid]::NewGuid().ToString("N") + ".zip")
        $extractPath = Join-Path $env:TEMP ("ia-mdi-" + [Guid]::NewGuid().ToString("N"))
        Write-Host "Downloading IA MDI plugin archive (Git is not required)..."
        try {
            $null = Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing -TimeoutSec 120
        } catch {
            throw "Could not download the IA MDI plugin archive from $url. Check internet/proxy access. Detail: $($_.Exception.Message)"
        }
        try {
            Expand-Archive -LiteralPath $zipPath -DestinationPath $extractPath -Force
        } catch {
            throw "Could not extract the IA MDI plugin archive. Detail: $($_.Exception.Message)"
        }
        $manifest = Get-ChildItem -LiteralPath $extractPath -Recurse -Filter "marketplace.json" -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match "\.agents[\\/]plugins[\\/]marketplace\.json$" } |
            Select-Object -First 1
        if (-not $manifest) {
            throw "The downloaded plugin archive does not contain .agents/plugins/marketplace.json."
        }
        $downloadedRoot = $manifest.Directory
        for ($i = 0; $i -lt 2; $i++) { $downloadedRoot = $downloadedRoot.Parent }
        $localAppData = $env:LOCALAPPDATA
        if (-not $localAppData) { $localAppData = Join-Path $env:USERPROFILE "AppData\Local" }
        $stableParent = Join-Path $localAppData "IA-MDI"
        $stableRoot = Join-Path $stableParent "marketplace"
        New-Item -ItemType Directory -Force -Path $stableParent | Out-Null
        if (Test-Path -LiteralPath $stableRoot) {
            try {
                Remove-Item -LiteralPath $stableRoot -Recurse -Force
            } catch {
                throw "Could not update the local IA MDI marketplace folder. Close Codex/ChatGPT and retry. Detail: $($_.Exception.Message)"
            }
        }
        New-Item -ItemType Directory -Force -Path $stableRoot | Out-Null
        try {
            Get-ChildItem -LiteralPath $downloadedRoot.FullName -Force |
                Copy-Item -Destination $stableRoot -Recurse -Force
        } finally {
            Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
            Remove-Item -LiteralPath $extractPath -Recurse -Force -ErrorAction SilentlyContinue
        }
        if (-not (Test-Path -LiteralPath (Join-Path $stableRoot ".agents\plugins\marketplace.json"))) {
            throw "The local IA MDI marketplace was not prepared correctly."
        }
        return $stableRoot
    }

    $localSource = (Resolve-Path -LiteralPath $SourceSpec).Path
    if (-not (Test-Path -LiteralPath (Join-Path $localSource ".agents\plugins\marketplace.json"))) {
        throw "Source folder does not contain .agents\\plugins\\marketplace.json: $localSource"
    }
    return $localSource
}

$Codex = Find-Codex

if (-not $Source) {
    if (Test-Path -LiteralPath (Join-Path $RepoRoot ".agents\plugins\marketplace.json")) {
        $Source = $RepoRoot
    } else {
        $Source = $DefaultRepo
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

if ($TokenFile) {
    if (-not (Test-Path -LiteralPath $TokenFile)) { throw "Token file not found: $TokenFile" }
    $Token = ([IO.File]::ReadAllText($TokenFile)).Trim()
    Remove-Item Env:IA_MDI_TOKEN -ErrorAction SilentlyContinue
}

if (-not $Token) {
    try { $interactive = -not [Console]::IsInputRedirected } catch { $interactive = $false }
    if (-not $interactive) {
        throw "No token provided. Save the token file from the ERP in Downloads\\ia-mdi-token.txt or run with -TokenFile `"$env:USERPROFILE\Downloads\ia-mdi-token.txt`"."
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
    $resp = Invoke-WebRequest -Uri "https://mcp.ideidev.com/fixture/mcp" -Method Post -ContentType "application/json" -Headers $headers -Body $body -TimeoutSec 20 -UseBasicParsing
    if ($resp.StatusCode -ne 200) { throw "HTTP $($resp.StatusCode)" }
    Write-Host "Token validated against IA MDI."
} catch {
    throw "The IA MDI server rejected the token or is not reachable. Check your internet connection, Windows proxy/TLS settings and the token, then try again. Detail: $($_.Exception.Message)"
}

$MarketplaceFolder = Resolve-MarketplaceFolder -SourceSpec $Source -RefName $Ref

Write-Host "Registering Mar de Impulsos marketplace..."
Invoke-CodexChecked -CliArgs @("plugin", "marketplace", "add", $MarketplaceFolder)
Write-Host "Installing IA MDI plugin..."
Invoke-CodexChecked -CliArgs @("plugin", "add", "ia-mdi@mar-de-impulsos")

$ConfigDir = Join-Path $env:USERPROFILE ".config\ia-mdi"
New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
$TokenPath = Join-Path $ConfigDir "token"
[IO.File]::WriteAllText($TokenPath, $Token, [System.Text.Encoding]::ASCII)
try {
    icacls $TokenPath /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null
} catch {
}

[Environment]::SetEnvironmentVariable("IA_MDI_TOKEN", $Token, "User")
$env:IA_MDI_TOKEN = $Token

Write-Host "Verifying IA MDI MCP servers..."
$mcpLines = & $Codex mcp list 2>&1
$mcpExit = $LASTEXITCODE
if ($mcpExit -ne 0) {
    throw "Codex MCP verification failed (exit $mcpExit). Run 'codex mcp list' and check the plugin installation."
}
$mcpText = (($mcpLines | ForEach-Object { "$_" }) -join "`n")
$mcpText = [regex]::Replace($mcpText, "`e\[[0-9;]*m", "")
$missingServers = @()
foreach ($name in $RequiredServers) {
    if ($mcpText -notmatch ("(?m)^\s*" + [regex]::Escape($name) + "\s+.*\benabled\b")) {
        $missingServers += $name
    }
}
if ($missingServers.Count -gt 0) {
    throw ("IA MDI plugin was installed but these MCP servers are not enabled: " + ($missingServers -join ", ") + ". Restart Codex and run 'codex mcp list'.")
}
Write-Host "Verified all 7 IA MDI MCP servers are enabled."

Write-Host ""
Write-Host "IA MDI installed in Codex."
Write-Host "Token stored in $TokenPath and in the user environment variable IA_MDI_TOKEN."
if ($TokenFile) {
    Write-Host "Delete the downloaded token file after installation: $TokenFile"
}
Write-Host "Close and reopen the ChatGPT/Codex app so it picks up the token and plugin."
Write-Host "Then ask Codex:"
Write-Host "  Call confirmar_fixture from mdi_fixture with valor sentinela-mdi and show me the receipt."
