param(
  [Parameter(Mandatory = $true)]
  [string]$BundleSummaryPath,

  [string]$RootDir = '',
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$AllowFailedPipeline,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

# D77 thinned: this script keeps only external actions (resolve artifact paths,
# compute SHA256, read bundle JSON). Schema/status/policy/artifact-shape
# validation is delegated to the MoonBit oracle at lockwire/test/cmd/main via
# `moon run oracle-check --oracle native-bundle`. Oracle correctness is covered
# by `moon test` fixtures in lockwire/test/bundle.

$ErrorActionPreference = 'Stop'

function Resolve-BundleEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-BundleEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-BundleEvidencePath $Path
  if (-not (Test-Path -LiteralPath $resolved)) { return $null }
  $resolved = (Resolve-Path -LiteralPath $resolved).ProviderPath
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead($resolved)
  try {
    $bytes = $sha.ComputeHash($stream)
    return (($bytes | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

if (-not (Test-Path -LiteralPath $BundleSummaryPath)) {
  throw "Bundle summary not found: $BundleSummaryPath"
}

$bundle = Get-Content -LiteralPath $BundleSummaryPath -Raw | ConvertFrom-Json

# Delegate all schema/status/policy validation to the MoonBit oracle.
$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-bundle',
  '--json-file', $BundleSummaryPath)
if ($RequireReady) { $oracleArgs += '--require-ready' }
if ($AllowUnlistedInterface) { $oracleArgs += '--allow-unlisted-interface' }
if ($RequirePcapArtifactChecks) { $oracleArgs += '--require-pcap-artifact-checks' }
if ($RequirePcapTSharkChecks) { $oracleArgs += '--require-pcap-tshark-checks' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

# Emit the bundle summary facts (external collection) so downstream consumers
# still see the key fields. The PASS/FAIL decision is owned by the oracle.
Write-Output "bundle_status=$($bundle.status)"
Write-Output "bundle_pipeline_status=$($bundle.pipeline_status)"
Write-Output "bundle_adapter=$($bundle.adapter)"
Write-Output "bundle_executes_live_io=$($bundle.executes_live_io)"
Write-Output "candidate_interface_count=$($bundle.candidate_interface_count)"
Write-Output "selected_interface_known=$($bundle.selected_interface_known)"
Write-Output "ready_to_execute_live_plan=$($bundle.ready_to_execute_live_plan)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bundle_check=FAIL'
  exit 1
}
Write-Output 'bundle_check=PASS'
