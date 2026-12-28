[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$ProjectPath = "D:\Studio Projects\de_glitch"
)

$ErrorActionPreference = 'Stop'
$BundleRoot = Split-Path -Parent $PSScriptRoot
$LibSource = Join-Path $BundleRoot 'lib'
$PluginSource = Join-Path $BundleRoot 'flutter_wireguard'
$AppleSource = Join-Path $BundleRoot 'apple'
$LinuxHelperSource = Join-Path $BundleRoot 'linux-helper'
$TestsSource = Join-Path $BundleRoot 'tests'

if (!(Test-Path (Join-Path $ProjectPath 'pubspec.yaml'))) { throw "Flutter project not found: $ProjectPath" }
if (!(Test-Path $LibSource)) { throw "Bundle lib folder is missing." }
if (!(Test-Path $PluginSource)) { throw "Bundle flutter_wireguard source is missing." }
if (Test-Path (Join-Path $ProjectPath 'pubspec_overrides.yaml')) {
    throw "pubspec_overrides.yaml already exists. Merge this override manually rather than overwriting your existing overrides. Required entry: dependency_overrides.flutter_wireguard.path = packages/deglitch_flutter_wireguard"
}

$Timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = Join-Path $ProjectPath "_backups\deglitch-autoconnect-v0.5-$Timestamp"
$PackagePath = Join-Path $ProjectPath 'packages\deglitch_flutter_wireguard'
$NativePath = Join-Path $ProjectPath 'native_autoconnect'
$TestFile = Join-Path $ProjectPath 'tests\dart\gateway_auto_connect_policy_test.dart'
$LibPath = Join-Path $ProjectPath 'lib'
$LockPath = Join-Path $ProjectPath 'pubspec.lock'

if (Test-Path $PackagePath) { throw "A local plugin folder already exists at $PackagePath. Back it up or rename it before installing." }
if (Test-Path $NativePath) { throw "A native_autoconnect folder already exists at $NativePath. Back it up or merge manually before installing." }

New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PackagePath) | Out-Null

try {
    Write-Host "Backing up current source to $BackupRoot" -ForegroundColor Cyan
    if (Test-Path $LibPath) { Move-Item -LiteralPath $LibPath -Destination (Join-Path $BackupRoot 'lib') }
    if (Test-Path $LockPath) { Copy-Item -LiteralPath $LockPath -Destination (Join-Path $BackupRoot 'pubspec.lock') }
    if (Test-Path $TestFile) {
        $testBackup = Join-Path $BackupRoot 'tests\dart\gateway_auto_connect_policy_test.dart'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $testBackup) | Out-Null
        Copy-Item -LiteralPath $TestFile -Destination $testBackup
    }

    Write-Host 'Installing integrated Flutter lib...' -ForegroundColor Cyan
    Copy-Item -LiteralPath $LibSource -Destination $LibPath -Recurse

    Write-Host 'Installing patched flutter_wireguard as a local package...' -ForegroundColor Cyan
    Copy-Item -LiteralPath $PluginSource -Destination $PackagePath -Recurse

    $override = @"
dependency_overrides:
  flutter_wireguard:
    path: packages/deglitch_flutter_wireguard
"@
    Set-Content -LiteralPath (Join-Path $ProjectPath 'pubspec_overrides.yaml') -Value $override -Encoding UTF8

    if (Test-Path $AppleSource) { Copy-Item -LiteralPath $AppleSource -Destination (Join-Path $NativePath 'apple') -Recurse -Force }
    if (Test-Path $LinuxHelperSource) { Copy-Item -LiteralPath $LinuxHelperSource -Destination (Join-Path $NativePath 'linux-helper') -Recurse -Force }
    if (Test-Path $TestsSource) { Copy-Item -LiteralPath $TestsSource -Destination (Join-Path $ProjectPath 'tests') -Recurse -Force }

    $Readme = Join-Path $BundleRoot 'README.md'
    if (Test-Path $Readme) { Copy-Item -LiteralPath $Readme -Destination (Join-Path $NativePath 'README-v0.5.md') -Force }

    Write-Host "`nSource installation completed." -ForegroundColor Green
    Write-Host "Backup: $BackupRoot"
    Write-Host "`nNext run:" -ForegroundColor Yellow
    Write-Host "  cd `"$ProjectPath`""
    Write-Host "  flutter clean"
    Write-Host "  flutter pub get"
    Write-Host "  flutter analyze"
    Write-Host "  flutter test tests/dart/gateway_auto_connect_policy_test.dart"
    Write-Host "  flutter build windows --debug"
    Write-Host "  flutter build apk --debug"
    Write-Host "`nReview pubspec.lock after 'flutter pub get'. Only flutter_wireguard's source should change to the local path; do not run flutter pub upgrade."
    Write-Host "Apple Packet Tunnel Xcode targets and Linux helper installation are separate manual steps; see README.md."
}
catch {
    Write-Warning "Installation failed: $_"
    if (Test-Path $LibPath) { Remove-Item -LiteralPath $LibPath -Recurse -Force }
    $backupLib = Join-Path $BackupRoot 'lib'
    if (Test-Path $backupLib) { Move-Item -LiteralPath $backupLib -Destination $LibPath }
    if (Test-Path $PackagePath) { Remove-Item -LiteralPath $PackagePath -Recurse -Force }
    $overridePath = Join-Path $ProjectPath 'pubspec_overrides.yaml'
    if (Test-Path $overridePath) { Remove-Item -LiteralPath $overridePath -Force }
    throw
}
