param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireBlockedPlan,
  [switch]$RequireCompleteEvidence,
  [switch]$RequireNoLiveEvidence
)

# D77 thinned: keeps only external actions (read summary JSON, resolve paths,
# compute SHA256). Schema/status/policy validation delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# threadx-board-evidence`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-ThreadxBoardEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-ThreadxBoardEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-ThreadxBoardEvidencePath $Path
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

if (-not (Test-Path -LiteralPath $SummaryPath)) {
  throw "ThreadX board evidence summary not found: $SummaryPath"
}

$summary = Get-Content -LiteralPath $SummaryPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'threadx-board-evidence',
  '--json-file', $SummaryPath)
if ($RequireBlockedPlan) { $oracleArgs += '--require-blocked-plan' }
if ($RequireCompleteEvidence) { $oracleArgs += '--require-complete-evidence' }
if ($RequireNoLiveEvidence) { $oracleArgs += '--require-no-live-evidence' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "threadx_board_status=$($summary.status)"
Write-Output "threadx_board_profile=$($summary.profile)"

if ($oracleExitCode -ne 0) {
  Write-Output 'threadx_board_check=FAIL'
  exit 1
}
Write-Output 'threadx_board_check=PASS'
