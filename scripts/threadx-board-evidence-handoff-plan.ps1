param(
  [string]$OutDir = '_build\lockwire-threadx-board-evidence-handoff',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>',
  [string]$SummaryOutDir = '',
  [string]$PlanPath = ''
)

$ErrorActionPreference = 'Stop'

function Resolve-ThreadxHandoffPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-ThreadxHandoffSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-ThreadxHandoffStringHash([string]$Text) {
  return Get-ThreadxHandoffSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-ThreadxHandoffFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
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

function Get-ThreadxHandoffFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-ThreadxHandoffArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-ThreadxHandoffCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-ThreadxHandoffArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-ThreadxHandoffArg $_ })
  return $parts -join ' '
}

function New-ThreadxHandoffCommand(
  [string]$Name,
  [string]$Purpose,
  [string[]]$CommandArgs,
  [bool]$RequiresCompleteEvidencePackage
) {
  return [ordered]@{
    name = $Name
    purpose = $Purpose
    may_open_device_when_run = $false
    executes_now = $false
    requires_complete_evidence_package = $RequiresCompleteEvidencePackage
    args = @($CommandArgs)
    command_line = Format-ThreadxHandoffCommand 'powershell' $CommandArgs
  }
}

function New-ThreadxHandoffArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-ThreadxHandoffFileBytes $Path
    sha256 = Get-ThreadxHandoffFileHash $Path
  }
}

function Invoke-ThreadxHandoffPowerShell(
  [string]$Name,
  [string[]]$ProcessArgs,
  [string]$StdoutPath,
  [string]$StderrPath
) {
  Write-Host "## $Name"
  Write-Host ("powershell " + ($ProcessArgs -join ' '))
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  $exitCode = $LASTEXITCODE
  return [ordered]@{
    name = $Name
    exit_code = $exitCode
    stdout_path = $StdoutPath
    stdout_bytes = Get-ThreadxHandoffFileBytes $StdoutPath
    stdout_sha256 = Get-ThreadxHandoffFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-ThreadxHandoffFileBytes $StderrPath
    stderr_sha256 = Get-ThreadxHandoffFileHash $StderrPath
  }
}

if ([string]::IsNullOrWhiteSpace($BoardId)) {
  throw '-BoardId is required'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ThreadxHandoffPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$commandsTextPath = Join-Path $resolvedOutDir 'threadx-board-evidence-handoff.commands.txt'
if ($SummaryOutDir -eq '') {
  $SummaryOutDir = Join-Path $resolvedOutDir 'evidence'
} else {
  $SummaryOutDir = Resolve-ThreadxHandoffPath $SummaryOutDir $repoRoot
}
$summaryPath = Join-Path $SummaryOutDir 'board.evidence-summary.json'
if ($PlanPath -eq '') {
  $PlanPath = Join-Path $resolvedOutDir 'threadx-board-evidence-handoff-plan.json'
} else {
  $PlanPath = Resolve-ThreadxHandoffPath $PlanPath $repoRoot
}

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
New-Item -ItemType Directory -Path $SummaryOutDir -Force | Out-Null
$planDir = Split-Path -Parent $PlanPath
if (-not [string]::IsNullOrWhiteSpace($planDir)) {
  New-Item -ItemType Directory -Path $planDir -Force | Out-Null
}

$templateArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\threadx-board-evidence-summary-template.ps1',
  '-OutDir',
  $SummaryOutDir,
  '-BoardId',
  $BoardId,
  '-Check'
)
$blockedCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-threadx-board-evidence-summary.ps1',
  '-SummaryPath',
  $summaryPath,
  '-RequireBlockedPlan',
  '-RequireNoLiveEvidence'
)
$completeCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-threadx-board-evidence-summary.ps1',
  '-SummaryPath',
  $summaryPath,
  '-RequireCompleteEvidence'
)

$templateStdout = Join-Path $logsDir 'threadx-board-evidence-summary-template.stdout.txt'
$templateStderr = Join-Path $logsDir 'threadx-board-evidence-summary-template.stderr.txt'
$blockedCheckStdout = Join-Path $logsDir 'threadx-board-evidence-summary-check.stdout.txt'
$blockedCheckStderr = Join-Path $logsDir 'threadx-board-evidence-summary-check.stderr.txt'

Push-Location $repoRoot
try {
  $templateCheck = Invoke-ThreadxHandoffPowerShell 'threadx board evidence summary template' $templateArgs $templateStdout $templateStderr
  $blockedCheck = Invoke-ThreadxHandoffPowerShell 'threadx blocked board evidence summary checker' $blockedCheckArgs $blockedCheckStdout $blockedCheckStderr
} finally {
  Pop-Location
}

