param(
  [Parameter(Mandatory = $true)]
  [string]$SessionSummaryPath,

  [string]$RootDir = '',
  [switch]$AllowFailedPipeline,
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-SessionCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-SessionEvidencePath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-SessionEvidenceHash([string]$Path) {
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

function Get-SessionEvidenceBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-SessionJson([string]$Path, [string]$Label) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    Add-SessionCheckError "$Label path is required"
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-SessionCheckError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Require-SessionString([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-SessionCheckError "$Field is required"
  }
}

function Get-SessionCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-SessionArg([object]$Command, [string]$Arg) {
  return @((Get-SessionCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-SessionArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-SessionCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-SessionLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-SessionEvidencePath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-SessionCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-SessionCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return
  }
  if ([int64]$Command.$bytesField -ne (Get-SessionEvidenceBytes $path)) {
    Add-SessionCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-SessionEvidenceHash $path)) {
    Add-SessionCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
}

function Test-SessionCommandRecord(
  [object]$Command,
  [string]$ExpectedName,
  [string]$ExpectedFile,
  [bool]$RequireSuccess
) {
  if ($null -eq $Command) {
    Add-SessionCheckError "command '$ExpectedName' is missing"
    return
  }
  if ("$($Command.name)" -ne $ExpectedName) {
    Add-SessionCheckError "command name must be '$ExpectedName', got '$($Command.name)'"
  }
  if ([bool]$Command.executes_live_io) {
    Add-SessionCheckError "command '$ExpectedName' executes_live_io must be false"
  }
  if ($RequireSuccess -and [int]$Command.exit_code -ne 0) {
    Add-SessionCheckError "command '$ExpectedName' exit_code must be 0"
  }
  if (-not (Test-SessionArg $Command '-File')) {
    Add-SessionCheckError "command '$ExpectedName' args must include -File"
  } elseif ((Get-SessionArgValue $Command '-File') -ne $ExpectedFile) {
    Add-SessionCheckError "command '$ExpectedName' -File must be $ExpectedFile"
  }
  if (Test-SessionArg $Command '-AllowLiveExecution') {
    Add-SessionCheckError "command '$ExpectedName' must not include -AllowLiveExecution"
  }
  if (Test-SessionArg $Command '-ConfirmInterfaceName') {
    Add-SessionCheckError "command '$ExpectedName' must not include -ConfirmInterfaceName"
  }
  Test-SessionLoggedFile $Command 'stdout' $true
  Test-SessionLoggedFile $Command 'stderr' $true
}

function Get-SessionArtifact([object[]]$Artifacts, [string]$Label) {
  $matches = @($Artifacts | Where-Object { "$($_.label)" -eq $Label })
  if ($matches.Count -eq 0) {
    Add-SessionCheckError "artifact '$Label' is missing"
    return $null
  }
  if ($matches.Count -gt 1) {
    Add-SessionCheckError "artifact '$Label' appears more than once"
  }
  return $matches[0]
}

function Test-SessionArtifact([object]$Artifact, [bool]$Required) {
  if ($null -eq $Artifact) {
    return ''
  }
  $label = "$($Artifact.label)"
  $path = Resolve-SessionEvidencePath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-SessionCheckError "artifact '$label' path is required"
    return ''
  }
  if ($Required -and -not [bool]$Artifact.present) {
    Add-SessionCheckError "artifact '$label' must be marked present"
  }
  if (-not [bool]$Artifact.present) {
    return $path
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-SessionCheckError "artifact '$label' file not found: $path"
    return $path
  }
  if ([int64]$Artifact.bytes -ne (Get-SessionEvidenceBytes $path)) {
    Add-SessionCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-SessionEvidenceHash $path)) {
    Add-SessionCheckError "artifact '$label' sha256 mismatch"
  }
  return $path
}

if (-not (Test-Path -LiteralPath $SessionSummaryPath)) {
  throw "Session summary not found: $SessionSummaryPath"
}

$resolvedSummaryPath = (Resolve-Path -LiteralPath $SessionSummaryPath).ProviderPath
$session = Get-Content -Raw -LiteralPath $resolvedSummaryPath | ConvertFrom-Json

if ($RootDir -eq '') {
  if ($session.workspace_root -and "$($session.workspace_root)" -ne '') {
    $RootDir = "$($session.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$commands = @($session.commands)
$artifacts = @($session.artifacts)
$pipelinePassed = "$($session.pipeline_status)" -eq 'passed'
$adapter = "$($session.adapter)"

if ($session.schema -ne 'lockwire.native-live-evidence-session.v1') {
  Add-SessionCheckError 'schema must be lockwire.native-live-evidence-session.v1'
}
if ($adapter -notin @('npcap', 'raw-socket')) {
  Add-SessionCheckError 'adapter must be npcap or raw-socket'
}
if ("$($session.status)" -notin @('needs-interface', 'ready', 'ready-unlisted-interface', 'failed')) {
  Add-SessionCheckError 'status must be needs-interface, ready, ready-unlisted-interface, or failed'
}
if ("$($session.pipeline_status)" -notin @('passed', 'failed')) {
  Add-SessionCheckError 'pipeline_status must be passed or failed'
}
if ([bool]$session.executes_live_io) {
  Add-SessionCheckError 'executes_live_io must be false'
}
if ($RequireNoLiveExecution -and [bool]$session.executes_live_io) {
  Add-SessionCheckError '-RequireNoLiveExecution requires executes_live_io=false'
}
if (-not $pipelinePassed -and -not $AllowFailedPipeline) {
  Add-SessionCheckError 'pipeline_status must be passed unless -AllowFailedPipeline is supplied'
}
if ($pipelinePassed -and "$($session.status)" -eq 'failed') {
  Add-SessionCheckError 'passed pipeline must not have status=failed'
}
if ("$($session.status)" -eq 'ready-unlisted-interface' -and -not $AllowUnlistedInterface) {
  Add-SessionCheckError 'ready-unlisted-interface requires -AllowUnlistedInterface'
}
if ($RequireReady -and "$($session.status)" -ne 'ready') {
  Add-SessionCheckError '-RequireReady requires status=ready'
}
if ("$($session.status)" -eq 'ready' -and -not [bool]$session.selected_interface_known) {
  Add-SessionCheckError 'ready session must have selected_interface_known=true'
}
if ($RequireReady -and -not [bool]$session.ready_to_execute_live_plan) {
  Add-SessionCheckError '-RequireReady requires ready_to_execute_live_plan=true'
}
$minInterfaceCount = if ($adapter -eq 'raw-socket') {
  if ($null -ne $session.policy.min_raw_socket_interface_count) { [int]$session.policy.min_raw_socket_interface_count } else { 0 }
} else {
  if ($null -ne $session.policy.min_npcap_interface_count) { [int]$session.policy.min_npcap_interface_count } else { 1 }
}
if ([int]$session.candidate_interface_count -lt $minInterfaceCount) {
  Add-SessionCheckError "candidate_interface_count is below adapter policy minimum $minInterfaceCount"
}
if ($RequirePcapArtifactChecks -and -not [bool]$session.policy.require_pcap_artifact_checks) {
  Add-SessionCheckError '-RequirePcapArtifactChecks requires policy.require_pcap_artifact_checks=true'
}
if ($RequirePcapTSharkChecks -and -not [bool]$session.policy.require_pcap_tshark_checks) {
  Add-SessionCheckError '-RequirePcapTSharkChecks requires policy.require_pcap_tshark_checks=true'
}

Require-SessionString $session.summary_path 'summary_path'
Require-SessionString $session.workspace_root 'workspace_root'
Require-SessionString $session.out_dir 'out_dir'
Require-SessionString $session.mode 'mode'
Require-SessionString $session.bundle.summary_path 'bundle.summary_path'
Require-SessionString $session.guarded_run.summary_path 'guarded_run.summary_path'

$requiredArtifactLabels = @(
  'bundle_summary',
  'guarded_run_summary',
  'session_bundle_stdout',
  'session_bundle_stderr',
  'session_bundle_check_stdout',
  'session_bundle_check_stderr',
  'session_guarded_run_stdout',
  'session_guarded_run_stderr',
  'session_guarded_check_stdout',
  'session_guarded_check_stderr'
)

$artifactPaths = @{}
foreach ($label in $requiredArtifactLabels) {
  $artifact = Get-SessionArtifact $artifacts $label
  $artifactPaths[$label] = Test-SessionArtifact $artifact $pipelinePassed
}

if ($pipelinePassed) {
  if ($commands.Count -ne 4) {
    Add-SessionCheckError 'passed session must contain exactly four command records'
  }
  $bundleCommand = if ($commands.Count -gt 0) { $commands[0] } else { $null }
  $bundleCheckCommand = if ($commands.Count -gt 1) { $commands[1] } else { $null }
  $guardedRunCommand = if ($commands.Count -gt 2) { $commands[2] } else { $null }
  $guardedCheckCommand = if ($commands.Count -gt 3) { $commands[3] } else { $null }
  Test-SessionCommandRecord $bundleCommand 'native live evidence bundle' 'scripts\native-live-evidence-bundle.ps1' $true
  Test-SessionCommandRecord $bundleCheckCommand 'native live evidence bundle checker' 'scripts\check-native-live-evidence-bundle.ps1' $true
  Test-SessionCommandRecord $guardedRunCommand 'native guarded live evidence dry-run' 'scripts\run-native-live-evidence-bundle.ps1' $true
  Test-SessionCommandRecord $guardedCheckCommand 'native guarded live evidence checker' 'scripts\check-native-live-evidence-guarded-run.ps1' $true

  if ((Get-SessionArgValue $bundleCommand '-Adapter') -ne $adapter) {
    Add-SessionCheckError 'bundle command -Adapter must match session adapter'
  }

  if ($RequireReady) {
    if (-not (Test-SessionArg $bundleCommand '-RequireReady')) {
      Add-SessionCheckError '-RequireReady requires session bundle command -RequireReady'
    }
    if (-not (Test-SessionArg $bundleCheckCommand '-RequireReady')) {
      Add-SessionCheckError '-RequireReady requires session bundle checker -RequireReady'
    }
    if (-not (Test-SessionArg $guardedRunCommand '-RequireReady')) {
      Add-SessionCheckError '-RequireReady requires guarded run -RequireReady'
    }
    if (-not (Test-SessionArg $guardedCheckCommand '-RequireReadyBundle')) {
      Add-SessionCheckError '-RequireReady requires guarded checker -RequireReadyBundle'
    }
  }
  if (-not (Test-SessionArg $guardedCheckCommand '-RequireNoLiveExecution')) {
    Add-SessionCheckError 'guarded checker command must include -RequireNoLiveExecution'
  }
  if ($RequirePcapArtifactChecks) {
    foreach ($command in @($bundleCheckCommand, $guardedRunCommand, $guardedCheckCommand)) {
      if (-not (Test-SessionArg $command '-RequirePcapArtifactChecks')) {
        Add-SessionCheckError "command '$($command.name)' must include -RequirePcapArtifactChecks"
      }
    }
  }
  if ($RequirePcapTSharkChecks) {
    foreach ($command in @($bundleCheckCommand, $guardedRunCommand, $guardedCheckCommand)) {
      if (-not (Test-SessionArg $command '-RequirePcapTSharkChecks')) {
        Add-SessionCheckError "command '$($command.name)' must include -RequirePcapTSharkChecks"
      }
    }
  }

  if ($null -ne $bundleCheckCommand) {
    $bundleCheckStdout = Resolve-SessionEvidencePath "$($bundleCheckCommand.stdout_path)" $RootDir
    if ([string]::IsNullOrWhiteSpace($bundleCheckStdout) -or -not (Test-Path -LiteralPath $bundleCheckStdout)) {
      Add-SessionCheckError 'bundle checker stdout file is required for PASS token check'
    } elseif (-not (Select-String -LiteralPath $bundleCheckStdout -Pattern 'bundle_check=PASS' -SimpleMatch -Quiet)) {
      Add-SessionCheckError 'bundle checker stdout must contain bundle_check=PASS'
    }
  }
  if ($null -ne $guardedCheckCommand) {
    $guardedCheckStdout = Resolve-SessionEvidencePath "$($guardedCheckCommand.stdout_path)" $RootDir
    if ([string]::IsNullOrWhiteSpace($guardedCheckStdout) -or -not (Test-Path -LiteralPath $guardedCheckStdout)) {
      Add-SessionCheckError 'guarded checker stdout file is required for PASS token check'
    } elseif (-not (Select-String -LiteralPath $guardedCheckStdout -Pattern 'guarded_run_check=PASS' -SimpleMatch -Quiet)) {
      Add-SessionCheckError 'guarded checker stdout must contain guarded_run_check=PASS'
    }
  }
}

$bundleSummaryPath = Resolve-SessionEvidencePath "$($session.bundle.summary_path)" $RootDir
$bundle = Read-SessionJson $bundleSummaryPath 'bundle summary'
if ($null -ne $bundle) {
  if ($bundle.schema -ne 'lockwire.native-live-evidence-bundle.v1') {
    Add-SessionCheckError 'bundle schema must be lockwire.native-live-evidence-bundle.v1'
  }
  if ("$($bundle.status)" -ne "$($session.bundle.status)" -or "$($bundle.status)" -ne "$($session.status)") {
    Add-SessionCheckError 'session status must match bundle.status'
  }
  if ("$($bundle.pipeline_status)" -ne "$($session.bundle.pipeline_status)") {
    Add-SessionCheckError 'bundle.pipeline_status must match bundle summary'
  }
  if ([bool]$bundle.executes_live_io -or [bool]$session.bundle.executes_live_io) {
    Add-SessionCheckError 'bundle executes_live_io must be false'
  }
  if ("$($bundle.adapter)" -ne $adapter) {
    Add-SessionCheckError 'bundle adapter must match session adapter'
  }
  if ([bool]$bundle.ready_to_execute_live_plan -ne [bool]$session.ready_to_execute_live_plan) {
    Add-SessionCheckError 'ready_to_execute_live_plan must match bundle'
  }
  if ([bool]$bundle.selected_interface_known -ne [bool]$session.selected_interface_known) {
    Add-SessionCheckError 'selected_interface_known must match bundle'
  }
  if ([int]$bundle.candidate_interface_count -ne [int]$session.candidate_interface_count) {
    Add-SessionCheckError 'candidate_interface_count must match bundle'
  }
}

$guardedSummaryPath = Resolve-SessionEvidencePath "$($session.guarded_run.summary_path)" $RootDir
$guarded = Read-SessionJson $guardedSummaryPath 'guarded run summary'
if ($null -ne $guarded) {
  if ($guarded.schema -ne 'lockwire.native-live-evidence-guarded-run.v1') {
    Add-SessionCheckError 'guarded run schema must be lockwire.native-live-evidence-guarded-run.v1'
  }
  if ("$($guarded.status)" -ne "$($session.guarded_run.status)") {
    Add-SessionCheckError 'guarded_run.status must match guarded summary'
  }
  if ("$($guarded.mode)" -ne "$($session.guarded_run.mode)") {
    Add-SessionCheckError 'guarded_run.mode must match guarded summary'
  }
  if ([bool]$guarded.executes_live_io -or [bool]$session.guarded_run.executes_live_io) {
    Add-SessionCheckError 'guarded run executes_live_io must be false'
  }
  if ("$($guarded.mode)" -ne 'dry-run') {
    Add-SessionCheckError 'session guarded run must remain dry-run'
  }
  if ([int]$guarded.planned_command_count -ne [int]$session.guarded_run.planned_command_count) {
    Add-SessionCheckError 'guarded_run.planned_command_count must match guarded summary'
  }
}

if ($script:Errors.Count -ne 0) {
  Write-Output 'session_check=FAIL'
  foreach ($errorMessage in $script:Errors) {
    Write-Output "error=$errorMessage"
  }
  exit 1
}

Write-Output 'session_check=PASS'
Write-Output "session_status=$($session.status)"
Write-Output "session_pipeline_status=$($session.pipeline_status)"
Write-Output "session_adapter=$($session.adapter)"
Write-Output "session_executes_live_io=$($session.executes_live_io)"
Write-Output "bundle_status=$($session.bundle.status)"
Write-Output "guarded_run_status=$($session.guarded_run.status)"
Write-Output "guarded_run_mode=$($session.guarded_run.mode)"
Write-Output "candidate_interface_count=$($session.candidate_interface_count)"
Write-Output "ready_to_execute_live_plan=$($session.ready_to_execute_live_plan)"
