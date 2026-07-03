param(
  [string]$OutDir = '_build\lockwire-multitarget-link-evidence-handoff-suite',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>',
  [ValidateSet('send-capture', 'capture-only', 'send-only')]
  [string]$Mode = 'send-capture',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [switch]$SkipPcapArtifacts,
  [switch]$SkipTShark
)

$ErrorActionPreference = 'Stop'

function Resolve-MultitargetSuitePath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-MultitargetSuiteSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-MultitargetSuiteStringHash([string]$Text) {
  return Get-MultitargetSuiteSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-MultitargetSuiteFileHash([string]$Path) {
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

function Get-MultitargetSuiteFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-MultitargetSuiteArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-MultitargetSuiteCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-MultitargetSuiteArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-MultitargetSuiteArg $_ })
  return $parts -join ' '
}

function New-MultitargetSuiteArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-MultitargetSuiteFileBytes $Path
    sha256 = Get-MultitargetSuiteFileHash $Path
  }
}

function Invoke-MultitargetSuitePowerShell(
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
    stdout_bytes = Get-MultitargetSuiteFileBytes $StdoutPath
    stdout_sha256 = Get-MultitargetSuiteFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-MultitargetSuiteFileBytes $StderrPath
    stderr_sha256 = Get-MultitargetSuiteFileHash $StderrPath
  }
}

function Read-MultitargetSuiteJsonOrNull([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function New-MultitargetTargetPlanArgs([string]$Target, [string]$TargetOutDir) {
  $args = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\link-readiness-handoff-target-plan.ps1',
    '-Target',
    $Target,
    '-OutDir',
    $TargetOutDir,
    '-Mode',
    $Mode,
    '-TimeoutMs',
    "$TimeoutMs",
    '-Attempts',
    "$Attempts",
    '-Filter',
    $Filter,
    '-Ethertype',
    $Ethertype,
    '-PayloadHex',
    $PayloadHex
  )
  if ($SkipPcapArtifacts) {
    $args += '-SkipPcapArtifacts'
  }
  if ($SkipTShark) {
    $args += '-SkipTShark'
  }
  return $args
}

function New-MultitargetTargetCheckArgs([string]$Target, [string]$PlanPath) {
  $args = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-link-readiness-handoff-target-plan.ps1',
    '-PlanPath',
    $PlanPath,
    '-Target',
    $Target,
    '-RequireNoLiveExecution'
  )
  if ($Target -eq 'stm32-threadx') {
    $args += '-RequireBlockedEmbedded'
  } else {
    $args += '-RequireHostCommands'
  }
  return $args
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}
if ([string]::IsNullOrWhiteSpace($BoardId)) {
  throw '-BoardId is required'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-MultitargetSuitePath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$targetOutRoot = Join-Path $resolvedOutDir 'target-handoffs'
$threadxOutDir = Join-Path $resolvedOutDir 'threadx-board-evidence'
$summaryPath = Join-Path $resolvedOutDir 'multitarget-link-evidence-handoff-suite.json'
$commandsTextPath = Join-Path $resolvedOutDir 'multitarget-link-evidence-handoff-suite.commands.txt'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
New-Item -ItemType Directory -Path $targetOutRoot -Force | Out-Null
New-Item -ItemType Directory -Path $threadxOutDir -Force | Out-Null

$commandsText = @(
  '# Generated by scripts/multitarget-link-evidence-handoff-suite.ps1',
  '# The suite runs no-live plan/check steps only. Generated host target plans may contain guarded future live commands, but this suite does not execute them.'
)
$commands = @()
$targetEntries = @()
$targetNames = @('windows-npcap', 'linux-raw', 'stm32-threadx')

Push-Location $repoRoot
try {
  foreach ($target in $targetNames) {
    $targetPlanPath = Join-Path (Join-Path $targetOutRoot $target) 'link-readiness-handoff-target-plan.json'
    $planArgs = New-MultitargetTargetPlanArgs $target $targetOutRoot
    $checkArgs = New-MultitargetTargetCheckArgs $target $targetPlanPath

    $planLogStem = "target-$target-plan"
    $checkLogStem = "target-$target-check"
    $planCommand = Invoke-MultitargetSuitePowerShell "target $target handoff plan" $planArgs (Join-Path $logsDir "$planLogStem.stdout.txt") (Join-Path $logsDir "$planLogStem.stderr.txt")
    $checkCommand = Invoke-MultitargetSuitePowerShell "target $target handoff checker" $checkArgs (Join-Path $logsDir "$checkLogStem.stdout.txt") (Join-Path $logsDir "$checkLogStem.stderr.txt")
    $commands += @($planCommand, $checkCommand)
    $commandsText += Format-MultitargetSuiteCommand 'powershell' $planArgs
    $commandsText += Format-MultitargetSuiteCommand 'powershell' $checkArgs

    $targetPlan = Read-MultitargetSuiteJsonOrNull $targetPlanPath
    $targetEntries += [ordered]@{
      target = $target
      status = if ($null -ne $targetPlan) { "$($targetPlan.status)" } else { 'missing' }
      plan_path = $targetPlanPath
      plan_sha256 = Get-MultitargetSuiteFileHash $targetPlanPath
      plan_digest = if ($null -ne $targetPlan) { "$($targetPlan.plan_digest)" } else { '' }
      plan_command_exit_code = $planCommand.exit_code
      check_command_exit_code = $checkCommand.exit_code
      executes_live_io = if ($null -ne $targetPlan) { [bool]$targetPlan.executes_live_io } else { $false }
      may_open_device_now = if ($null -ne $targetPlan) { [bool]$targetPlan.may_open_device_now } else { $false }
    }
  }

  $threadxPlanPath = Join-Path $threadxOutDir 'threadx-board-evidence-handoff-plan.json'
  $threadxPlanArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\threadx-board-evidence-handoff-plan.ps1',
    '-OutDir',
    $threadxOutDir,
    '-BoardId',
    $BoardId
  )
  $threadxCheckArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-threadx-board-evidence-handoff-plan.ps1',
    '-PlanPath',
    $threadxPlanPath,
    '-RequireNoLiveExecution',
    '-RequireBlockedTemplate'
  )
  $threadxPlanCommand = Invoke-MultitargetSuitePowerShell 'threadx board evidence handoff plan' $threadxPlanArgs (Join-Path $logsDir 'threadx-board-evidence-handoff-plan.stdout.txt') (Join-Path $logsDir 'threadx-board-evidence-handoff-plan.stderr.txt')
  $threadxCheckCommand = Invoke-MultitargetSuitePowerShell 'threadx board evidence handoff checker' $threadxCheckArgs (Join-Path $logsDir 'threadx-board-evidence-handoff-check.stdout.txt') (Join-Path $logsDir 'threadx-board-evidence-handoff-check.stderr.txt')
  $commands += @($threadxPlanCommand, $threadxCheckCommand)
  $commandsText += Format-MultitargetSuiteCommand 'powershell' $threadxPlanArgs
  $commandsText += Format-MultitargetSuiteCommand 'powershell' $threadxCheckArgs
} finally {
  Pop-Location
}

