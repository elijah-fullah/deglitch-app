param(
    [string]$ProjectRoot = "D:\Studio Projects\de_glitch"
)

$ErrorActionPreference = 'Stop'
$PatchRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$SourceLib = Join-Path $PatchRoot 'lib'

if (!(Test-Path $ProjectRoot -PathType Container)) {
    throw "Flutter project folder not found: $ProjectRoot"
}
if (!(Test-Path (Join-Path $ProjectRoot 'lib') -PathType Container)) {
    throw "The selected folder does not contain a lib directory: $ProjectRoot"
}
if (!(Test-Path $SourceLib -PathType Container)) {
    throw "Patch lib directory is missing: $SourceLib"
}

$ProjectRoot = (Resolve-Path $ProjectRoot).Path
$Stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss')
$BackupRoot = Join-Path $ProjectRoot "backups\profile-support-shimmer-$Stamp"
New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null

Write-Host "Project: $ProjectRoot" -ForegroundColor Cyan
Write-Host "Backup:  $BackupRoot" -ForegroundColor Cyan

# Copy only files included in this patch. Preserve a copy of every file that
# already exists in the user's project before replacing it.
$SourceFiles = Get-ChildItem -Path $SourceLib -Recurse -File
foreach ($SourceFile in $SourceFiles) {
    $RelativePath = $SourceFile.FullName.Substring($SourceLib.Length).TrimStart([char[]]@('\', '/'))
    $Destination = Join-Path $ProjectRoot (Join-Path 'lib' $RelativePath)
    $BackupFile = Join-Path $BackupRoot (Join-Path 'lib' $RelativePath)

    $DestinationDirectory = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null

    if (Test-Path $Destination -PathType Leaf) {
        $BackupDirectory = Split-Path -Parent $BackupFile
        New-Item -ItemType Directory -Path $BackupDirectory -Force | Out-Null
        Copy-Item -LiteralPath $Destination -Destination $BackupFile -Force
    }

    Copy-Item -LiteralPath $SourceFile.FullName -Destination $Destination -Force
    Write-Host "Updated: lib\$RelativePath" -ForegroundColor Green
}

# The user supplied a newer AuthApp.dart-style entry file in the conversation.
# Modify only its initialization widget, preserving the existing locale scope,
# Firebase setup, router construction and any other current project changes.
$AuthCheckerPath = Join-Path $ProjectRoot 'lib\auth\auth_checker.dart'
if (!(Test-Path $AuthCheckerPath -PathType Leaf)) {
    throw "Could not find lib\auth\auth_checker.dart in $ProjectRoot"
}

$AuthBackup = Join-Path $BackupRoot 'lib\auth\auth_checker.dart'
New-Item -ItemType Directory -Path (Split-Path -Parent $AuthBackup) -Force | Out-Null
Copy-Item -LiteralPath $AuthCheckerPath -Destination $AuthBackup -Force
$AuthText = Get-Content -LiteralPath $AuthCheckerPath -Raw
$ShimmerImport = "import '../widgets/dg_startup_shimmer.dart';"
if (!$AuthText.Contains($ShimmerImport)) {
    $ImportAnchor = "import '../services/push_notification_service.dart';"
    if (!$AuthText.Contains($ImportAnchor)) {
        throw 'Could not locate the PushNotificationService import in auth_checker.dart; no startup-screen change was applied.'
    }
    $AuthText = $AuthText.Replace($ImportAnchor, $ImportAnchor + "`r`n" + $ShimmerImport)
}

$StartupPattern = '(?s)class _AppInitializationScreen extends StatelessWidget\s*\{.*?\r?\n\}\r?\n(?=\s*class _AppInitializationError extends StatelessWidget)'
$StartupRegex = [regex]::new($StartupPattern)
if ($StartupRegex.Matches($AuthText).Count -ne 1) {
    throw 'Could not safely identify exactly one _AppInitializationScreen block. The source was backed up but left unchanged.'
}
$StartupReplacement = @"
class _AppInitializationScreen extends StatelessWidget {
  const _AppInitializationScreen();

  @override
  Widget build(BuildContext context) => const DgStartupShimmer();
}

"@
$AuthText = $StartupRegex.Replace($AuthText, $StartupReplacement, 1)
Set-Content -LiteralPath $AuthCheckerPath -Value $AuthText -Encoding UTF8 -NoNewline
Write-Host 'Updated: lib\auth\auth_checker.dart (startup shimmer only; existing localization scope preserved)' -ForegroundColor Green

Write-Host ''
Write-Host 'Flutter source patch applied. No Firebase rules or server files were deployed by this script.' -ForegroundColor Green
Write-Host "Backup location: $BackupRoot" -ForegroundColor Cyan
