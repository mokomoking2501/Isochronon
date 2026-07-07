param(
  [Parameter(Mandatory = $true)]
  [string]$GuardedRunSummaryPath,

  [string]$RootDir = '',
  [switch]$AllowRefused,
  [switch]$AllowFailed,
  [switch]$RequireNoLiveExecution,
  [switch]$RequireLiveExecution,
  [switch]$RequireReadyBundle,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks,
  [switch]$RequireExecutedLiveCommands
)

# D77 thinned: keeps only external actions (read guarded-run JSON, resolve
# paths, compute SHA256). Schema/status/policy validation delegated to the
# MoonBit oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# native-guarded-run`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-GuardedEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-GuardedEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-GuardedEvidencePath $Path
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

if (-not (Test-Path -LiteralPath $GuardedRunSummaryPath)) {
  throw "Guarded run summary not found: $GuardedRunSummaryPath"
}

$summary = Get-Content -LiteralPath $GuardedRunSummaryPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-guarded-run',
  '--json-file', $GuardedRunSummaryPath)
if ($RequireLiveExecution) { $oracleArgs += '--require-live-execution' }
if ($RequireReadyBundle) { $oracleArgs += '--require-ready-bundle' }
if ($RequireExecutedLiveCommands) { $oracleArgs += '--require-executed-live-commands' }
if ($RequirePcapArtifactChecks) { $oracleArgs += '--require-pcap-artifact-checks' }
if ($RequirePcapTSharkChecks) { $oracleArgs += '--require-pcap-tshark-checks' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "guarded_run_status=$($summary.status)"
Write-Output "guarded_run_mode=$($summary.mode)"
Write-Output "guarded_run_executes_live_io=$($summary.executes_live_io)"
Write-Output "bundle_status=$($summary.bundle_status)"
Write-Output "planned_command_count=$($summary.planned_command_count)"

if ($oracleExitCode -ne 0) {
  Write-Output 'guarded_run_check=FAIL'
  exit 1
}
Write-Output 'guarded_run_check=PASS'
