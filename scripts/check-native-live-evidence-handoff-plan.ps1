param(
  [Parameter(Mandatory = $true)]
  [string]$HandoffPlanPath,

  [string]$RootDir = '',
  [switch]$AllowFailed,
  [switch]$RequireReady,
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

# D77 thinned: keeps only external actions (read handoff JSON, resolve paths,
# compute SHA256). Schema/status/policy validation delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# native-handoff`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-HandoffEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-HandoffEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-HandoffEvidencePath $Path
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

if (-not (Test-Path -LiteralPath $HandoffPlanPath)) {
  throw "Handoff plan not found: $HandoffPlanPath"
}

$handoff = Get-Content -LiteralPath $HandoffPlanPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-handoff',
  '--json-file', $HandoffPlanPath)
if ($RequireReady) { $oracleArgs += '--require-ready' }
if ($RequirePcapArtifactChecks) { $oracleArgs += '--require-pcap-artifact-checks' }
if ($RequirePcapTSharkChecks) { $oracleArgs += '--require-pcap-tshark-checks' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

$commands = @($handoff.commands)
$adapter = if ($handoff.adapter) { $handoff.adapter } else { '' }
Write-Output "handoff_status=$($handoff.status)"
Write-Output "handoff_adapter=$adapter"
Write-Output "handoff_executes_live_io=$($handoff.executes_live_io)"
Write-Output "planned_command_count=$($commands.Count)"
Write-Output "source_session_status=$($handoff.source_session.status)"
Write-Output "bundle_status=$($handoff.bundle.status)"

if ($oracleExitCode -ne 0) {
  Write-Output 'handoff_check=FAIL'
  exit 1
}
Write-Output 'handoff_check=PASS'
