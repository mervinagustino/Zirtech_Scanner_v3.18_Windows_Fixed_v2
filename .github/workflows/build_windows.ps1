$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Resolve all paths relative to this script, never the caller's working directory.
$ProjectRoot = $PSScriptRoot
$AppDir = Join-Path $ProjectRoot 'flutter_app'
$DistDir = Join-Path $ProjectRoot 'dist'
$PackageDir = Join-Path $DistDir 'Zirtech_Scanner_Windows_v3.18'
$ZipPath = Join-Path $DistDir 'Zirtech_Scanner_Windows_v3.18.zip'

function Invoke-ExternalCommand {
  param(
    [Parameter(Mandatory = $true)][string]$File,
    [Parameter(Mandatory = $true)][string[]]$Arguments,
    [Parameter(Mandatory = $true)][string]$FailureMessage
  )
  & $File @Arguments
  $code = $LASTEXITCODE
  if ($null -eq $code -or $code -ne 0) {
    throw "$FailureMessage (exit code: $code)"
  }
}

Write-Host "Project root: $ProjectRoot"
Write-Host "Flutter app:  $AppDir"

if (-not (Test-Path -LiteralPath (Join-Path $AppDir 'pubspec.yaml'))) {
  throw "Flutter project not found: $AppDir. Ensure build_windows.ps1 is in the project root beside flutter_app."
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter is not on PATH. Install Flutter for Windows and run flutter doctor -v.'
}
if (-not (Test-Path -LiteralPath (Join-Path $AppDir 'windows\CMakeLists.txt'))) {
  throw "Windows runner source is missing at $AppDir\windows. Generate it with: flutter create --platforms=windows ."
}

Push-Location $AppDir
try {
  # Diagnostic only: missing optional Android tooling must not block a Windows build.
  & flutter doctor -v
  Invoke-ExternalCommand -File 'flutter' -Arguments @('pub', 'get') -FailureMessage 'flutter pub get failed.'
  Invoke-ExternalCommand -File 'flutter' -Arguments @('build', 'windows', '--release') -FailureMessage 'flutter build windows --release failed.'
}
finally {
  Pop-Location
}

$ReleaseDirCandidates = @(
  (Join-Path $AppDir 'build\windows\x64\runner\Release'),
  (Join-Path $AppDir 'build\windows\runner\Release')
)
$ReleaseDir = $null
foreach ($candidate in $ReleaseDirCandidates) {
  if (Test-Path -LiteralPath (Join-Path $candidate 'zirtech_scanner.exe')) {
    $ReleaseDir = $candidate
    break
  }
}
if (-not $ReleaseDir) {
  throw "Build finished but zirtech_scanner.exe was not found. Checked: $($ReleaseDirCandidates -join '; ')"
}

New-Item -ItemType Directory -Force -Path $DistDir | Out-Null

# Remove stale package contents so an old DLL cannot leak into the new ZIP.
if (Test-Path -LiteralPath $PackageDir) {
  Remove-Item -LiteralPath $PackageDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $PackageDir | Out-Null

$ReleaseItems = Get-ChildItem -LiteralPath $ReleaseDir -Force
if (-not $ReleaseItems) {
  throw "Release directory is empty: $ReleaseDir"
}
Copy-Item -Path (Join-Path $ReleaseDir '*') -Destination $PackageDir -Recurse -Force

if (-not (Test-Path -LiteralPath (Join-Path $PackageDir 'zirtech_scanner.exe'))) {
  throw 'Packaging verification failed: zirtech_scanner.exe is missing from the package.'
}
if (Test-Path -LiteralPath $ZipPath) {
  Remove-Item -LiteralPath $ZipPath -Force
}
Compress-Archive -Path (Join-Path $PackageDir '*') -DestinationPath $ZipPath -Force

if (-not (Test-Path -LiteralPath $ZipPath)) {
  throw "ZIP packaging failed: $ZipPath was not created."
}

Write-Host ''
Write-Host 'SUCCESS: Windows release build and packaging completed.'
Write-Host "Executable: $(Join-Path $PackageDir 'zirtech_scanner.exe')"
Write-Host "ZIP:        $ZipPath"
