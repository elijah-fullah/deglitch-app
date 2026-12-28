[CmdletBinding()]
param(
    [string]$ProjectPath = "D:\Studio Projects\de_glitch"
)

$ErrorActionPreference = 'Stop'
$BundleRoot = Split-Path -Parent $PSScriptRoot
$LibSource = Join-Path $BundleRoot 'lib'
$PluginLibSource = Join-Path $BundleRoot 'plugin\lib'
$ProjectLib = Join-Path $ProjectPath 'lib'
$PluginLib = Join-Path $ProjectPath 'packages\deglitch_flutter_wireguard\lib'
$OverrideFile = Join-Path $ProjectPath 'pubspec_overrides.yaml'

if (!(Test-Path (Join-Path $ProjectPath 'pubspec.yaml'))) {
    throw "Flutter project not found: $ProjectPath"
}
if (!(Test-Path $LibSource)) { throw 'Patch lib folder is missing.' }
if (!(Test-Path $PluginLib)) {
    throw "Local patched plugin was not found at $PluginLib. Install the complete v0.5 bundle first."
}

if (!(Test-Path $OverrideFile)) {
    @'
dependency_overrides:
  flutter_wireguard:
    path: packages/deglitch_flutter_wireguard
'@ | Set-Content -LiteralPath $OverrideFile -Encoding UTF8
} else {
    $overrideText = Get-Content -LiteralPath $OverrideFile -Raw
    if ($overrideText -notmatch '(?s)dependency_overrides\s*:.*?flutter_wireguard\s*:.*?path\s*:\s*packages/deglitch_flutter_wireguard') {
        throw "Existing pubspec_overrides.yaml does not point flutter_wireguard to packages/deglitch_flutter_wireguard. Merge the required override into the existing file, preserving other entries, then rerun this script."
    }
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $ProjectPath "_backups\deglitch-v05-compile-fix-$timestamp"
New-Item -ItemType Directory -Force -Path $backup | Out-Null

# Back up only files this patch will replace.
Get-ChildItem -LiteralPath $LibSource -Recurse -File | ForEach-Object {
    $relative = $_.FullName.Substring($LibSource.Length).TrimStart('\')
    $target = Join-Path $ProjectLib $relative
    if (Test-Path $target) {
        $backupTarget = Join-Path (Join-Path $backup 'lib') $relative
        New-Item -ItemType Directory -Force -Path (Split-Path $backupTarget -Parent) | Out-Null
        Copy-Item -LiteralPath $target -Destination $backupTarget -Force
    }
}

$pluginFiles = @(
    'flutter_wireguard.dart',
    'src\autoconnect_native.dart'
)
foreach ($relative in $pluginFiles) {
    $target = Join-Path $PluginLib $relative
    if (Test-Path $target) {
        $backupTarget = Join-Path (Join-Path $backup 'plugin-lib') $relative
        New-Item -ItemType Directory -Force -Path (Split-Path $backupTarget -Parent) | Out-Null
        Copy-Item -LiteralPath $target -Destination $backupTarget -Force
    }
}

# Copy the matching lib files, preserving project-relative paths.
Get-ChildItem -LiteralPath $LibSource -Recurse -File | ForEach-Object {
    $relative = $_.FullName.Substring($LibSource.Length).TrimStart('\')
    $target = Join-Path $ProjectLib $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath $_.FullName -Destination $target -Force
}

foreach ($relative in $pluginFiles) {
    $source = Join-Path $PluginLibSource $relative
    $target = Join-Path $PluginLib $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath $source -Destination $target -Force
}

Write-Host "Compile fix applied. Backup: $backup" -ForegroundColor Green
Write-Host "Next run from the project directory:"
Write-Host '  flutter clean'
Write-Host '  if (Test-Path .dart_tool) { Remove-Item .dart_tool -Recurse -Force }'
Write-Host '  flutter pub get'
Write-Host '  Select-String -Path .dart_tool/package_config.json -Pattern "deglitch_flutter_wireguard"'
Write-Host '  flutter analyze'
