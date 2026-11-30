# Builds the friends' package: dist\stremio-re-tailored-<version>.zip with the current
# production build, the local server, the launcher and the installer.
# Run 'npx pnpm@11.8.0 run build' first.

param(
    [Parameter(Mandatory = $true)]
    [string]$Version
)

$ErrorActionPreference = 'Stop'

$Repo = Split-Path $PSScriptRoot -Parent
$Build = Join-Path $Repo 'build'
$Dist = Join-Path $Repo 'dist'
$Name = "stremio-re-tailored-$Version"
$Staging = Join-Path $Dist $Name
$Zip = Join-Path $Dist "$Name.zip"

if (-not (Test-Path (Join-Path $Build 'index.html'))) {
    throw "No build found in $Build. Run 'npx pnpm@11.8.0 run build' first."
}

if (Test-Path $Staging) { Remove-Item $Staging -Recurse -Force }
if (Test-Path $Zip) { Remove-Item $Zip -Force }
New-Item -ItemType Directory -Path (Join-Path $Staging 'desktop') -Force | Out-Null

# Source maps only help debugging and roughly double the download
Copy-Item $Build (Join-Path $Staging 'build') -Recurse
Get-ChildItem (Join-Path $Staging 'build') -Recurse -Filter '*.map' | Remove-Item -Force

foreach ($File in 'serve.js', 'start-stremio.ps1', 'install.ps1') {
    Copy-Item (Join-Path $PSScriptRoot $File) (Join-Path $Staging 'desktop')
}

# Windows text files: CRLF line endings so cmd.exe and Notepad read them reliably
foreach ($File in 'Instaliraj.cmd', 'PROCITAJ.txt') {
    $Text = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "package\$File"))
    $Text = $Text -replace "`r?`n", "`r`n"
    [IO.File]::WriteAllText((Join-Path $Staging $File), $Text, (New-Object Text.UTF8Encoding $false))
}

# Name every entry with '/' separators, which every unzip tool reads; Windows
# PowerShell's Compress-Archive and ZipFile both write '\', which some do not
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$Stream = [IO.File]::Open($Zip, [IO.FileMode]::Create)
$Archive = New-Object IO.Compression.ZipArchive($Stream, [IO.Compression.ZipArchiveMode]::Create)
try {
    Get-ChildItem $Staging -Recurse -File | ForEach-Object {
        $EntryName = "$Name/" + $_.FullName.Substring($Staging.Length + 1).Replace('\', '/')
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($Archive, $_.FullName, $EntryName, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally {
    $Archive.Dispose()
    $Stream.Dispose()
}
Remove-Item $Staging -Recurse -Force

Get-Item $Zip | Select-Object FullName, @{ Name = 'SizeMB'; Expression = { [math]::Round($_.Length / 1MB, 1) } }
