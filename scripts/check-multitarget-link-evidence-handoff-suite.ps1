param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireHostTargets,
  [switch]$RequireEmbeddedBlocked
)

# D77b thinned: this wrapper reads multitarget digest facts and delegates
# target/threadx/no-live policy to lockwire/test/multitarget_suite.

$ErrorActionPreference = 'Stop'

function Resolve-MultitargetSuiteCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-MultitargetSuiteCheckFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead((Resolve-Path -LiteralPath $Path).ProviderPath)
  try {
    $digest = $sha.ComputeHash($stream)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

function Read-MultitargetSuiteDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
}

function Get-MultitargetSuiteTargetFacts([object[]]$Targets, [string]$TargetName, [string]$BaseDir) {
  $matches = @($Targets | Where-Object { "$($_.target)" -eq $TargetName })
  if ($matches.Count -eq 0) {
    return @{ sha256 = ''; digest = '' }
  }
  $path = Resolve-MultitargetSuiteCheckPath "$($matches[0].plan_path)" $BaseDir
  return @{
    sha256 = Get-MultitargetSuiteCheckFileHash $path
    digest = Read-MultitargetSuiteDigestField $path 'plan_digest'
  }
}

if (-not (Test-Path -LiteralPath $SummaryPath)) {
  throw "multitarget handoff suite summary not found: $SummaryPath"
}

$resolvedSummaryPath = (Resolve-Path -LiteralPath $SummaryPath).ProviderPath
$suite = Get-Content -Raw -LiteralPath $resolvedSummaryPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($suite.workspace_root -and "$($suite.workspace_root)" -ne '') {
    $RootDir = "$($suite.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$commandsTextPath = Resolve-MultitargetSuiteCheckPath "$($suite.commands_text_path)" $RootDir
$commandsTextSha256 = Get-MultitargetSuiteCheckFileHash $commandsTextPath
$targets = @($suite.targets)
$windows = Get-MultitargetSuiteTargetFacts $targets 'windows-npcap' $RootDir
$linux = Get-MultitargetSuiteTargetFacts $targets 'linux-raw' $RootDir
$stm32 = Get-MultitargetSuiteTargetFacts $targets 'stm32-threadx' $RootDir
$threadxPath = Resolve-MultitargetSuiteCheckPath "$($suite.threadx_board_evidence_handoff.plan_path)" $RootDir
$threadxSha256 = Get-MultitargetSuiteCheckFileHash $threadxPath
$threadxDigest = Read-MultitargetSuiteDigestField $threadxPath 'plan_digest'

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'multitarget-suite',
  '--json-file', $resolvedSummaryPath,
  '--windows-npcap-plan-sha256', "$($windows.sha256)",
  '--windows-npcap-plan-digest', "$($windows.digest)",
  '--linux-raw-plan-sha256', "$($linux.sha256)",
  '--linux-raw-plan-digest', "$($linux.digest)",
  '--stm32-threadx-plan-sha256', "$($stm32.sha256)",
  '--stm32-threadx-plan-digest', "$($stm32.digest)",
  '--threadx-handoff-plan-sha256', $threadxSha256,
  '--threadx-handoff-plan-digest', $threadxDigest,
  '--commands-text-sha256', $commandsTextSha256
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireHostTargets) { $oracleArgs += '--require-host-targets' }
if ($RequireEmbeddedBlocked) { $oracleArgs += '--require-embedded-blocked' }
$oracleArgs += '--require-ready'
$oracleArgs += '--require-threadx-handoff'

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "status=$($suite.status)"
Write-Output "target_count=$($suite.target_count)"
Write-Output "windows_npcap_plan_sha256=$($windows.sha256)"
Write-Output "windows_npcap_plan_digest=$($windows.digest)"
Write-Output "linux_raw_plan_sha256=$($linux.sha256)"
Write-Output "linux_raw_plan_digest=$($linux.digest)"
Write-Output "stm32_threadx_plan_sha256=$($stm32.sha256)"
Write-Output "stm32_threadx_plan_digest=$($stm32.digest)"
Write-Output "threadx_handoff_plan_sha256=$threadxSha256"
Write-Output "threadx_handoff_plan_digest=$threadxDigest"
Write-Output "commands_text_sha256=$commandsTextSha256"
Write-Output "digest=$($suite.plan_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'multitarget_link_evidence_handoff_suite_check=FAIL'
  exit 1
}

Write-Output 'multitarget_link_evidence_handoff_suite_check=PASS'
