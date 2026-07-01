param(
  [Parameter(Mandatory = $true)]
  [string]$BundleSummaryPath,

  [string]$RootDir = '',
  [string]$OutDir = '',
  [switch]$DryRun,
  [switch]$AllowLiveExecution,
  [string]$ConfirmInterfaceName = '',
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:ValidationErrors = @()

function Add-GuardedRunError([string]$Message) {
  $script:ValidationErrors += $Message
}

function Resolve-GuardedEvidencePath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Resolve-GuardedOutputPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-GuardedFileHash([string]$Path) {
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

function Get-GuardedFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-GuardedJson([string]$Path, [string]$Label) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    Add-GuardedRunError "$Label path is required"
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-GuardedRunError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Get-GuardedCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-GuardedArg([object]$Command, [string]$Arg) {
  return @((Get-GuardedCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-GuardedArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-GuardedCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Require-GuardedArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (-not (Test-GuardedArg $Command $Arg)) {
    Add-GuardedRunError "$Prefix must include $Arg"
  }
}

function Require-GuardedNoArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (Test-GuardedArg $Command $Arg) {
    Add-GuardedRunError "$Prefix must not include $Arg"
  }
}

function Require-GuardedArgValue([object]$Command, [string]$Arg, [string]$Expected, [string]$Prefix) {
  $actual = Get-GuardedArgValue $Command $Arg
  if ($actual -ne $Expected) {
    Add-GuardedRunError "$Prefix $Arg must be '$Expected', got '$actual'"
  }
}

function Require-GuardedLeadingPowerShellArgs([object]$Command, [string]$ExpectedFile, [string]$Prefix) {
  $args = @(Get-GuardedCommandArgs $Command)
  if ($args.Count -lt 4) {
    Add-GuardedRunError "$Prefix args must include -ExecutionPolicy Bypass -File $ExpectedFile"
    return
  }
  if ($args[0] -ne '-ExecutionPolicy' -or $args[1] -ne 'Bypass' -or $args[2] -ne '-File' -or $args[3] -ne $ExpectedFile) {
    Add-GuardedRunError "$Prefix args must start with -ExecutionPolicy Bypass -File $ExpectedFile"
  }
  if (Test-GuardedArg $Command '-Command') {
    Add-GuardedRunError "$Prefix must not include -Command"
  }
  if (Test-GuardedArg $Command '-EncodedCommand') {
    Add-GuardedRunError "$Prefix must not include -EncodedCommand"
  }
  if (Test-GuardedArg $Command '-NoExit') {
    Add-GuardedRunError "$Prefix must not include -NoExit"
  }
}

function Test-GuardedPlanShape([object]$Plan, [object]$Bundle) {
  if ($Plan.schema -ne 'lockwire.native-live-evidence-plan.v1') {
    Add-GuardedRunError 'live evidence plan schema must be lockwire.native-live-evidence-plan.v1'
  }
  if ([bool]$Plan.executes_live_io) {
    Add-GuardedRunError 'live evidence plan executes_live_io must be false'
  }
  if ("$($Plan.status)" -ne "$($Bundle.status)") {
    Add-GuardedRunError 'bundle status must match live evidence plan status'
  }
  if ("$($Plan.selected_interface)" -ne "$($Bundle.selected_interface)") {
    Add-GuardedRunError 'bundle selected_interface must match live evidence plan selected_interface'
  }
  $adapter = "$($Plan.adapter)"
  if ($adapter -notin @('npcap', 'raw-socket')) {
    Add-GuardedRunError 'live evidence plan adapter must be npcap or raw-socket'
  }
  if ("$($Bundle.adapter)" -ne $adapter) {
    Add-GuardedRunError 'bundle adapter must match live evidence plan adapter'
  }

  $commands = @($Plan.commands)
  if ($commands.Count -ne 2) {
    Add-GuardedRunError 'live evidence plan must contain exactly two commands'
    return
  }

  $runner = $commands[0]
  $checker = $commands[1]

  if ("$($runner.name)" -ne 'native live preflight') {
    Add-GuardedRunError 'commands[0].name must be native live preflight'
  }
  if (-not [bool]$runner.may_open_nic_when_run) {
    Add-GuardedRunError 'runner may_open_nic_when_run must be true'
  }
  Require-GuardedLeadingPowerShellArgs $runner 'scripts\native-live-preflight.ps1' 'runner'
  Require-GuardedArgValue $runner '-Adapter' $adapter 'runner'
  Require-GuardedArgValue $runner '-InterfaceName' "$($Plan.selected_interface)" 'runner'
  Require-GuardedArgValue $runner '-OutDir' "$($Plan.live_out_dir)" 'runner'

  if ("$($Plan.mode)" -eq 'send-capture') {
    Require-GuardedArg $runner '-AllowSend' 'runner'
    Require-GuardedArg $runner '-AllowCapture' 'runner'
  } elseif ("$($Plan.mode)" -eq 'capture-only') {
    Require-GuardedNoArg $runner '-AllowSend' 'runner'
    Require-GuardedArg $runner '-AllowCapture' 'runner'
  } elseif ("$($Plan.mode)" -eq 'send-only') {
    Require-GuardedArg $runner '-AllowSend' 'runner'
    Require-GuardedNoArg $runner '-AllowCapture' 'runner'
  } else {
    Add-GuardedRunError "plan mode must be send-capture, capture-only, or send-only: $($Plan.mode)"
  }

  if ([bool]$Plan.policy.require_pcap_artifact_checks) {
    Require-GuardedArg $runner '-CheckPcapArtifacts' 'runner'
  } else {
    Require-GuardedNoArg $runner '-CheckPcapArtifacts' 'runner'
  }
  if ([bool]$Plan.policy.require_pcap_tshark_checks) {
    Require-GuardedArg $runner '-CheckPcapWithTShark' 'runner'
  } else {
    Require-GuardedNoArg $runner '-CheckPcapWithTShark' 'runner'
  }

  if ("$($checker.name)" -ne 'native live manifest checker') {
    Add-GuardedRunError 'commands[1].name must be native live manifest checker'
  }
  if ([bool]$checker.may_open_nic_when_run) {
    Add-GuardedRunError 'checker may_open_nic_when_run must be false'
  }
  Require-GuardedLeadingPowerShellArgs $checker 'scripts\check-native-preflight-manifest.ps1' 'checker'
  Require-GuardedArgValue $checker '-ManifestPath' "$($Plan.live_manifest_path)" 'checker'
  Require-GuardedArg $checker '-RootDir' 'checker'
  Require-GuardedArg $checker '-RequireLiveAttempt' 'checker'
  Require-GuardedArg $checker '-RequireEnvironmentSnapshot' 'checker'
  Require-GuardedArg $checker '-RequireLiveEvidenceFields' 'checker'

  if ([bool]$Plan.policy.require_pcap_artifact_checks) {
    Require-GuardedArg $checker '-RequirePcapArtifactChecks' 'checker'
  } else {
    Require-GuardedNoArg $checker '-RequirePcapArtifactChecks' 'checker'
  }
  if ([bool]$Plan.policy.require_pcap_tshark_checks) {
    Require-GuardedArg $checker '-RequirePcapTSharkChecks' 'checker'
  } else {
    Require-GuardedNoArg $checker '-RequirePcapTSharkChecks' 'checker'
  }
}

function New-GuardedPlannedCommandRecord([object]$Command, [int]$Index) {
  return [ordered]@{
    index = $Index
    name = "$($Command.name)"
    may_open_nic_when_run = [bool]$Command.may_open_nic_when_run
    executed = $false
    exit_code = $null
    args = @(Get-GuardedCommandArgs $Command)
    stdout_path = ''
    stdout_bytes = 0
    stdout_sha256 = $null
    stderr_path = ''
    stderr_bytes = 0
    stderr_sha256 = $null
  }
}

function Invoke-GuardedPowerShell(
  [string]$Name,
  [string[]]$ProcessArgs,
  [string]$StdoutPath,
  [string]$StderrPath,
  [bool]$MayOpenNic
) {
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  $exitCode = $LASTEXITCODE
  return [ordered]@{
    name = $Name
    may_open_nic_when_run = $MayOpenNic
    executed = $true
    exit_code = $exitCode
    args = @($ProcessArgs)
    stdout_path = $StdoutPath
    stdout_bytes = Get-GuardedFileBytes $StdoutPath
    stdout_sha256 = Get-GuardedFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-GuardedFileBytes $StderrPath
    stderr_sha256 = Get-GuardedFileHash $StderrPath
  }
}

if ($DryRun -and $AllowLiveExecution) {
  throw '-DryRun and -AllowLiveExecution are mutually exclusive'
}

if (-not (Test-Path -LiteralPath $BundleSummaryPath)) {
  throw "Bundle summary not found: $BundleSummaryPath"
}

$resolvedBundleSummaryPath = (Resolve-Path -LiteralPath $BundleSummaryPath).ProviderPath
$bundle = Get-Content -Raw -LiteralPath $resolvedBundleSummaryPath | ConvertFrom-Json

if ($RootDir -eq '') {
  if ($bundle.workspace_root -and "$($bundle.workspace_root)" -ne '') {
    $RootDir = "$($bundle.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$bundleOutDir = if ($bundle.out_dir -and "$($bundle.out_dir)" -ne '') {
  Resolve-GuardedEvidencePath "$($bundle.out_dir)" $RootDir
} else {
  Split-Path -Parent $resolvedBundleSummaryPath
}
$resolvedOutDir = if ($OutDir -eq '') {
  Join-Path $bundleOutDir 'guarded-run'
} else {
  Resolve-GuardedOutputPath $OutDir $RootDir
}
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'guarded-live-run-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$requireReadyForCheck = $RequireReady -or $AllowLiveExecution
$requirePcapArtifactForCheck = $RequirePcapArtifactChecks -or [bool]$bundle.policy.require_pcap_artifact_checks
$requireTSharkForCheck = $RequirePcapTSharkChecks -or [bool]$bundle.policy.require_pcap_tshark_checks

$bundleCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-bundle.ps1',
  '-BundleSummaryPath',
  $resolvedBundleSummaryPath,
  '-RootDir',
  $RootDir
)
if ($requireReadyForCheck) {
  $bundleCheckArgs += '-RequireReady'
}
if ($AllowUnlistedInterface -and (-not $AllowLiveExecution)) {
  $bundleCheckArgs += '-AllowUnlistedInterface'
}
if ($requirePcapArtifactForCheck) {
  $bundleCheckArgs += '-RequirePcapArtifactChecks'
}
if ($requireTSharkForCheck) {
  $bundleCheckArgs += '-RequirePcapTSharkChecks'
}

$bundleCheckStdout = Join-Path $logsDir 'bundle-check.stdout.txt'
$bundleCheckStderr = Join-Path $logsDir 'bundle-check.stderr.txt'
$bundleCheckRecord = Invoke-GuardedPowerShell 'native live evidence bundle checker' $bundleCheckArgs $bundleCheckStdout $bundleCheckStderr $false
if ([int]$bundleCheckRecord['exit_code'] -ne 0) {
  Add-GuardedRunError "bundle checker failed with exit code $($bundleCheckRecord['exit_code'])"
}

$planPath = ''
$plan = $null
if ($bundle.live_plan -and $bundle.live_plan.path) {
  $planPath = Resolve-GuardedEvidencePath "$($bundle.live_plan.path)" $RootDir
  $plan = Read-GuardedJson $planPath 'live evidence plan'
} else {
  Add-GuardedRunError 'bundle live_plan.path is required'
}

if ($null -ne $plan) {
  Test-GuardedPlanShape $plan $bundle
  if ($RequirePcapArtifactChecks -and -not [bool]$plan.policy.require_pcap_artifact_checks) {
    Add-GuardedRunError '-RequirePcapArtifactChecks requires plan.policy.require_pcap_artifact_checks=true'
  }
  if ($RequirePcapTSharkChecks -and -not [bool]$plan.policy.require_pcap_tshark_checks) {
    Add-GuardedRunError '-RequirePcapTSharkChecks requires plan.policy.require_pcap_tshark_checks=true'
  }
}

$refusalReasons = @()
if ($AllowLiveExecution) {
  if ("$($bundle.status)" -ne 'ready') {
    $refusalReasons += "live execution requires bundle status=ready, got $($bundle.status)"
  }
  if (-not [bool]$bundle.ready_to_execute_live_plan) {
    $refusalReasons += 'live execution requires ready_to_execute_live_plan=true'
  }
  if (-not [bool]$bundle.selected_interface_known) {
    $refusalReasons += 'live execution requires selected_interface_known=true'
  }
  if ($ConfirmInterfaceName -eq '') {
    $refusalReasons += '-ConfirmInterfaceName is required with -AllowLiveExecution'
  } elseif ("$($bundle.selected_interface)" -ne $ConfirmInterfaceName) {
    $refusalReasons += '-ConfirmInterfaceName must match bundle selected_interface'
  }
  $interfacePlaceholder = if ($null -ne $plan -and "$($plan.adapter)" -eq 'raw-socket') {
    '<RAW_SOCKET_INTERFACE_NAME>'
  } else {
    '<NPF_INTERFACE_NAME>'
  }
  if ($null -ne $plan -and "$($plan.selected_interface)" -eq $interfacePlaceholder) {
    $refusalReasons += "live execution refuses $interfacePlaceholder placeholder"
  }
}

$liveExecutionPermitted = $AllowLiveExecution -and $script:ValidationErrors.Count -eq 0 -and $refusalReasons.Count -eq 0
$runMode = if ($liveExecutionPermitted) {
  'live-execution'
} elseif ($AllowLiveExecution) {
  'refused'
} else {
  'dry-run'
}

$commandRecords = @()
$originalLocation = (Get-Location).ProviderPath
try {
  if ($liveExecutionPermitted -and $null -ne $plan) {
    Push-Location $RootDir
    $runner = @($plan.commands)[0]
    $checker = @($plan.commands)[1]
    $runnerStdout = Join-Path $logsDir 'native-live-preflight.stdout.txt'
    $runnerStderr = Join-Path $logsDir 'native-live-preflight.stderr.txt'
    $checkerStdout = Join-Path $logsDir 'native-live-manifest-check.stdout.txt'
    $checkerStderr = Join-Path $logsDir 'native-live-manifest-check.stderr.txt'
    $runnerRecord = Invoke-GuardedPowerShell 'native live preflight' (Get-GuardedCommandArgs $runner) $runnerStdout $runnerStderr $true
    $checkerRecord = Invoke-GuardedPowerShell 'native live manifest checker' (Get-GuardedCommandArgs $checker) $checkerStdout $checkerStderr $false
    $commandRecords = @($runnerRecord, $checkerRecord)
    if ([int]$runnerRecord['exit_code'] -ne 0) {
      Add-GuardedRunError "native live preflight failed with exit code $($runnerRecord['exit_code'])"
    }
    if ([int]$checkerRecord['exit_code'] -ne 0) {
      Add-GuardedRunError "native live manifest checker failed with exit code $($checkerRecord['exit_code'])"
    }
  } elseif ($null -ne $plan) {
    $index = 0
    foreach ($command in @($plan.commands)) {
      $commandRecords += New-GuardedPlannedCommandRecord $command $index
      $index += 1
    }
  }
} finally {
  if ((Get-Location).ProviderPath -ne $originalLocation) {
    Pop-Location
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
  schema = 'lockwire.native-live-evidence-guarded-run.v1'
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
  bundle_summary_path = $resolvedBundleSummaryPath
  bundle_summary_sha256 = Get-GuardedFileHash $resolvedBundleSummaryPath
  bundle_status = "$($bundle.status)"
  bundle_pipeline_status = "$($bundle.pipeline_status)"
  bundle_ready_to_execute_live_plan = [bool]$bundle.ready_to_execute_live_plan
  adapter = "$($bundle.adapter)"
  selected_interface = "$($bundle.selected_interface)"
  selected_interface_known = [bool]$bundle.selected_interface_known
  plan_path = $planPath
  plan_status = if ($null -ne $plan) { "$($plan.status)" } else { '' }
  live_manifest_path = if ($null -ne $plan) { "$($plan.live_manifest_path)" } else { '' }
  planned_command_count = if ($null -ne $plan) { @($plan.commands).Count } else { 0 }
  policy = [ordered]@{
    require_ready = [bool]$requireReadyForCheck
    allow_unlisted_interface = [bool]($AllowUnlistedInterface -and (-not $AllowLiveExecution))
    require_pcap_artifact_checks = [bool]$requirePcapArtifactForCheck
    require_pcap_tshark_checks = [bool]$requireTSharkForCheck
  }
  bundle_check = $bundleCheckRecord
  commands = @($commandRecords)
  refusal_reasons = @($refusalReasons)
  validation_errors = @($script:ValidationErrors)
}

$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "guarded_live_run_summary_path=$summaryPath"
Write-Output "guarded_live_run_status=$summaryStatus"
Write-Output "guarded_live_run_mode=$runMode"
Write-Output "guarded_live_executes_live_io=$liveExecutionPermitted"
Write-Output "live_execution_permitted=$liveExecutionPermitted"
Write-Output "bundle_status=$($bundle.status)"
Write-Output "planned_command_count=$($summary.planned_command_count)"
Write-Output "selected_interface=$($bundle.selected_interface)"

if ($summaryStatus -ne 'passed') {
  exit 1
}
