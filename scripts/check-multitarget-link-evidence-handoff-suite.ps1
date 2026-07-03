param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireHostTargets,
  [switch]$RequireEmbeddedBlocked
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-MultitargetSuiteCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-MultitargetSuiteCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-MultitargetSuiteCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-MultitargetSuiteCheckStringHash([string]$Text) {
  return Get-MultitargetSuiteCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-MultitargetSuiteCheckFileHash([string]$Path) {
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

function Get-MultitargetSuiteCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-MultitargetSuiteLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-MultitargetSuiteCheckPath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-MultitargetSuiteCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-MultitargetSuiteCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Command.$bytesField -ne (Get-MultitargetSuiteCheckFileBytes $path)) {
    Add-MultitargetSuiteCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-MultitargetSuiteCheckFileHash $path)) {
    Add-MultitargetSuiteCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-MultitargetSuiteArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-MultitargetSuiteCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-MultitargetSuiteCheckError "artifact '$label' path is required"
    return
  }
  if (-not [bool]$Artifact.present) {
    Add-MultitargetSuiteCheckError "artifact '$label' must be present"
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-MultitargetSuiteCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-MultitargetSuiteCheckFileBytes $path)) {
    Add-MultitargetSuiteCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-MultitargetSuiteCheckFileHash $path)) {
    Add-MultitargetSuiteCheckError "artifact '$label' sha256 mismatch"
  }
}

function Get-MultitargetSuiteTarget([object[]]$Targets, [string]$TargetName) {
  $matches = @($Targets | Where-Object { "$($_.target)" -eq $TargetName })
  if ($matches.Count -eq 0) {
    Add-MultitargetSuiteCheckError "target '$TargetName' is missing"
    return $null
  }
  if ($matches.Count -gt 1) {
    Add-MultitargetSuiteCheckError "target '$TargetName' appears more than once"
  }
  return $matches[0]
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

if ($suite.schema -ne 'lockwire.multitarget-link-evidence-handoff-suite.v1') {
  Add-MultitargetSuiteCheckError 'schema must be lockwire.multitarget-link-evidence-handoff-suite.v1'
}
if ("$($suite.status)" -notin @('handoff-suite-ready', 'failed')) {
  Add-MultitargetSuiteCheckError 'status must be handoff-suite-ready or failed'
}
if ([int]$suite.target_count -ne 3) {
  Add-MultitargetSuiteCheckError 'target_count must be 3'
}
if ([bool]$suite.executes_live_io) {
  Add-MultitargetSuiteCheckError 'executes_live_io must be false'
}
if ([bool]$suite.may_open_device_now) {
  Add-MultitargetSuiteCheckError 'may_open_device_now must be false'
}
if ($RequireNoLiveExecution -and ([bool]$suite.executes_live_io -or [bool]$suite.may_open_device_now)) {
  Add-MultitargetSuiteCheckError '-RequireNoLiveExecution requires no execution and no device open now'
}

$commandsTextPath = Resolve-MultitargetSuiteCheckPath "$($suite.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-MultitargetSuiteCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-MultitargetSuiteCheckFileHash $commandsTextPath) -ne "$($suite.commands_text_sha256)") {
  Add-MultitargetSuiteCheckError 'commands_text_sha256 mismatch'
}

$targets = @($suite.targets)
$windowsTarget = Get-MultitargetSuiteTarget $targets 'windows-npcap'
$linuxTarget = Get-MultitargetSuiteTarget $targets 'linux-raw'
$stm32Target = Get-MultitargetSuiteTarget $targets 'stm32-threadx'

foreach ($target in @($windowsTarget, $linuxTarget, $stm32Target)) {
  if ($null -eq $target) {
    continue
  }
  $planPath = Resolve-MultitargetSuiteCheckPath "$($target.plan_path)" $RootDir
  if (-not (Test-Path -LiteralPath $planPath)) {
    Add-MultitargetSuiteCheckError "target plan not found: $planPath"
    continue
  }
  if ((Get-MultitargetSuiteCheckFileHash $planPath) -ne "$($target.plan_sha256)") {
    Add-MultitargetSuiteCheckError "$($target.target) plan_sha256 mismatch"
  }
  $plan = Get-Content -Raw -LiteralPath $planPath | ConvertFrom-Json
  if ("$($plan.plan_digest)" -ne "$($target.plan_digest)") {
    Add-MultitargetSuiteCheckError "$($target.target) plan_digest mismatch"
  }
  if ([bool]$plan.executes_live_io -or [bool]$plan.may_open_device_now) {
    Add-MultitargetSuiteCheckError "$($target.target) plan must not execute or open device now"
  }
  if ([int]$target.plan_command_exit_code -ne 0 -or [int]$target.check_command_exit_code -ne 0) {
    Add-MultitargetSuiteCheckError "$($target.target) command exit codes must be 0"
  }
}