$commands = @(
  (New-ThreadxHandoffCommand 'threadx board evidence summary template' 'Recreate the blocked/no-live board evidence summary template before a board runner exists.' $templateArgs $false)
  (New-ThreadxHandoffCommand 'threadx blocked board evidence summary checker' 'Verify the handoff summary remains blocked and contains no live board evidence.' $blockedCheckArgs $false)
  (New-ThreadxHandoffCommand 'threadx complete board evidence summary checker' 'Verify a future board-run package after all artifacts are present.' $completeCheckArgs $true)
)

$commandText = @(
  '# Generated by scripts/threadx-board-evidence-handoff-plan.ps1',
  '# The generator only runs no-live template/check commands and writes this handoff.',
  '# The complete-evidence checker command is for a future board-run package.'
)
foreach ($command in $commands) {
  $commandText += $command.command_line
}
$commandText | Set-Content -LiteralPath $commandsTextPath -Encoding UTF8

$summary = $null
if (Test-Path -LiteralPath $summaryPath) {
  $summary = Get-Content -Raw -LiteralPath $summaryPath | ConvertFrom-Json
}
$status = if ($templateCheck.exit_code -eq 0 -and $blockedCheck.exit_code -eq 0 -and $null -ne $summary) {
  'blocked-template-ready'
} else {
  'failed'
}
$commandsTextSha = Get-ThreadxHandoffFileHash $commandsTextPath
$summarySha = Get-ThreadxHandoffFileHash $summaryPath
$summaryDigest = if ($null -ne $summary) { "$($summary.summary_digest)" } else { '' }
$requirementCount = if ($null -ne $summary) { [int]$summary.requirement_count } else { 0 }
$blockedCount = if ($null -ne $summary) { [int]$summary.blocked_count } else { 0 }

$digestText = @(
  'schema=lockwire.threadx-board-evidence-handoff.v1',
  'target=stm32-threadx',
  "status=$status",
  "board_id=$BoardId",
  "summary_sha256=$summarySha",
  "summary_digest=$summaryDigest",
  "commands_sha256=$commandsTextSha",
  "template_stdout_sha256=$($templateCheck.stdout_sha256)",
  "blocked_check_stdout_sha256=$($blockedCheck.stdout_sha256)"
) -join "`n"

$handoff = [ordered]@{
  schema = 'lockwire.threadx-board-evidence-handoff.v1'
  target = 'stm32-threadx'
  status = $status
  board_id = $BoardId
  executes_live_io = $false
  may_open_device_now = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  plan_path = $PlanPath
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  source_summary_path = $summaryPath
  source_summary_sha256 = $summarySha
  source_summary_digest = $summaryDigest
  requirement_count = $requirementCount
  blocked_count = $blockedCount
  live_evidence_present = if ($null -ne $summary) { [bool]$summary.live_evidence_present } else { $false }
  plan_digest = Get-ThreadxHandoffStringHash $digestText
  policy = [ordered]@{
    template_script = 'scripts\threadx-board-evidence-summary-template.ps1'
    summary_checker = 'scripts\check-threadx-board-evidence-summary.ps1'
    require_blocked_plan = $true
    require_no_live_evidence = $true
    complete_evidence_checker_is_future_only = $true
  }
  commands = @($commands)
  checks = @($templateCheck, $blockedCheck)
  artifacts = @(
    (New-ThreadxHandoffArtifact 'threadx board evidence summary' $summaryPath)
    (New-ThreadxHandoffArtifact 'threadx handoff commands text' $commandsTextPath)
    (New-ThreadxHandoffArtifact 'template stdout' $templateStdout)
    (New-ThreadxHandoffArtifact 'template stderr' $templateStderr)
    (New-ThreadxHandoffArtifact 'blocked checker stdout' $blockedCheckStdout)
    (New-ThreadxHandoffArtifact 'blocked checker stderr' $blockedCheckStderr)
  )
  digest_source = $digestText
}

$handoff | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $PlanPath -Encoding UTF8

Write-Output 'threadx_board_evidence_handoff_plan=PASS'
Write-Output "status=$status"
Write-Output "plan_path=$PlanPath"
Write-Output "summary_path=$summaryPath"
Write-Output "commands_text_path=$commandsTextPath"
Write-Output 'executes_live_io=false'
Write-Output "digest=$($handoff.plan_digest)"

if ($status -ne 'blocked-template-ready') {
  exit 1
}
