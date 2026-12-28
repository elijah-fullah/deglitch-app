param(
  [string]$ProjectRoot = (Get-Location).Path
)

$ErrorActionPreference = "Stop"
$FunctionsDir = Join-Path $ProjectRoot "functions"
$BundleFunctions = Join-Path $PSScriptRoot "functions"

if (!(Test-Path $FunctionsDir -PathType Container)) {
  throw "Could not find '$FunctionsDir'. Run this script from the existing DēGlitch Firebase project root."
}
$IndexPath = Join-Path $FunctionsDir "index.js"
$PackagePath = Join-Path $FunctionsDir "package.json"

if (!(Test-Path $IndexPath -PathType Leaf)) {
  throw "Expected an existing CommonJS functions/index.js. This script will not create or replace your Functions entry point. Merge the export snippet manually if your project uses TypeScript or another entry file."
}
if (!(Test-Path $PackagePath -PathType Leaf)) {
  throw "Could not find functions/package.json."
}

New-Item -ItemType Directory -Force -Path (Join-Path $FunctionsDir "assets") | Out-Null

$Files = @(
  "check_signup_email.js",
  "request_password_reset.js",
  "dg_email_sender.js",
  "dg_email_templates.js"
)
foreach ($File in $Files) {
  Copy-Item -LiteralPath (Join-Path $BundleFunctions $File) `
    -Destination (Join-Path $FunctionsDir $File) -Force
}
Copy-Item -LiteralPath (Join-Path $BundleFunctions "assets/deglitch-email-logo.png") `
  -Destination (Join-Path $FunctionsDir "assets/deglitch-email-logo.png") -Force

$Index = Get-Content -LiteralPath $IndexPath -Raw
$Additions = [System.Collections.Generic.List[string]]::new()

if ($Index -notmatch "exports\.checkSignupEmail\s*=") {
  $Additions.Add("const { checkSignupEmail } = require('./check_signup_email');")
  $Additions.Add("exports.checkSignupEmail = checkSignupEmail;")
}
if ($Index -notmatch "exports\.requestPasswordReset\s*=") {
  $Additions.Add("const { requestPasswordReset } = require('./request_password_reset');")
  $Additions.Add("exports.requestPasswordReset = requestPasswordReset;")
}
if ($Additions.Count -gt 0) {
  Add-Content -LiteralPath $IndexPath -Value ("`r`n// DēGlitch authentication endpoints`r`n" + ($Additions -join "`r`n") + "`r`n")
}

# Preserve all existing package settings/dependencies while adding the required
# Node runtime and Nodemailer dependency. Existing Firebase packages are kept.
$Package = Get-Content -LiteralPath $PackagePath -Raw | ConvertFrom-Json
if ($null -eq $Package.engines) {
  $Package | Add-Member -NotePropertyName engines -NotePropertyValue ([pscustomobject]@{})
}
if ($Package.engines.PSObject.Properties.Name -contains "node") {
  $Package.engines.node = "22"
} else {
  $Package.engines | Add-Member -NotePropertyName node -NotePropertyValue "22"
}
if ($null -eq $Package.dependencies) {
  $Package | Add-Member -NotePropertyName dependencies -NotePropertyValue ([pscustomobject]@{})
}
if (-not $Package.dependencies.nodemailer) {
  $Package.dependencies | Add-Member -NotePropertyName nodemailer -NotePropertyValue "^7.0.9"
}
$PackageJson = $Package | ConvertTo-Json -Depth 50
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($PackagePath, $PackageJson + [Environment]::NewLine, $Utf8NoBom)

Write-Host "DēGlitch functions merged without replacing your existing index.js." -ForegroundColor Green
Write-Host "Next: run npm install inside functions, set the five SMTP secrets, then deploy the two functions."
