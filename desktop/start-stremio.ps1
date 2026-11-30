# Opens Stremio 5 with this customised interface instead of the official one.
# Starts the local interface server first when it is not already running.

$ErrorActionPreference = 'Stop'

$Port = 11480
$Repo = Split-Path $PSScriptRoot -Parent
$Shell = Join-Path $env:LOCALAPPDATA 'Programs\Stremio\stremio-shell-ng.exe'
$Url = "http://127.0.0.1:$Port/"

if (-not (Test-Path $Shell)) {
    throw "Stremio 5 is not installed (expected $Shell)."
}

if (-not (Test-Path (Join-Path $Repo 'build\index.html'))) {
    throw "No build found. Run 'npx pnpm@11.8.0 run build' in $Repo first."
}

$Listening = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $Listening) {
    Start-Process node -ArgumentList "`"$PSScriptRoot\serve.js`"", $Port -WindowStyle Hidden

    # Wait up to 5 seconds for the server to answer before opening the shell
    for ($i = 0; $i -lt 50; $i++) {
        try {
            Invoke-WebRequest -UseBasicParsing $Url -TimeoutSec 1 | Out-Null
            break
        } catch {
            Start-Sleep -Milliseconds 100
        }
    }
}

Start-Process $Shell -ArgumentList "--webui-url=$Url"
