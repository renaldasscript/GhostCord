# GhostCord installer for Windows (PowerShell).
# Downloads the latest release, replaces the old version, prints a banner.
param()

$ErrorActionPreference = 'Stop'
$Repo = if ($env:REPO) { $env:REPO } else { 'renaldasscript/GhostCord' }
$Asset = 'GhostCord.zip'

function Get-LatestRelease {
  $json = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest"
  return $json.tag_name
}

function Get-AssetUrl {
  param($Tag, $Name)
  $json = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$Tag"
  $asset = $json.assets | Where-Object { $_.name -eq $Name }
  if (-not $asset) { throw "Asset $Name not found" }
  return $asset.browser_download_url
}

function Show-Banner {
  Write-Host @'
   _____ _                   _ _   _____ _____ _   _ 
  |_   _| |                 | | | ____|_   _| |_| (_) 
    | | | |__   ___  __ _ __ | |   | __| __| | | |___  
    | | | '_ \ / _ \/ _` |/ _` || |   | _| |/ _` | __/  
    | | | | | |  __/ (_| | (_| || |___| | (_| | ||___ 
    |_| |_| |_|\___|\__,_|\__,_|_|_____|  \__,_| \__|    
'@
}

$tag = Get-LatestRelease
if (-not $tag) { Write-Error "Could not find a release"; exit 1 }
Write-Host "Latest release: $tag"

$url = Get-AssetUrl -Tag $tag -Name $Asset
$exe = "C:\Users\clubb\GhostCord\target\release\GhostCord.exe"

Write-Host "Downloading $Asset..."
$tmp = Join-Path $env:TEMP "GhostCordInstall"
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory -Path $tmp | Out-Null
Invoke-WebRequest -Uri $url -OutFile (Join-Path $tmp "$Asset") -UseBasicParsing

# Kill a running GhostCord so the file can be replaced.
Get-Process -Name GhostCord -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# Remove the old version, then install the new one.
$old = "C:\Users\clubb\GhostCord\GhostCord.exe"
if (Test-Path $old) { Remove-Item $old -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead((Join-Path $tmp "$Asset"))
try {
  foreach ($entry in $zip.Entries) {
    if ($entry.FullName -eq "GhostCord.exe") {
      $entry.ExtractToFile((Join-Path $env:TEMP "GhostCord.exe"), $true)
    }
  }
} finally { $zip.Dispose() }
Move-Item (Join-Path $env:TEMP "GhostCord.exe") $exe -Force

Show-Banner
Write-Host "GhostCord $tag installed to $exe"
