param(
  [Parameter(Mandatory = $true)]
  [string]$SessionSummaryPath,

  [string]$RootDir = '',
  [switch]$AllowFailedPipeline,
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

# D77 thinned: keeps only external actions (read session JSON, resolve paths,
# compute SHA256). Schema/status/policy validation delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# native-session`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-SessionEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-SessionEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-SessionEvidencePath $Path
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

if (-not (Test-Path -LiteralPath $SessionSummaryPath)) {
  throw "Session summary not found: $SessionSummaryPath"
}

$session = Get-Content -LiteralPath $SessionSummaryPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-session',
  '--json-file', $SessionSummaryPath)
if ($RequireReady) { $oracleArgs += '--require-ready' }
if ($AllowUnlistedInterface) { $oracleArgs += '--allow-unlisted-interface' }
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequirePcapArtifactChecks) { $oracleArgs += '--require-pcap-artifact-checks' }
if ($RequirePcapTSharkChecks) { $oracleArgs += '--require-pcap-tshark-checks' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "session_status=$($session.status)"
Write-Output "session_pipeline_status=$($session.pipeline_status)"
Write-Output "session_executes_live_io=$($session.executes_live_io)"
Write-Output "bundle_status=$($session.bundle.status)"
Write-Output "guarded_run_status=$($session.guarded_run.status)"
Write-Output "guarded_run_mode=$($session.guarded_run.mode)"
Write-Output "candidate_interface_count=$($session.candidate_interface_count)"
Write-Output "ready_to_execute_live_plan=$($session.ready_to_execute_live_plan)"

if ($oracleExitCode -ne 0) {
  Write-Output 'session_check=FAIL'
  exit 1
}
Write-Output 'session_check=PASS'
