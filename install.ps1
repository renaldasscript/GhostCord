param()

$ErrorActionPreference = 'Stop'
$Repo = if ($env:REPO) { $env:REPO } else { 'renaldasscript/GhostCord' }
$Asset = 'GhostCord.zip'

function Get-LatestRelease {
  $headers = @{ 'User-Agent' = 'GhostCord-Installer' }
  $json = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $headers
  return $json.tag_name
}

function Get-AssetUrl {
  param($Tag, $Name)
  $headers = @{ 'User-Agent' = 'GhostCord-Installer' }
  $json = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/tags/$Tag" -Headers $headers
  $asset = $json.assets | Where-Object { $_.name -eq $Name }
  if (-not $asset) { throw "Asset $Name not found in release $Tag" }
  return $asset.browser_download_url
}

function Show-Banner {
  Write-Host '   _____ _                   _   _____              _' -ForegroundColor Cyan
  Write-Host '  / ____| |                 | | / ____|            | |' -ForegroundColor Cyan
  Write-Host ' | |  __| |__   ___  ___ ___| || |     ___  _ __ __| |' -ForegroundColor Cyan
  Write-Host ' | | |_ | ''_ \ / _ \/ __/ __| || |    / _ \| ''__/ _ |' -ForegroundColor Cyan
  Write-Host ' | |__| | | | | (_) \__ \__ \ || |___| (_) | | | (_| |' -ForegroundColor Cyan
  Write-Host '  \_____|_| |_|\___/|___/___/_(_)_____\___/|_|  \__,_|' -ForegroundColor Cyan
  Write-Host ''
}

Show-Banner
Write-Host 'GhostCord Installer (Windows)' -ForegroundColor Cyan
$Tag = Get-LatestRelease
$Url = Get-AssetUrl -Tag $Tag -Name $Asset
Write-Host "Latest release: $Tag" -ForegroundColor Green
$Tmp = Join-Path $env:TEMP ("ghostcord-" + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null
$Zip = Join-Path $Tmp $Asset
Write-Host "Downloading $Asset..." -ForegroundColor Yellow
$headers = @{ 'User-Agent' = 'GhostCord-Installer' }
Invoke-WebRequest -Uri $Url -OutFile $Zip -Headers $headers -UseBasicParsing

Get-Process GhostCord -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

$Dst = Join-Path $env:LOCALAPPDATA 'GhostCord'
New-Item -ItemType Directory -Force -Path $Dst | Out-Null

Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
$extractDir = Join-Path $Tmp 'extract'
if (Test-Path $extractDir) { Remove-Item -Recurse -Force $extractDir }
New-Item -ItemType Directory -Force -Path $extractDir | Out-Null
[System.IO.Compression.ZipFile]::ExtractToDirectory($Zip, $extractDir)

$exe = Get-ChildItem -Path $extractDir -Recurse -Filter 'GhostCord.exe' | Select-Object -First 1
if (-not $exe) { throw 'GhostCord.exe not found in archive' }
Copy-Item $exe.FullName (Join-Path $Dst 'GhostCord.exe') -Force

$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
New-Item -ItemType Directory -Force -Path $startMenu | Out-Null
$shortcut = Join-Path $startMenu 'GhostCord.lnk'
$wsh = New-Object -ComObject WScript.Shell
$sc = $wsh.CreateShortcut($shortcut)
$sc.TargetPath = Join-Path $Dst 'GhostCord.exe'
$sc.WorkingDirectory = $Dst
$sc.Description = 'GhostCord'
$sc.Save()

Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue

Write-Host ''
Show-Banner
Write-Host "Installed to $Dst\GhostCord.exe" -ForegroundColor Green
Write-Host 'Launching GhostCord...' -ForegroundColor Green
Start-Process -FilePath (Join-Path $Dst 'GhostCord.exe')