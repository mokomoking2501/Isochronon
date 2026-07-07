param(
  [Parameter(Mandatory = $true)]
  [string]$KitPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireMultitargetSuite,
  [switch]$RequireProviderManifest,
  [switch]$RequireBlockedLiveEvidence
)

# D77b thinned: this wrapper only reads the kit JSON plus referenced D70/D71
# summaries and forwards digest facts to the MoonBit oracle. Schema/status,
# no-live, blocked evidence, provider migration, and digest-source correctness
# live in lockwire/test/verification_kit.

$ErrorActionPreference = 'Stop'

function Resolve-BottomLayerKitCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Read-BottomLayerKitDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) {
    return ''
  }
  return "$value"
}

if (-not (Test-Path -LiteralPath $KitPath)) {
  throw "bottom-layer live verification kit not found: $KitPath"
}

$resolvedKitPath = (Resolve-Path -LiteralPath $KitPath).ProviderPath
$kit = Get-Content -Raw -LiteralPath $resolvedKitPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($kit.workspace_root -and "$($kit.workspace_root)" -ne '') {
    $RootDir = "$($kit.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$multitargetPath = Resolve-BottomLayerKitCheckPath "$($kit.multitarget_suite.path)" $RootDir
$providerPath = Resolve-BottomLayerKitCheckPath "$($kit.provider_manifest.path)" $RootDir
$multitargetDigest = Read-BottomLayerKitDigestField $multitargetPath 'plan_digest'
$providerDigest = Read-BottomLayerKitDigestField $providerPath 'manifest_digest'

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'verification-kit',
  '--json-file', $resolvedKitPath,
  '--multitarget-digest', $multitargetDigest,
  '--provider-digest', $providerDigest,
  '--require-ready',
  '--require-provider-live-cli-migration'
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireMultitargetSuite) { $oracleArgs += '--require-multitarget-suite' }
if ($RequireProviderManifest) { $oracleArgs += '--require-provider-manifest' }
if ($RequireBlockedLiveEvidence) { $oracleArgs += '--require-blocked-live-evidence' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "multitarget_digest=$multitargetDigest"
Write-Output "provider_digest=$providerDigest"
Write-Output "digest=$($kit.kit_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bottom_layer_live_verification_kit_check=FAIL'
  exit 1
}

Write-Output 'bottom_layer_live_verification_kit_check=PASS'
