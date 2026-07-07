param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [ValidateSet('', 'windows-npcap', 'linux-raw', 'stm32-threadx')]
  [string]$Target = '',
  [string]$WorkspaceRoot = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireHostCommands,
  [switch]$RequireBlockedEmbedded
)

# D77b thinned: keeps only external actions (read plan JSON, read commands-text
# file, compute SHA256). Schema/status/policy validation delegated to the
# MoonBit oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# target-handoff`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-TargetPlanPath([string]$Path, [string]$BaseDir) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-TargetPlanFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) { return '' }
  $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead($resolved)
  try {
    $digest = $sha.ComputeHash($stream)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "Link readiness handoff target plan not found: $PlanPath"
}

$plan = Get-Content -LiteralPath $PlanPath -Raw | ConvertFrom-Json
$baseDir = if ($WorkspaceRoot -ne '') {
  $WorkspaceRoot
} elseif ($plan.workspace_root -and "$($plan.workspace_root)" -ne '') {
  "$($plan.workspace_root)"
} else {
  (Get-Location).ProviderPath
}
$commandsTextPath = Resolve-TargetPlanPath "$($plan.commands_text_path)" $baseDir
$commandsSha = Get-TargetPlanFileHash $commandsTextPath

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'target-handoff',
  '--json-file', $PlanPath,
  '--commands-text-sha256', $commandsSha)
if ($Target -ne '') { $oracleArgs += @('--target', $Target) }
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireHostCommands) { $oracleArgs += '--require-host-commands' }
if ($RequireBlockedEmbedded) { $oracleArgs += '--require-blocked-embedded' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "target=$($plan.target)"
Write-Output "status=$($plan.status)"
Write-Output "digest=$($plan.plan_digest)"
Write-Output "commands_text_path=$commandsTextPath"
Write-Output "commands_sha256=$commandsSha"

if ($oracleExitCode -ne 0) {
  Write-Output 'link_readiness_handoff_target_check=FAIL'
  exit 1
}
Write-Output 'link_readiness_handoff_target_check=PASS'
