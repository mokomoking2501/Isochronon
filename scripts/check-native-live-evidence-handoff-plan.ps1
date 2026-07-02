param(
  [Parameter(Mandatory = $true)]
  [string]$HandoffPlanPath,

  [string]$RootDir = '',
  [switch]$AllowFailed,
  [switch]$RequireReady,
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-HandoffCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-HandoffEvidencePath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Resolve-HandoffComparablePath([string]$Path, [string]$BaseDir) {
  $resolved = Resolve-HandoffEvidencePath $Path $BaseDir
  if ([string]::IsNullOrWhiteSpace($resolved)) {
    return ''
  }
  if (Test-Path -LiteralPath $resolved) {
    return (Resolve-Path -LiteralPath $resolved).ProviderPath
  }
  return [System.IO.Path]::GetFullPath($resolved)
}

function Get-HandoffFileHash([string]$Path) {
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

function Get-HandoffFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-HandoffJson([string]$Path, [string]$Label) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    Add-HandoffCheckError "$Label path is required"
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-HandoffCheckError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Require-HandoffString([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-HandoffCheckError "$Field is required"
  }
}

function Get-HandoffCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-HandoffArg([object]$Command, [string]$Arg) {
  return @((Get-HandoffCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-HandoffArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-HandoffCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-HandoffDangerousArgs([object]$Command, [string]$Label) {
  $dangerousArgs = @('-Command', '-EncodedCommand', '-NoExit')
  foreach ($arg in $dangerousArgs) {
    if (Test-HandoffArg $Command $arg) {
      Add-HandoffCheckError "command '$Label' must not include $arg"
    }
  }
}

function Test-HandoffPathArg(
  [object]$Command,
  [string]$Arg,
  [string]$Expected,
  [string]$BaseDir,
  [string]$Label
) {
  $actual = Get-HandoffArgValue $Command $Arg
  if ([string]::IsNullOrWhiteSpace($actual)) {
    Add-HandoffCheckError "command '$Label' must include $Arg"
    return
  }
  $actualComparable = Resolve-HandoffComparablePath $actual $BaseDir
  $expectedComparable = Resolve-HandoffComparablePath $Expected $BaseDir
  if ($actualComparable -ne $expectedComparable) {
    Add-HandoffCheckError "command '$Label' $Arg must be $expectedComparable, got $actualComparable"
  }
}

function Test-HandoffLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-HandoffEvidencePath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-HandoffCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-HandoffCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Command.$bytesField -ne (Get-HandoffFileBytes $path)) {
    Add-HandoffCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-HandoffFileHash $path)) {
    Add-HandoffCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Get-HandoffArtifact([object[]]$Artifacts, [string]$Label) {
  $matches = @($Artifacts | Where-Object { "$($_.label)" -eq $Label })
  if ($matches.Count -eq 0) {
    Add-HandoffCheckError "artifact '$Label' is missing"
    return $null
  }
  if ($matches.Count -gt 1) {
    Add-HandoffCheckError "artifact '$Label' appears more than once"
  }
  return $matches[0]
}

function Test-HandoffArtifact([object]$Artifact, [bool]$Required) {
  if ($null -eq $Artifact) {
    return ''
  }
  $label = "$($Artifact.label)"
  $path = Resolve-HandoffEvidencePath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-HandoffCheckError "artifact '$label' path is required"
    return ''
  }
  if ($Required -and -not [bool]$Artifact.present) {
    Add-HandoffCheckError "artifact '$label' must be marked present"
  }
  if (-not [bool]$Artifact.present) {
    return $path
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-HandoffCheckError "artifact '$label' file not found: $path"
    return $path
  }
  if ([int64]$Artifact.bytes -ne (Get-HandoffFileBytes $path)) {
    Add-HandoffCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-HandoffFileHash $path)) {
    Add-HandoffCheckError "artifact '$label' sha256 mismatch"
  }
  return $path
}

if (-not (Test-Path -LiteralPath $HandoffPlanPath)) {
  throw "Handoff plan not found: $HandoffPlanPath"
}

$resolvedPlanPath = (Resolve-Path -LiteralPath $HandoffPlanPath).ProviderPath
$handoff = Get-Content -Raw -LiteralPath $resolvedPlanPath | ConvertFrom-Json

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

$commands = @($handoff.commands)
$artifacts = @($handoff.artifacts)
$status = "$($handoff.status)"
$policyRequiresPcapArtifact = [bool]$handoff.policy.require_pcap_artifact_checks
$policyRequiresTShark = [bool]$handoff.policy.require_pcap_tshark_checks

if ($handoff.schema -ne 'lockwire.native-live-evidence-handoff.v1') {
  Add-HandoffCheckError 'schema must be lockwire.native-live-evidence-handoff.v1'
}
if ($status -notin @('ready', 'failed')) {
  Add-HandoffCheckError 'status must be ready or failed'
}
if ($status -eq 'failed' -and -not $AllowFailed) {
  Add-HandoffCheckError 'status=failed requires -AllowFailed'
}
if ($RequireReady -and $status -ne 'ready') {
  Add-HandoffCheckError '-RequireReady requires status=ready'
}
if ([bool]$handoff.executes_live_io) {
  Add-HandoffCheckError 'executes_live_io must be false'
}
if ($RequireNoLiveExecution -and [bool]$handoff.executes_live_io) {
  Add-HandoffCheckError '-RequireNoLiveExecution requires executes_live_io=false'
}
if ($RequirePcapArtifactChecks -and -not $policyRequiresPcapArtifact) {
  Add-HandoffCheckError '-RequirePcapArtifactChecks requires policy.require_pcap_artifact_checks=true'
}
if ($RequirePcapTSharkChecks -and -not $policyRequiresTShark) {
  Add-HandoffCheckError '-RequirePcapTSharkChecks requires policy.require_pcap_tshark_checks=true'
}

Require-HandoffString $handoff.workspace_root 'workspace_root'
Require-HandoffString $handoff.out_dir 'out_dir'
Require-HandoffString $handoff.summary_path 'summary_path'
Require-HandoffString $handoff.commands_text_path 'commands_text_path'
Require-HandoffString $handoff.source_session.summary_path 'source_session.summary_path'
Require-HandoffString $handoff.source_session.summary_sha256 'source_session.summary_sha256'
Require-HandoffString $handoff.bundle.summary_path 'bundle.summary_path'
Require-HandoffString $handoff.bundle.summary_sha256 'bundle.summary_sha256'
Require-HandoffString $handoff.live_execution.guarded_run_summary_path 'live_execution.guarded_run_summary_path'

$sourceSessionPath = Resolve-HandoffEvidencePath "$($handoff.source_session.summary_path)" $RootDir
$sourceSession = Read-HandoffJson $sourceSessionPath 'source session summary'
if ($null -ne $sourceSession) {
  if ((Get-HandoffFileHash $sourceSessionPath) -ne "$($handoff.source_session.summary_sha256)") {
    Add-HandoffCheckError 'source_session.summary_sha256 mismatch'
  }
  if ($sourceSession.schema -ne 'lockwire.native-live-evidence-session.v1') {
    Add-HandoffCheckError 'source session schema must be lockwire.native-live-evidence-session.v1'
  }
  if ([bool]$sourceSession.executes_live_io) {
    Add-HandoffCheckError 'source session executes_live_io must be false'
  }
  if ("$($sourceSession.status)" -ne "$($handoff.source_session.status)") {
    Add-HandoffCheckError 'source_session.status must match source session summary'
  }
  if ("$($sourceSession.pipeline_status)" -ne "$($handoff.source_session.pipeline_status)") {
    Add-HandoffCheckError 'source_session.pipeline_status must match source session summary'
  }
  if ("$($sourceSession.selected_interface)" -ne "$($handoff.source_session.selected_interface)") {
    Add-HandoffCheckError 'source_session.selected_interface must match source session summary'
  }
  if ([bool]$sourceSession.selected_interface_known -ne [bool]$handoff.source_session.selected_interface_known) {
    Add-HandoffCheckError 'source_session.selected_interface_known must match source session summary'
  }
  if ([bool]$sourceSession.ready_to_execute_live_plan -ne [bool]$handoff.source_session.ready_to_execute_live_plan) {
    Add-HandoffCheckError 'source_session.ready_to_execute_live_plan must match source session summary'
  }
}

$adapter = "$($handoff.adapter)"
if ([string]::IsNullOrWhiteSpace($adapter) -and $null -ne $sourceSession) {
  $adapter = "$($sourceSession.adapter)"
}

if ($RequireReady -and $null -ne $sourceSession) {
  if ("$($sourceSession.status)" -ne 'ready') {
    Add-HandoffCheckError '-RequireReady requires source session status=ready'
  }
  if ("$($sourceSession.pipeline_status)" -ne 'passed') {
    Add-HandoffCheckError '-RequireReady requires source session pipeline_status=passed'
  }
  if (-not [bool]$sourceSession.selected_interface_known) {
    Add-HandoffCheckError '-RequireReady requires source session selected_interface_known=true'
  }
  if (-not [bool]$sourceSession.ready_to_execute_live_plan) {
    Add-HandoffCheckError '-RequireReady requires source session ready_to_execute_live_plan=true'
  }
}

$bundlePath = Resolve-HandoffEvidencePath "$($handoff.bundle.summary_path)" $RootDir
$bundle = Read-HandoffJson $bundlePath 'bundle summary'
if ($null -ne $bundle) {
  if ([string]::IsNullOrWhiteSpace($adapter)) {
    $adapter = "$($bundle.adapter)"
  }
  if ((Get-HandoffFileHash $bundlePath) -ne "$($handoff.bundle.summary_sha256)") {
    Add-HandoffCheckError 'bundle.summary_sha256 mismatch'
  }
  if ($bundle.schema -ne 'lockwire.native-live-evidence-bundle.v1') {
    Add-HandoffCheckError 'bundle schema must be lockwire.native-live-evidence-bundle.v1'
  }
  if ("$($bundle.adapter)" -ne $adapter) {
    Add-HandoffCheckError 'bundle adapter must match handoff adapter'
  }
  if ("$($bundle.status)" -ne "$($handoff.bundle.status)") {
    Add-HandoffCheckError 'bundle.status must match bundle summary'
  }
  if ($null -ne $sourceSession -and "$($bundle.status)" -ne "$($sourceSession.bundle.status)") {
    Add-HandoffCheckError 'bundle status must match source session bundle.status'
  }
  if ($RequireReady) {
    if ("$($bundle.status)" -ne 'ready') {
      Add-HandoffCheckError '-RequireReady requires bundle status=ready'
    }
    if (-not [bool]$bundle.ready_to_execute_live_plan) {
      Add-HandoffCheckError '-RequireReady requires bundle ready_to_execute_live_plan=true'
    }
    if (-not [bool]$bundle.selected_interface_known) {
      Add-HandoffCheckError '-RequireReady requires bundle selected_interface_known=true'
    }
  }
  if ($policyRequiresPcapArtifact -and -not [bool]$bundle.policy.require_pcap_artifact_checks) {
    Add-HandoffCheckError 'handoff pcap artifact policy requires bundle policy'
  }
  if ($policyRequiresTShark -and -not [bool]$bundle.policy.require_pcap_tshark_checks) {
    Add-HandoffCheckError 'handoff TShark policy requires bundle policy'
  }
}
if ([string]::IsNullOrWhiteSpace($adapter) -and "$($handoff.source_session.selected_interface)".StartsWith('\Device\NPF')) {
  $adapter = 'npcap'
}

if ($adapter -notin @('npcap', 'raw-socket')) {
  Add-HandoffCheckError 'adapter must be npcap or raw-socket'
}
if ($handoff.source_session.adapter -and "$($handoff.source_session.adapter)" -ne $adapter) {
  Add-HandoffCheckError 'source_session.adapter must match adapter'
}
if ($handoff.bundle.adapter -and "$($handoff.bundle.adapter)" -ne $adapter) {
  Add-HandoffCheckError 'bundle.adapter must match adapter'
}
if ($handoff.live_execution.adapter -and "$($handoff.live_execution.adapter)" -ne $adapter) {
  Add-HandoffCheckError 'live_execution.adapter must match adapter'
}
if ($null -ne $sourceSession -and -not [string]::IsNullOrWhiteSpace("$($sourceSession.adapter)") -and "$($sourceSession.adapter)" -ne $adapter) {
  Add-HandoffCheckError 'source session adapter must match handoff adapter'
}

$sessionCheck = $handoff.session_check
if ($null -eq $sessionCheck) {
  Add-HandoffCheckError 'session_check is required'
} else {
  if ("$($sessionCheck.name)" -ne 'native live evidence session checker') {
    Add-HandoffCheckError 'session_check.name must be native live evidence session checker'
  }
  if ([bool]$sessionCheck.executes_live_io) {
    Add-HandoffCheckError 'session_check.executes_live_io must be false'
  }
  if ($status -eq 'ready' -and [int]$sessionCheck.exit_code -ne 0) {
    Add-HandoffCheckError 'ready handoff requires session_check exit_code=0'
  }
  if ((Get-HandoffArgValue $sessionCheck '-File') -ne 'scripts\check-native-live-evidence-session.ps1') {
    Add-HandoffCheckError 'session_check -File must be scripts\check-native-live-evidence-session.ps1'
  }
  Test-HandoffPathArg $sessionCheck '-SessionSummaryPath' $sourceSessionPath $RootDir 'native live evidence session checker'
  Test-HandoffPathArg $sessionCheck '-RootDir' $RootDir $RootDir 'native live evidence session checker'
  if (-not (Test-HandoffArg $sessionCheck '-RequireNoLiveExecution')) {
    Add-HandoffCheckError 'session_check must include -RequireNoLiveExecution'
  }
  if (-not (Test-HandoffArg $sessionCheck '-RequireReady')) {
    Add-HandoffCheckError 'session_check must include -RequireReady'
  }
  if (Test-HandoffArg $sessionCheck '-AllowLiveExecution') {
    Add-HandoffCheckError 'session_check must not include -AllowLiveExecution'
  }
  if (Test-HandoffArg $sessionCheck '-ConfirmInterfaceName') {
    Add-HandoffCheckError 'session_check must not include -ConfirmInterfaceName'
  }
  if ($policyRequiresPcapArtifact -and -not (Test-HandoffArg $sessionCheck '-RequirePcapArtifactChecks')) {
    Add-HandoffCheckError 'pcap artifact policy requires session_check -RequirePcapArtifactChecks'
  }
  if ($policyRequiresTShark -and -not (Test-HandoffArg $sessionCheck '-RequirePcapTSharkChecks')) {
    Add-HandoffCheckError 'TShark policy requires session_check -RequirePcapTSharkChecks'
  }
  Test-HandoffDangerousArgs $sessionCheck 'native live evidence session checker'
  $sessionCheckStdout = Test-HandoffLoggedFile $sessionCheck 'stdout' $true
  Test-HandoffLoggedFile $sessionCheck 'stderr' $true | Out-Null
  if ($status -eq 'ready') {
    if ([string]::IsNullOrWhiteSpace($sessionCheckStdout) -or -not (Test-Path -LiteralPath $sessionCheckStdout)) {
      Add-HandoffCheckError 'session checker stdout file is required for PASS token check'
    } elseif (-not (Select-String -LiteralPath $sessionCheckStdout -Pattern 'session_check=PASS' -SimpleMatch -Quiet)) {
      Add-HandoffCheckError 'session checker stdout must contain session_check=PASS'
    }
  }
}

$artifactPaths = @{}
foreach ($label in @('source_session_summary', 'session_check_stdout', 'session_check_stderr', 'handoff_commands_text')) {
  $artifact = Get-HandoffArtifact $artifacts $label
  $artifactPaths[$label] = Test-HandoffArtifact $artifact ($status -eq 'ready' -or $label -ne 'handoff_commands_text')
}

if ($status -eq 'ready') {
  if ($commands.Count -ne 2) {
    Add-HandoffCheckError 'ready handoff must contain exactly two commands'
  }
  $liveCommand = if ($commands.Count -gt 0) { $commands[0] } else { $null }
  $checkCommand = if ($commands.Count -gt 1) { $commands[1] } else { $null }
  $selectedInterface = "$($handoff.source_session.selected_interface)"

  if ($null -eq $liveCommand) {
    Add-HandoffCheckError 'native guarded live execution command is missing'
  } else {
    if ("$($liveCommand.name)" -ne 'native guarded live execution') {
      Add-HandoffCheckError 'first command must be native guarded live execution'
    }
    if (-not [bool]$liveCommand.may_open_nic_when_run) {
      Add-HandoffCheckError 'live execution command must be marked may_open_nic_when_run=true'
    }
    if ([bool]$liveCommand.executes_now) {
      Add-HandoffCheckError 'live execution command executes_now must be false'
    }
    if ((Get-HandoffArgValue $liveCommand '-File') -ne 'scripts\run-native-live-evidence-bundle.ps1') {
      Add-HandoffCheckError 'live execution command -File must be scripts\run-native-live-evidence-bundle.ps1'
    }
    Test-HandoffPathArg $liveCommand '-BundleSummaryPath' $bundlePath $RootDir 'native guarded live execution'
    Test-HandoffPathArg $liveCommand '-OutDir' "$($handoff.live_execution.out_dir)" $RootDir 'native guarded live execution'
    if (-not (Test-HandoffArg $liveCommand '-RequireReady')) {
      Add-HandoffCheckError 'live execution command must include -RequireReady'
    }
    if (-not (Test-HandoffArg $liveCommand '-AllowLiveExecution')) {
      Add-HandoffCheckError 'live execution command must include -AllowLiveExecution'
    }
    if ((Get-HandoffArgValue $liveCommand '-ConfirmInterfaceName') -ne $selectedInterface) {
      Add-HandoffCheckError 'live execution command -ConfirmInterfaceName must match selected interface'
    }
    if ($policyRequiresPcapArtifact -and -not (Test-HandoffArg $liveCommand '-RequirePcapArtifactChecks')) {
      Add-HandoffCheckError 'pcap artifact policy requires live execution -RequirePcapArtifactChecks'
    }
    if ($policyRequiresTShark -and -not (Test-HandoffArg $liveCommand '-RequirePcapTSharkChecks')) {
      Add-HandoffCheckError 'TShark policy requires live execution -RequirePcapTSharkChecks'
    }
    Test-HandoffDangerousArgs $liveCommand 'native guarded live execution'
  }

  if ($null -eq $checkCommand) {
    Add-HandoffCheckError 'native live execution guarded summary checker command is missing'
  } else {
    if ("$($checkCommand.name)" -ne 'native live execution guarded summary checker') {
      Add-HandoffCheckError 'second command must be native live execution guarded summary checker'
    }
    if ([bool]$checkCommand.may_open_nic_when_run) {
      Add-HandoffCheckError 'guarded summary checker command must be marked may_open_nic_when_run=false'
    }
    if ([bool]$checkCommand.executes_now) {
      Add-HandoffCheckError 'guarded summary checker command executes_now must be false'
    }
    if ((Get-HandoffArgValue $checkCommand '-File') -ne 'scripts\check-native-live-evidence-guarded-run.ps1') {
      Add-HandoffCheckError 'guarded summary checker command -File must be scripts\check-native-live-evidence-guarded-run.ps1'
    }
    Test-HandoffPathArg $checkCommand '-GuardedRunSummaryPath' "$($handoff.live_execution.guarded_run_summary_path)" $RootDir 'native live execution guarded summary checker'
    Test-HandoffPathArg $checkCommand '-RootDir' $RootDir $RootDir 'native live execution guarded summary checker'
    foreach ($requiredArg in @('-RequireLiveExecution', '-RequireReadyBundle', '-RequireExecutedLiveCommands')) {
      if (-not (Test-HandoffArg $checkCommand $requiredArg)) {
        Add-HandoffCheckError "guarded summary checker command must include $requiredArg"
      }
    }
    if (Test-HandoffArg $checkCommand '-AllowLiveExecution') {
      Add-HandoffCheckError 'guarded summary checker command must not include -AllowLiveExecution'
    }
    if (Test-HandoffArg $checkCommand '-ConfirmInterfaceName') {
      Add-HandoffCheckError 'guarded summary checker command must not include -ConfirmInterfaceName'
    }
    if ($policyRequiresPcapArtifact -and -not (Test-HandoffArg $checkCommand '-RequirePcapArtifactChecks')) {
      Add-HandoffCheckError 'pcap artifact policy requires guarded summary checker -RequirePcapArtifactChecks'
    }
    if ($policyRequiresTShark -and -not (Test-HandoffArg $checkCommand '-RequirePcapTSharkChecks')) {
      Add-HandoffCheckError 'TShark policy requires guarded summary checker -RequirePcapTSharkChecks'
    }
    Test-HandoffDangerousArgs $checkCommand 'native live execution guarded summary checker'
  }

  $commandsTextPath = $artifactPaths['handoff_commands_text']
  if ([string]::IsNullOrWhiteSpace($commandsTextPath) -or -not (Test-Path -LiteralPath $commandsTextPath)) {
    Add-HandoffCheckError 'handoff commands text is required for ready handoff'
  } else {
    $commandLines = @(Get-Content -LiteralPath $commandsTextPath | Where-Object {
        $line = "$_".Trim()
        $line -ne '' -and -not $line.StartsWith('#')
      })
    if ($commandLines.Count -ne 2) {
      Add-HandoffCheckError 'handoff commands text must contain exactly two non-comment command lines'
    } elseif ($commands.Count -lt 2) {
      Add-HandoffCheckError 'handoff command records are required before comparing commands text'
    } else {
      if ($commandLines[0] -ne "$($commands[0].command_line)") {
        Add-HandoffCheckError 'first command text line must match command record'
      }
      if ($commandLines[1] -ne "$($commands[1].command_line)") {
        Add-HandoffCheckError 'second command text line must match command record'
      }
    }
  }
} else {
  if ($commands.Count -ne 0) {
    Add-HandoffCheckError 'failed handoff must not contain planned commands'
  }
}

if ($script:Errors.Count -ne 0) {
  Write-Output 'handoff_check=FAIL'
  foreach ($errorMessage in $script:Errors) {
    Write-Output "error=$errorMessage"
  }
  exit 1
}

Write-Output 'handoff_check=PASS'
Write-Output "handoff_status=$($handoff.status)"
Write-Output "handoff_adapter=$adapter"
Write-Output "handoff_executes_live_io=$($handoff.executes_live_io)"
Write-Output "planned_command_count=$($commands.Count)"
Write-Output "source_session_status=$($handoff.source_session.status)"
Write-Output "bundle_status=$($handoff.bundle.status)"