$commandsText | Set-Content -LiteralPath $commandsTextPath -Encoding UTF8

$threadxPlan = Read-MultitargetSuiteJsonOrNull $threadxPlanPath
$allCommandPass = @($commands | Where-Object { [int]$_.exit_code -ne 0 }).Count -eq 0
$allTargetNoLive = @($targetEntries | Where-Object { [bool]$_.executes_live_io -or [bool]$_.may_open_device_now }).Count -eq 0
$status = if ($allCommandPass -and $allTargetNoLive -and $null -ne $threadxPlan -and -not [bool]$threadxPlan.executes_live_io -and -not [bool]$threadxPlan.may_open_device_now) {
  'handoff-suite-ready'
} else {
  'failed'
}

$commandsTextSha = Get-MultitargetSuiteFileHash $commandsTextPath
$threadxPlanSha = Get-MultitargetSuiteFileHash $threadxPlanPath
$targetDigestText = (@($targetEntries | ForEach-Object { "$($_.target)|$($_.status)|$($_.plan_sha256)|$($_.plan_digest)" }) -join "`n")
$digestText = @(
  'schema=lockwire.multitarget-link-evidence-handoff-suite.v1',
  "status=$status",
  "board_id=$BoardId",
  "target_digest=$targetDigestText",
  "threadx_sha256=$threadxPlanSha",
  "threadx_digest=$(if ($null -ne $threadxPlan) { "$($threadxPlan.plan_digest)" } else { '' })",
  "commands_sha256=$commandsTextSha"
) -join "`n"

$suite = [ordered]@{
  schema = 'lockwire.multitarget-link-evidence-handoff-suite.v1'
  status = $status
  target_count = $targetEntries.Count
  targets = @($targetEntries)
  board_id = $BoardId
  executes_live_io = $false
  may_open_device_now = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  threadx_board_evidence_handoff = [ordered]@{
    status = if ($null -ne $threadxPlan) { "$($threadxPlan.status)" } else { 'missing' }
    plan_path = $threadxPlanPath
    plan_sha256 = $threadxPlanSha
    plan_digest = if ($null -ne $threadxPlan) { "$($threadxPlan.plan_digest)" } else { '' }
    plan_command_exit_code = $threadxPlanCommand.exit_code
    check_command_exit_code = $threadxCheckCommand.exit_code
    executes_live_io = if ($null -ne $threadxPlan) { [bool]$threadxPlan.executes_live_io } else { $false }
    may_open_device_now = if ($null -ne $threadxPlan) { [bool]$threadxPlan.may_open_device_now } else { $false }
  }
  commands = @($commands)
  artifacts = @(
    (New-MultitargetSuiteArtifact 'multitarget suite commands text' $commandsTextPath)
    (New-MultitargetSuiteArtifact 'windows-npcap target handoff plan' (Join-Path (Join-Path $targetOutRoot 'windows-npcap') 'link-readiness-handoff-target-plan.json'))
    (New-MultitargetSuiteArtifact 'linux-raw target handoff plan' (Join-Path (Join-Path $targetOutRoot 'linux-raw') 'link-readiness-handoff-target-plan.json'))
    (New-MultitargetSuiteArtifact 'stm32-threadx target handoff plan' (Join-Path (Join-Path $targetOutRoot 'stm32-threadx') 'link-readiness-handoff-target-plan.json'))
    (New-MultitargetSuiteArtifact 'threadx board evidence handoff plan' $threadxPlanPath)
  )
  plan_digest = Get-MultitargetSuiteStringHash $digestText
  digest_source = $digestText
}

$suite | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output 'multitarget_link_evidence_handoff_suite=PASS'
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
Write-Output "commands_text_path=$commandsTextPath"
Write-Output 'executes_live_io=false'
Write-Output "digest=$($suite.plan_digest)"

if ($status -ne 'handoff-suite-ready') {
  exit 1
}
