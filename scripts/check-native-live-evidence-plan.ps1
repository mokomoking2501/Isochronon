param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [string]$RootDir = '',
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

# D77 thinned: keeps only external actions (read plan JSON, resolve paths,
# compute SHA256). Schema/status/policy validation delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# native-live-plan`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-PlanEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-PlanEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-PlanEvidencePath $Path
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

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "Live evidence plan not found: $PlanPath"
}

$plan = Get-Content -LiteralPath $PlanPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-live-plan',
  '--json-file', $PlanPath)
if ($RequireReady) { $oracleArgs += '--require-ready' }
if ($AllowUnlistedInterface) { $oracleArgs += '--allow-unlisted-interface' }
if ($RequirePcapArtifactChecks) { $oracleArgs += '--require-pcap-artifact-checks' }
if ($RequirePcapTSharkChecks) { $oracleArgs += '--require-pcap-tshark-checks' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

# Emit plan summary facts (external collection); PASS/FAIL owned by oracle.
$interfaces = @($plan.candidate_interfaces)
$commands = @($plan.commands)
Write-Output "plan_status=$($plan.status)"
Write-Output "plan_executes_live_io=$($plan.executes_live_io)"
Write-Output "candidate_interface_count=$($interfaces.Count)"
Write-Output "selected_interface_known=$($plan.selected_interface_known)"
if ($commands.Count -ge 2) {
  Write-Output "runner_may_open_nic_when_run=$($commands[0].may_open_nic_when_run)"
  Write-Output "checker_may_open_nic_when_run=$($commands[1].may_open_nic_when_run)"
}

if ($oracleExitCode -ne 0) {
  Write-Output 'plan_check=FAIL'
  exit 1
}
Write-Output 'plan_check=PASS'
