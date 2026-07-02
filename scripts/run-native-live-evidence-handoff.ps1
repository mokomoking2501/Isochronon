param(
  [Parameter(Mandatory = $true)]
  [string]$HandoffPlanPath,

  [string]$RootDir = '',
  [string]$OutDir = '_build\lockwire-live-evidence-handoff-run',
  [switch]$AllowLiveExecution,
  [string]$ConfirmInterfaceName = '',
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:ValidationErrors = @()

function Add-HandoffRunError([string]$Message) {
  $script:ValidationErrors += $Message
}

function Resolve-HandoffRunPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-HandoffRunFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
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

function Get-HandoffRunFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Get-HandoffRunCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-HandoffRunArg([object]$Command, [string]$Arg) {
  return @((Get-HandoffRunCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-HandoffRunArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-HandoffRunCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-HandoffRunCommandShape([object]$Command, [string]$ExpectedFile, [string]$Name) {
  if ($null -eq $Command) {
    Add-HandoffRunError "command '$Name' is missing"
    return
  }
  if ((Get-HandoffRunArgValue $Command '-File') -ne $ExpectedFile) {
    Add-HandoffRunError "command '$Name' -File must be $ExpectedFile"
  }
  foreach ($dangerousArg in @('-Command', '-EncodedCommand', '-NoExit')) {
    if (Test-HandoffRunArg $Command $dangerousArg) {
      Add-HandoffRunError "command '$Name' must not include $dangerousArg"
    }
  }
}

function New-HandoffRunPlannedCommandRecord([object]$Command, [int]$Index) {
  return [ordered]@{
    index = $Index
    name = "$($Command.name)"
    may_open_nic_when_run = [bool]$Command.may_open_nic_when_run
    executed = $false
    exit_code = $null
    args = @(Get-HandoffRunCommandArgs $Command)
    command_line = "$($Command.command_line)"
    stdout_path = ''
    stdout_bytes = 0
    stdout_sha256 = $null
    stderr_path = ''
    stderr_bytes = 0
    stderr_sha256 = $null
  }
}

function Invoke-HandoffRunPowerShell(
  [string]$Name,
  [string[]]$ProcessArgs,
  [string]$StdoutPath,
  [string]$StderrPath,
  [bool]$MayOpenNic
) {
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  return [ordered]@{
    name = $Name
    may_open_nic_when_run = $MayOpenNic
    executed = $true
    exit_code = $LASTEXITCODE
    args = @($ProcessArgs)
    command_line = ''
    stdout_path = $StdoutPath
    stdout_bytes = Get-HandoffRunFileBytes $StdoutPath
    stdout_sha256 = Get-HandoffRunFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-HandoffRunFileBytes $StderrPath
    stderr_sha256 = Get-HandoffRunFileHash $StderrPath
  }
}

if (-not (Test-Path -LiteralPath $HandoffPlanPath)) {
  throw "Handoff plan not found: $HandoffPlanPath"
}

$resolvedHandoffPlanPath = (Resolve-Path -LiteralPath $HandoffPlanPath).ProviderPath
$handoff = Get-Content -Raw -LiteralPath $resolvedHandoffPlanPath | ConvertFrom-Json

if ($RootDir -eq '') {
  if ($handoff.workspace_root -and "$($handoff.workspace_root)" -ne '') {
    $RootDir = "$($handoff.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$resolvedOutDir = Resolve-HandoffRunPath $OutDir $RootDir
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'handoff-run-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$requirePcapArtifact = $RequirePcapArtifactChecks -or [bool]$handoff.policy.require_pcap_artifact_checks
$requireTShark = $RequirePcapTSharkChecks -or [bool]$handoff.policy.require_pcap_tshark_checks

$handoffCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-handoff-plan.ps1',
  '-HandoffPlanPath',
  $resolvedHandoffPlanPath,
  '-RootDir',
  $RootDir,
  '-RequireNoLiveExecution',
  '-RequireReady'
)
if ($requirePcapArtifact) {
  $handoffCheckArgs += '-RequirePcapArtifactChecks'
}
if ($requireTShark) {
  $handoffCheckArgs += '-RequirePcapTSharkChecks'
}

$handoffCheckRecord = $null
$commands = @($handoff.commands)
$commandRecords = @()
$refusalReasons = @()

Push-Location $RootDir
try {
  $handoffCheckRecord = Invoke-HandoffRunPowerShell `
    'native live evidence handoff checker' `
    $handoffCheckArgs `
    (Join-Path $logsDir 'handoff-check.stdout.txt') `
    (Join-Path $logsDir 'handoff-check.stderr.txt') `
    $false
} finally {
  Pop-Location
}

if ([int]$handoffCheckRecord['exit_code'] -ne 0) {
  Add-HandoffRunError "handoff checker failed with exit code $($handoffCheckRecord['exit_code'])"
}

if ($handoff.schema -ne 'lockwire.native-live-evidence-handoff.v1') {
  Add-HandoffRunError 'schema must be lockwire.native-live-evidence-handoff.v1'
}
if ("$($handoff.status)" -ne 'ready') {
  Add-HandoffRunError 'handoff status must be ready'
}
if ([bool]$handoff.executes_live_io) {
  Add-HandoffRunError 'handoff executes_live_io must be false'
}
if ($commands.Count -ne 2) {
  Add-HandoffRunError 'ready handoff must contain exactly two commands'
} else {
  Test-HandoffRunCommandShape $commands[0] 'scripts\run-native-live-evidence-bundle.ps1' 'native guarded live execution'
  Test-HandoffRunCommandShape $commands[1] 'scripts\check-native-live-evidence-guarded-run.ps1' 'native live execution guarded summary checker'
}

$selectedInterface = "$($handoff.source_session.selected_interface)"
if ($AllowLiveExecution) {
  if ($ConfirmInterfaceName -eq '') {
    $refusalReasons += '-ConfirmInterfaceName is required with -AllowLiveExecution'
  } elseif ($ConfirmInterfaceName -ne $selectedInterface) {
    $refusalReasons += '-ConfirmInterfaceName must match handoff selected interface'
  }
  if ($selectedInterface -in @('<NPF_INTERFACE_NAME>', '<RAW_SOCKET_INTERFACE_NAME>', '')) {
    $refusalReasons += 'live execution refuses placeholder or empty selected interface'
  }
} elseif ($ConfirmInterfaceName -ne '') {
  $refusalReasons += '-ConfirmInterfaceName is ignored without -AllowLiveExecution'
}

$liveExecutionPermitted = $AllowLiveExecution -and $script:ValidationErrors.Count -eq 0 -and $refusalReasons.Count -eq 0
$runMode = if ($script:ValidationErrors.Count -ne 0) {
  'failed'
} elseif ($liveExecutionPermitted) {
  'live-execution'
} elseif ($AllowLiveExecution -or $refusalReasons.Count -ne 0) {
  'refused'
} else {
  'dry-run'
}

if ($liveExecutionPermitted) {
  Push-Location $RootDir
  try {
    $liveRecord = Invoke-HandoffRunPowerShell `
      'native guarded live execution' `
      (Get-HandoffRunCommandArgs $commands[0]) `
      (Join-Path $logsDir 'guarded-live-execution.stdout.txt') `
      (Join-Path $logsDir 'guarded-live-execution.stderr.txt') `
      $true
    $checkRecord = Invoke-HandoffRunPowerShell `
      'native live execution guarded summary checker' `
      (Get-HandoffRunCommandArgs $commands[1]) `
      (Join-Path $logsDir 'guarded-live-check.stdout.txt') `
      (Join-Path $logsDir 'guarded-live-check.stderr.txt') `
      $false
    $commandRecords = @($liveRecord, $checkRecord)
    if ([int]$liveRecord['exit_code'] -ne 0) {
      Add-HandoffRunError "native guarded live execution failed with exit code $($liveRecord['exit_code'])"
    }
    if ([int]$checkRecord['exit_code'] -ne 0) {
      Add-HandoffRunError "native live execution guarded summary checker failed with exit code $($checkRecord['exit_code'])"
    }
  } finally {
    Pop-Location
  }
} else {
  for ($i = 0; $i -lt $commands.Count; $i += 1) {
    $commandRecords += New-HandoffRunPlannedCommandRecord $commands[$i] $i
  }
}

$summaryStatus = if ($script:ValidationErrors.Count -ne 0) {
  'failed'
} elseif ($refusalReasons.Count -ne 0) {
  'refused'
} else {
  'passed'
}

$summary = [ordered]@{
  schema = 'lockwire.native-live-evidence-handoff-run.v1'
  generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
  status = $summaryStatus
  mode = $runMode
  executes_live_io = $liveExecutionPermitted
  live_execution_permitted = $liveExecutionPermitted
  allow_live_execution = [bool]$AllowLiveExecution
  confirm_interface_name = $ConfirmInterfaceName
  root_dir = $RootDir
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  handoff_plan_path = $resolvedHandoffPlanPath
  handoff_plan_sha256 = Get-HandoffRunFileHash $resolvedHandoffPlanPath
  handoff_status = "$($handoff.status)"
  adapter = "$($handoff.adapter)"
  source_session_status = "$($handoff.source_session.status)"
  bundle_status = "$($handoff.bundle.status)"
  selected_interface = $selectedInterface
  planned_command_count = $commands.Count
  policy = [ordered]@{
    require_pcap_artifact_checks = [bool]$requirePcapArtifact
    require_pcap_tshark_checks = [bool]$requireTShark
  }
  handoff_check = $handoffCheckRecord
  commands = @($commandRecords)
  refusal_reasons = @($refusalReasons)
  validation_errors = @($script:ValidationErrors)
}

$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "handoff_run_summary_path=$summaryPath"
Write-Output "handoff_run_status=$summaryStatus"
Write-Output "handoff_run_mode=$runMode"
Write-Output "handoff_run_executes_live_io=$liveExecutionPermitted"
Write-Output "live_execution_permitted=$liveExecutionPermitted"
Write-Output "selected_interface=$selectedInterface"
Write-Output "planned_command_count=$($commands.Count)"

if ($summaryStatus -ne 'passed') {
  exit 1
}
