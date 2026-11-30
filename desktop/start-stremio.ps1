# Opens Stremio 5 with this customised interface instead of the official one.
# Starts the local interface server first when it is not already running.

$ErrorActionPreference = 'Stop'

$Port = 11480
$Repo = Split-Path $PSScriptRoot -Parent
$StremioDir = Join-Path $env:LOCALAPPDATA 'Programs\Stremio'
$Shell = Join-Path $StremioDir 'stremio-shell-ng.exe'
# Stremio ships its own Node.js runtime, so no separate Node install is needed
$Runtime = Join-Path $StremioDir 'stremio-runtime.exe'
$Origin = "http://127.0.0.1:$Port/"
# The interface talks to the streaming server through the local server's /server/
# path, on its own origin, so the streaming server's CORS policy can stay strict
$ServerUrl = [uri]::EscapeDataString("$($Origin)server/")
$Url = "$($Origin)#/?streamingServerUrl=$ServerUrl"

if (-not (Test-Path $Shell)) {
    throw "Stremio 5 is not installed (expected $Shell)."
}

if (-not (Test-Path (Join-Path $Repo 'build\index.html'))) {
    throw "No build found in $Repo\build. Build the interface or reinstall the package."
}

$Listening = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $Listening) {
    Start-Process $Runtime -ArgumentList "`"$PSScriptRoot\serve.js`"", $Port -WindowStyle Hidden

    # Wait up to 5 seconds for the server to answer before opening the shell
    for ($i = 0; $i -lt 50; $i++) {
        try {
            Invoke-WebRequest -UseBasicParsing $Origin -TimeoutSec 1 | Out-Null
            break
        } catch {
            Start-Sleep -Milliseconds 100
        }
    }
}

Start-Process $Shell -ArgumentList "--webui-url=$Url"
