param(
  [Parameter(Mandatory = $true)]
  [string]$GuardedRunSummaryPath,

  [string]$RootDir = '',
  [switch]$AllowRefused,
  [switch]$AllowFailed,
  [switch]$RequireNoLiveExecution,
  [switch]$RequireLiveExecution,
  [switch]$RequireReadyBundle,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks,
  [switch]$RequireExecutedLiveCommands
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-GuardedRunCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-GuardedRunEvidencePath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-GuardedRunFileHash([string]$Path) {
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

function Get-GuardedRunFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-GuardedRunJson([string]$Path, [string]$Label) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    Add-GuardedRunCheckError "$Label path is required"
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-GuardedRunCheckError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Require-GuardedRunString([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-GuardedRunCheckError "$Field is required"
  }
}

function Get-GuardedRunCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-GuardedRunArg([object]$Command, [string]$Arg) {
  return @((Get-GuardedRunCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-GuardedRunArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-GuardedRunCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-GuardedRunLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-GuardedRunEvidencePath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-GuardedRunCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-GuardedRunCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return
  }
  if ([int64]$Command.$bytesField -ne (Get-GuardedRunFileBytes $path)) {
    Add-GuardedRunCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-GuardedRunFileHash $path)) {
    Add-GuardedRunCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
}

function Test-GuardedRunCommandRecord(
  [object]$Command,
  [string]$ExpectedName,
  [bool]$ExpectedMayOpenNic,
  [bool]$RequireExecuted,
  [bool]$RequireSuccess,
  [bool]$RequireNotExecuted
) {
  if ($null -eq $Command) {
    Add-GuardedRunCheckError "command '$ExpectedName' is missing"
    return
  }
  if ("$($Command.name)" -ne $ExpectedName) {
    Add-GuardedRunCheckError "command name must be '$ExpectedName', got '$($Command.name)'"
  }
  if ([bool]$Command.may_open_nic_when_run -ne $ExpectedMayOpenNic) {
    Add-GuardedRunCheckError "command '$ExpectedName' may_open_nic_when_run mismatch"
  }
  if ($RequireExecuted -and -not [bool]$Command.executed) {
    Add-GuardedRunCheckError "command '$ExpectedName' must be executed"
  }
  if ($RequireNotExecuted -and [bool]$Command.executed) {
    Add-GuardedRunCheckError "command '$ExpectedName' must not be executed"
  }
  if ($RequireSuccess -and [int]$Command.exit_code -ne 0) {
    Add-GuardedRunCheckError "command '$ExpectedName' exit_code must be 0"
  }
  if ([bool]$Command.executed) {
    Test-GuardedRunLoggedFile $Command 'stdout' $true
    Test-GuardedRunLoggedFile $Command 'stderr' $true
  } else {
    if (-not [string]::IsNullOrWhiteSpace("$($Command.stdout_path)") -or [int64]$Command.stdout_bytes -ne 0) {
      Add-GuardedRunCheckError "command '$ExpectedName' stdout must be empty when not executed"
    }
    if (-not [string]::IsNullOrWhiteSpace("$($Command.stderr_path)") -or [int64]$Command.stderr_bytes -ne 0) {
      Add-GuardedRunCheckError "command '$ExpectedName' stderr must be empty when not executed"
    }
  }
}

if ($RequireNoLiveExecution -and $RequireLiveExecution) {
  throw '-RequireNoLiveExecution and -RequireLiveExecution are mutually exclusive'
}

if (-not (Test-Path -LiteralPath $GuardedRunSummaryPath)) {
  throw "Guarded run summary not found: $GuardedRunSummaryPath"
}

$resolvedSummaryPath = (Resolve-Path -LiteralPath $GuardedRunSummaryPath).ProviderPath
$summary = Get-Content -Raw -LiteralPath $resolvedSummaryPath | ConvertFrom-Json

if ($RootDir -eq '') {
  if ($summary.root_dir -and "$($summary.root_dir)" -ne '') {
    $RootDir = "$($summary.root_dir)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$commands = @($summary.commands)
$bundleCheck = $summary.bundle_check

if ($summary.schema -ne 'lockwire.native-live-evidence-guarded-run.v1') {
  Add-GuardedRunCheckError 'schema must be lockwire.native-live-evidence-guarded-run.v1'
}
if ("$($summary.status)" -notin @('passed', 'refused', 'failed')) {
  Add-GuardedRunCheckError 'status must be passed, refused, or failed'
}
if ("$($summary.mode)" -notin @('dry-run', 'refused', 'live-execution')) {
  Add-GuardedRunCheckError 'mode must be dry-run, refused, or live-execution'
}
if ("$($summary.status)" -eq 'refused' -and -not $AllowRefused) {
  Add-GuardedRunCheckError 'status=refused requires -AllowRefused'
}
if ("$($summary.status)" -eq 'failed' -and -not $AllowFailed) {
  Add-GuardedRunCheckError 'status=failed requires -AllowFailed'
}
if ([bool]$summary.executes_live_io -ne [bool]$summary.live_execution_permitted) {
  Add-GuardedRunCheckError 'executes_live_io must match live_execution_permitted'
}
if ($RequireNoLiveExecution -and [bool]$summary.executes_live_io) {
  Add-GuardedRunCheckError '-RequireNoLiveExecution requires executes_live_io=false'
}
if ($RequireLiveExecution -and -not [bool]$summary.executes_live_io) {
  Add-GuardedRunCheckError '-RequireLiveExecution requires executes_live_io=true'
}
if ("$($summary.mode)" -eq 'refused') {
  if ("$($summary.status)" -ne 'refused') {
    Add-GuardedRunCheckError 'mode=refused requires status=refused'
  }
  if (-not [bool]$summary.allow_live_execution) {
    Add-GuardedRunCheckError 'mode=refused requires allow_live_execution=true'
  }
  if (@($summary.refusal_reasons).Count -lt 1) {
    Add-GuardedRunCheckError 'mode=refused requires at least one refusal reason'
  }
}
if ("$($summary.mode)" -eq 'dry-run' -and [bool]$summary.allow_live_execution) {
  Add-GuardedRunCheckError 'mode=dry-run requires allow_live_execution=false'
}
if ("$($summary.mode)" -eq 'live-execution') {
  if (-not [bool]$summary.allow_live_execution -or -not [bool]$summary.live_execution_permitted) {
    Add-GuardedRunCheckError 'mode=live-execution requires allow_live_execution=true and live_execution_permitted=true'
  }
}

Require-GuardedRunString $summary.summary_path 'summary_path'
Require-GuardedRunString $summary.bundle_summary_path 'bundle_summary_path'
Require-GuardedRunString $summary.bundle_summary_sha256 'bundle_summary_sha256'
Require-GuardedRunString $summary.bundle_status 'bundle_status'
Require-GuardedRunString $summary.bundle_pipeline_status 'bundle_pipeline_status'
Require-GuardedRunString $summary.adapter 'adapter'
Require-GuardedRunString $summary.selected_interface 'selected_interface'
Require-GuardedRunString $summary.plan_path 'plan_path'
Require-GuardedRunString $summary.plan_status 'plan_status'
Require-GuardedRunString $summary.live_manifest_path 'live_manifest_path'

$bundleSummaryPath = Resolve-GuardedRunEvidencePath "$($summary.bundle_summary_path)" $RootDir
$bundle = Read-GuardedRunJson $bundleSummaryPath 'bundle summary'
if ($null -ne $bundle) {
  if ((Get-GuardedRunFileHash $bundleSummaryPath) -ne "$($summary.bundle_summary_sha256)") {
    Add-GuardedRunCheckError 'bundle_summary_sha256 mismatch'
  }
  if ($bundle.schema -ne 'lockwire.native-live-evidence-bundle.v1') {
    Add-GuardedRunCheckError 'bundle schema must be lockwire.native-live-evidence-bundle.v1'
  }
  if ("$($bundle.status)" -ne "$($summary.bundle_status)") {
    Add-GuardedRunCheckError 'bundle_status must match bundle.status'
  }
  if ("$($bundle.pipeline_status)" -ne "$($summary.bundle_pipeline_status)") {
    Add-GuardedRunCheckError 'bundle_pipeline_status must match bundle.pipeline_status'
  }
  if ([bool]$bundle.ready_to_execute_live_plan -ne [bool]$summary.bundle_ready_to_execute_live_plan) {
    Add-GuardedRunCheckError 'bundle_ready_to_execute_live_plan must match bundle'
  }
  if ("$($bundle.selected_interface)" -ne "$($summary.selected_interface)") {
    Add-GuardedRunCheckError 'selected_interface must match bundle'
  }
  if ("$($bundle.adapter)" -ne "$($summary.adapter)") {
    Add-GuardedRunCheckError 'adapter must match bundle'
  }
  if ([bool]$bundle.selected_interface_known -ne [bool]$summary.selected_interface_known) {
    Add-GuardedRunCheckError 'selected_interface_known must match bundle'
  }
  if ($RequireReadyBundle) {
    if ("$($bundle.status)" -ne 'ready') {
      Add-GuardedRunCheckError '-RequireReadyBundle requires bundle status=ready'
    }
    if (-not [bool]$bundle.ready_to_execute_live_plan) {
      Add-GuardedRunCheckError '-RequireReadyBundle requires ready_to_execute_live_plan=true'
    }
    if (-not [bool]$bundle.selected_interface_known) {
      Add-GuardedRunCheckError '-RequireReadyBundle requires selected_interface_known=true'
    }
  }
  if ($RequirePcapArtifactChecks -and -not [bool]$bundle.policy.require_pcap_artifact_checks) {
    Add-GuardedRunCheckError '-RequirePcapArtifactChecks requires bundle policy'
  }
  if ($RequirePcapTSharkChecks -and -not [bool]$bundle.policy.require_pcap_tshark_checks) {
    Add-GuardedRunCheckError '-RequirePcapTSharkChecks requires bundle policy'
  }
}

if ($RequirePcapArtifactChecks -and -not [bool]$summary.policy.require_pcap_artifact_checks) {
  Add-GuardedRunCheckError '-RequirePcapArtifactChecks requires summary policy'
}
if ($RequirePcapTSharkChecks -and -not [bool]$summary.policy.require_pcap_tshark_checks) {
  Add-GuardedRunCheckError '-RequirePcapTSharkChecks requires summary policy'
}

Test-GuardedRunCommandRecord $bundleCheck 'native live evidence bundle checker' $false $true ("$($summary.status)" -ne 'failed') $false
if ($null -ne $bundleCheck) {
  if (-not (Test-GuardedRunArg $bundleCheck '-File')) {
    Add-GuardedRunCheckError 'bundle checker args must include -File'
  } elseif ((Get-GuardedRunArgValue $bundleCheck '-File') -ne 'scripts\check-native-live-evidence-bundle.ps1') {
    Add-GuardedRunCheckError 'bundle checker -File must be scripts\check-native-live-evidence-bundle.ps1'
  }
  if ((Get-GuardedRunArgValue $bundleCheck '-BundleSummaryPath') -ne "$($summary.bundle_summary_path)") {
    Add-GuardedRunCheckError 'bundle checker -BundleSummaryPath must match summary'
  }
  if ($RequireReadyBundle -and -not (Test-GuardedRunArg $bundleCheck '-RequireReady')) {
    Add-GuardedRunCheckError '-RequireReadyBundle requires bundle checker -RequireReady'
  }
  if ($RequirePcapArtifactChecks -and -not (Test-GuardedRunArg $bundleCheck '-RequirePcapArtifactChecks')) {
    Add-GuardedRunCheckError '-RequirePcapArtifactChecks requires bundle checker flag'
  }
  if ($RequirePcapTSharkChecks -and -not (Test-GuardedRunArg $bundleCheck '-RequirePcapTSharkChecks')) {
    Add-GuardedRunCheckError '-RequirePcapTSharkChecks requires bundle checker flag'
  }
}

if ([int]$summary.planned_command_count -ne $commands.Count) {
  Add-GuardedRunCheckError 'planned_command_count must match commands length'
}
if ($commands.Count -ne 2) {
  Add-GuardedRunCheckError 'commands must contain exactly live runner and live manifest checker records'
} else {
  $requireLiveExecuted = $RequireExecutedLiveCommands -or $RequireLiveExecution -or "$($summary.mode)" -eq 'live-execution'
  $requireNoLiveExecuted = -not $requireLiveExecuted
  $requireLiveSuccess = $requireLiveExecuted -and -not $AllowFailed
  Test-GuardedRunCommandRecord $commands[0] 'native live preflight' $true $requireLiveExecuted $requireLiveSuccess $requireNoLiveExecuted
  Test-GuardedRunCommandRecord $commands[1] 'native live manifest checker' $false $requireLiveExecuted $requireLiveSuccess $requireNoLiveExecuted
}

if ($script:Errors.Count -ne 0) {
  Write-Output 'guarded_run_check=FAIL'
  foreach ($errorMessage in $script:Errors) {
    Write-Output "error=$errorMessage"
  }
  exit 1
}

Write-Output 'guarded_run_check=PASS'
Write-Output "guarded_run_status=$($summary.status)"
Write-Output "guarded_run_mode=$($summary.mode)"
Write-Output "guarded_run_executes_live_io=$($summary.executes_live_io)"
Write-Output "bundle_status=$($summary.bundle_status)"
Write-Output "planned_command_count=$($summary.planned_command_count)"
