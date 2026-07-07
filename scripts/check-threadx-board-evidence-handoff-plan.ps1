param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireBlockedTemplate
)

# D77b thinned: this wrapper reads handoff digest facts and leaves policy,
# command shape, count, and no-live checks in lockwire/test/threadx_handoff.

$ErrorActionPreference = 'Stop'

function Resolve-ThreadxHandoffCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-ThreadxHandoffCheckFileHash([string]$Path) {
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

function Read-ThreadxHandoffDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
}

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "ThreadX board evidence handoff plan not found: $PlanPath"
}

$resolvedPlanPath = (Resolve-Path -LiteralPath $PlanPath).ProviderPath
$plan = Get-Content -Raw -LiteralPath $resolvedPlanPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($plan.workspace_root -and "$($plan.workspace_root)" -ne '') {
    $RootDir = "$($plan.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$commandsTextPath = Resolve-ThreadxHandoffCheckPath "$($plan.commands_text_path)" $RootDir
$summaryPath = Resolve-ThreadxHandoffCheckPath "$($plan.source_summary_path)" $RootDir
$checks = @($plan.checks)
$templateStdoutPath = if ($checks.Count -ge 1) {
  Resolve-ThreadxHandoffCheckPath "$($checks[0].stdout_path)" $RootDir
} else { '' }
$blockedCheckStdoutPath = if ($checks.Count -ge 2) {
  Resolve-ThreadxHandoffCheckPath "$($checks[1].stdout_path)" $RootDir
} else { '' }

$commandsTextSha256 = Get-ThreadxHandoffCheckFileHash $commandsTextPath
$summarySha256 = Get-ThreadxHandoffCheckFileHash $summaryPath
$summaryDigest = Read-ThreadxHandoffDigestField $summaryPath 'summary_digest'
$templateStdoutSha256 = Get-ThreadxHandoffCheckFileHash $templateStdoutPath
$blockedCheckStdoutSha256 = Get-ThreadxHandoffCheckFileHash $blockedCheckStdoutPath

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'threadx-handoff',
  '--json-file', $resolvedPlanPath,
  '--commands-text-sha256', $commandsTextSha256,
  '--source-summary-sha256', $summarySha256,
  '--source-summary-digest', $summaryDigest,
  '--template-stdout-sha256', $templateStdoutSha256,
  '--blocked-check-stdout-sha256', $blockedCheckStdoutSha256
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireBlockedTemplate) { $oracleArgs += '--require-blocked-template' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "target=$($plan.target)"
Write-Output "status=$($plan.status)"
Write-Output "board_id=$($plan.board_id)"
Write-Output "commands_text_sha256=$commandsTextSha256"
Write-Output "source_summary_sha256=$summarySha256"
Write-Output "source_summary_digest=$summaryDigest"
Write-Output "template_stdout_sha256=$templateStdoutSha256"
Write-Output "blocked_check_stdout_sha256=$blockedCheckStdoutSha256"
Write-Output "digest=$($plan.plan_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'threadx_board_evidence_handoff_check=FAIL'
  exit 1
}

Write-Output 'threadx_board_evidence_handoff_check=PASS'