if ($RequireHostTargets) {
  if ($windowsTarget.status -notin @('needs-interface', 'ready')) {
    Add-MultitargetSuiteCheckError 'windows-npcap status must be needs-interface or ready'
  }
  if ($linuxTarget.status -notin @('needs-interface', 'ready')) {
    Add-MultitargetSuiteCheckError 'linux-raw status must be needs-interface or ready'
  }
}
if ($RequireEmbeddedBlocked -and "$($stm32Target.status)" -ne 'blocked') {
  Add-MultitargetSuiteCheckError 'stm32-threadx target status must be blocked'
}

$threadx = $suite.threadx_board_evidence_handoff
$threadxPlanPath = Resolve-MultitargetSuiteCheckPath "$($threadx.plan_path)" $RootDir
if (-not (Test-Path -LiteralPath $threadxPlanPath)) {
  Add-MultitargetSuiteCheckError "threadx board evidence handoff plan not found: $threadxPlanPath"
} else {
  if ((Get-MultitargetSuiteCheckFileHash $threadxPlanPath) -ne "$($threadx.plan_sha256)") {
    Add-MultitargetSuiteCheckError 'threadx handoff plan_sha256 mismatch'
  }
  $threadxPlan = Get-Content -Raw -LiteralPath $threadxPlanPath | ConvertFrom-Json
  if ("$($threadxPlan.plan_digest)" -ne "$($threadx.plan_digest)") {
    Add-MultitargetSuiteCheckError 'threadx handoff plan_digest mismatch'
  }
  if ([bool]$threadxPlan.executes_live_io -or [bool]$threadxPlan.may_open_device_now) {
    Add-MultitargetSuiteCheckError 'threadx handoff plan must not execute or open device now'
  }
}
if ([int]$threadx.plan_command_exit_code -ne 0 -or [int]$threadx.check_command_exit_code -ne 0) {
  Add-MultitargetSuiteCheckError 'threadx handoff command exit codes must be 0'
}
if ($RequireEmbeddedBlocked -and "$($threadx.status)" -ne 'blocked-template-ready') {
  Add-MultitargetSuiteCheckError 'threadx board evidence handoff status must be blocked-template-ready'
}

$commands = @($suite.commands)
if ($commands.Count -ne 8) {
  Add-MultitargetSuiteCheckError 'suite must record exactly eight command logs'
}
foreach ($command in $commands) {
  if ([int]$command.exit_code -ne 0) {
    Add-MultitargetSuiteCheckError "command '$($command.name)' exit_code must be 0"
  }
  $stdoutPath = Test-MultitargetSuiteLoggedFile $command 'stdout' $true
  $null = Test-MultitargetSuiteLoggedFile $command 'stderr' $true
  if ($stdoutPath -ne '' -and "$($command.name)" -match 'checker') {
    $stdout = Get-Content -Raw -LiteralPath $stdoutPath
    if ($stdout -notmatch 'check=PASS') {
      Add-MultitargetSuiteCheckError "checker command '$($command.name)' stdout must include check=PASS"
    }
  }
}

foreach ($artifact in @($suite.artifacts)) {
  Test-MultitargetSuiteArtifact $artifact
}

$targetDigestText = (@($targets | ForEach-Object { "$($_.target)|$($_.status)|$($_.plan_sha256)|$($_.plan_digest)" }) -join "`n")
$digestText = @(
  'schema=lockwire.multitarget-link-evidence-handoff-suite.v1',
  "status=$($suite.status)",
  "board_id=$($suite.board_id)",
  "target_digest=$targetDigestText",
  "threadx_sha256=$($threadx.plan_sha256)",
  "threadx_digest=$($threadx.plan_digest)",
  "commands_sha256=$($suite.commands_text_sha256)"
) -join "`n"
if ((Get-MultitargetSuiteCheckStringHash $digestText) -ne "$($suite.plan_digest)") {
  Add-MultitargetSuiteCheckError 'plan_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'multitarget_link_evidence_handoff_suite_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'multitarget_link_evidence_handoff_suite_check=PASS'
Write-Output "status=$($suite.status)"
Write-Output "target_count=$($suite.target_count)"
Write-Output "digest=$($suite.plan_digest)"
