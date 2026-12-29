<#
.SYNOPSIS
  Compiles the Inno Setup installer(s) from the built Windows zip(s).

.DESCRIPTION
  For every claude-desktop-extra-<version>-windows-<arch>.zip in -Dist (or the
  one given with -Zip): unzip it, extract its app.zip, run ISCC.exe over
  packaging/windows/claude-desktop-extra.iss, and write
  <name>-setup.exe and <name>-setup.exe.sha256 next to the zip.

  Needs Inno Setup 6.3 or newer: ISCC.exe on PATH, in the default install
  folders, or passed with -Iscc. Used by scripts/windows/build-windows-wsl.sh
  and the Build Windows workflow's installer job.

.EXAMPLE
  ./scripts/windows/build-installer.ps1 -Dist dist
#>
param(
  [string]$Dist = (Join-Path $PSScriptRoot '..\..\dist'),
  [string]$Zip = '',
  [string]$Iscc = '',
  [string]$WorkDir = ''
)
$ErrorActionPreference = 'Stop'

if (-not $Iscc) {
  $cands = @(
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    'C:\Program Files\Inno Setup 6\ISCC.exe',
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
  )
  $Iscc = $cands | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $Iscc) {
    $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($cmd) { $Iscc = $cmd.Source }
  }
}
if (-not $Iscc) { throw 'ISCC.exe (Inno Setup 6.3 or newer) not found: install Inno Setup or pass -Iscc' }
$iss = Join-Path $PSScriptRoot '..\..\packaging\windows\claude-desktop-extra.iss'
if (-not (Test-Path $iss)) { throw "missing $iss" }

$Dist = (Resolve-Path $Dist).Path
$zips = if ($Zip) { @(Get-Item $Zip) } else { @(Get-ChildItem $Dist -Filter '*-windows-*.zip') }
if (-not $zips.Count) { throw "no *-windows-*.zip in $Dist" }

foreach ($z in $zips) {
  $name = $z.BaseName
  $version = $name -replace '^claude-desktop-extra-(.*)-windows-[^-]+$', '$1'
  $arch = $name -replace '^.*-windows-([^-]+)$', '$1'
  if (-not $version -or -not $arch -or $version -eq $name) { throw "cannot read version/arch from $($z.Name)" }
  $work = if ($WorkDir) { Join-Path $WorkDir $arch } else { Join-Path $env:TEMP "cdb-installer-$arch" }
  if (Test-Path $work) { Remove-Item -Recurse -Force $work }
  New-Item -ItemType Directory -Force -Path $work | Out-Null
  try {
    Expand-Archive $z.FullName -DestinationPath $work
    $stage = Get-ChildItem $work -Directory | Select-Object -First 1
    if (-not $stage) { throw "zip $($z.Name) has no top folder" }
    $app = Join-Path $work 'app'
    Expand-Archive (Join-Path $stage.FullName 'app.zip') -DestinationPath $app
    if (-not (Test-Path (Join-Path $app 'claude.exe'))) { throw "claude.exe missing in the $arch app tree" }
    & $Iscc "/DAppVersion=$version" "/DAppArch=$arch" "/DAppTree=$app" "/DStageDir=$($stage.FullName)" "/DOutputDir=$Dist" "/DOutputBaseFilename=$name-setup" $iss
    if ($LASTEXITCODE -ne 0) { throw "ISCC failed for $arch (exit $LASTEXITCODE)" }
    $setup = Join-Path $Dist "$name-setup.exe"
    if (-not (Test-Path $setup)) { throw "ISCC produced no $setup" }
    $hash = (Get-FileHash $setup -Algorithm SHA256).Hash.ToLower()
    [IO.File]::WriteAllText("$setup.sha256", "$hash  $name-setup.exe`n", (New-Object Text.UTF8Encoding $false))
    Write-Host "Built $setup ($([math]::Round((Get-Item $setup).Length / 1MB, 1)) MB)"
  } finally {
    if (-not $WorkDir) { Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue }
  }
}
