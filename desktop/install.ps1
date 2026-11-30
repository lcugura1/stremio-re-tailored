# Installs this customised Stremio interface for the current user and adds a
# "Stremio Re-Tailored" shortcut to the desktop. Running it again updates the install.

param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'StremioReTailored'),
    [string]$ShortcutDir = [Environment]::GetFolderPath('Desktop'),
    # Port of the interface server to stop before replacing its files
    [int]$Port = 11480
)

$ErrorActionPreference = 'Stop'
# Package layout: <root>\build, <root>\desktop\install.ps1
$Source = Split-Path $PSScriptRoot -Parent
$StremioDir = Join-Path $env:LOCALAPPDATA 'Programs\Stremio'
$Shell = Join-Path $StremioDir 'stremio-shell-ng.exe'

if (-not (Test-Path $Shell)) {
    throw 'Stremio 5 nije instaliran. Preuzmi ga s https://www.stremio.com/downloads, instaliraj i pokreni ovo ponovno.'
}

if (-not (Test-Path (Join-Path $Source 'build\index.html'))) {
    throw "Paket je nepotpun: nema mape 'build' pored mape 'desktop'."
}

# Stop a running copy of the interface server so its files can be replaced,
# but only if it is ours (Stremio's bundled runtime or Node.js)
$Listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($Listener) {
    $Process = Get-Process -Id $Listener.OwningProcess -ErrorAction SilentlyContinue
    if ($Process -and $Process.ProcessName -in @('stremio-runtime', 'node')) {
        Stop-Process -Id $Process.Id -Force
        Start-Sleep -Milliseconds 500
    } elseif ($Process) {
        throw "Port $Port koristi drugi program ($($Process.ProcessName)). Zatvori ga pa pokreni instalaciju ponovno."
    }
}

# Only ever replace a folder that holds an earlier install of this package
if (Test-Path $InstallDir) {
    if (-not (Test-Path (Join-Path $InstallDir 'desktop\serve.js'))) {
        throw "Mapa $InstallDir vec postoji i nije prethodna instalacija ovog paketa. Nista nije promijenjeno."
    }
    Remove-Item $InstallDir -Recurse -Force
}

New-Item -ItemType Directory -Path $InstallDir | Out-Null
Copy-Item (Join-Path $Source 'build') $InstallDir -Recurse
Copy-Item (Join-Path $Source 'desktop') $InstallDir -Recurse

# Files from a downloaded zip carry the "from the internet" mark; clear it for these
Get-ChildItem $InstallDir -Recurse -File | Unblock-File

$Launcher = Join-Path $InstallDir 'desktop\start-stremio.ps1'
$ShortcutPath = Join-Path $ShortcutDir 'Stremio Re-Tailored.lnk'
$WScript = New-Object -ComObject WScript.Shell
$Shortcut = $WScript.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$Shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Launcher`""
$Shortcut.WorkingDirectory = $InstallDir
$Shortcut.IconLocation = "$Shell,0"
$Shortcut.Description = 'Stremio Re-Tailored: Stremio 5 s prilagodenim suceljem'
$Shortcut.Save()

Write-Host ''
Write-Host 'Gotovo!' -ForegroundColor Green
Write-Host "Instalirano u: $InstallDir"
Write-Host "Precac: $ShortcutPath"
Write-Host ''
Write-Host 'Potpuno zatvori Stremio (i iz trake kraj sata: desni klik -> Quit),'
Write-Host 'pa ga otvori preko precaca "Stremio Re-Tailored".'
