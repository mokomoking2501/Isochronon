param(
  [Parameter(Mandatory = $true)]
  [string]$BundleSummaryPath,

  [string]$RootDir = '',
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$AllowFailedPipeline,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-BundleCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-BundleEvidencePath([string]$Path) {
  if ($Path -eq '') {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $RootDir $Path
}

function Get-BundleEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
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

function Get-BundleEvidenceBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return 0
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-BundleJson([string]$Path, [string]$Label) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    Add-BundleCheckError "$Label path is required"
    return $null
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-BundleCheckError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Require-BundleString([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-BundleCheckError "$Field is required"
  }
}

function Get-BundleArtifact([object[]]$Artifacts, [string]$Label) {
  $matches = @($Artifacts | Where-Object { "$($_.label)" -eq $Label })
  if ($matches.Count -eq 0) {
    Add-BundleCheckError "artifact '$Label' is missing"
    return $null
  }
  if ($matches.Count -gt 1) {
    Add-BundleCheckError "artifact '$Label' appears more than once"
  }
  return $matches[0]
}

function Test-BundleArtifact([object]$Artifact, [bool]$Required) {
  if ($null -eq $Artifact) {
    return ''
  }
  $label = "$($Artifact.label)"
  $path = Resolve-BundleEvidencePath "$($Artifact.path)"
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-BundleCheckError "artifact '$label' path is required"
    return ''
  }
  if ($Required -and -not [bool]$Artifact.present) {
    Add-BundleCheckError "artifact '$label' must be marked present"
  }
  if (-not [bool]$Artifact.present) {
    return $path
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-BundleCheckError "artifact '$label' file not found: $path"
    return $path
  }
  $actualBytes = Get-BundleEvidenceBytes $path
  if ([int64]$Artifact.bytes -ne $actualBytes) {
    Add-BundleCheckError "artifact '$label' bytes mismatch"
  }
  $actualHash = Get-BundleEvidenceHash $path
  if ("$($Artifact.sha256)" -ne $actualHash) {
    Add-BundleCheckError "artifact '$label' sha256 mismatch"
  }
  return $path
}

function Test-BundleCommandRecord([object]$Command, [string]$ExpectedName, [bool]$RequireSuccess) {
  if ($null -eq $Command) {
    Add-BundleCheckError "command '$ExpectedName' is missing"
    return
  }
  if ("$($Command.name)" -ne $ExpectedName) {
    Add-BundleCheckError "command name must be '$ExpectedName', got '$($Command.name)'"
  }
  if ($RequireSuccess -and [int]$Command.exit_code -ne 0) {
    Add-BundleCheckError "command '$ExpectedName' exit_code must be 0"
  }

  $stdoutPath = Resolve-BundleEvidencePath "$($Command.stdout_path)"
  if ([string]::IsNullOrWhiteSpace($stdoutPath)) {
    Add-BundleCheckError "command '$ExpectedName' stdout path is required"
  } elseif (-not (Test-Path -LiteralPath $stdoutPath)) {
    Add-BundleCheckError "command '$ExpectedName' stdout not found: $stdoutPath"
  } else {
    if ([int64]$Command.stdout_bytes -ne (Get-BundleEvidenceBytes $stdoutPath)) {
      Add-BundleCheckError "command '$ExpectedName' stdout bytes mismatch"
    }
    if ("$($Command.stdout_sha256)" -ne (Get-BundleEvidenceHash $stdoutPath)) {
      Add-BundleCheckError "command '$ExpectedName' stdout sha256 mismatch"
    }
  }

  $stderrPath = Resolve-BundleEvidencePath "$($Command.stderr_path)"
  if ([string]::IsNullOrWhiteSpace($stderrPath)) {
    Add-BundleCheckError "command '$ExpectedName' stderr path is required"
  } elseif (-not (Test-Path -LiteralPath $stderrPath)) {
    Add-BundleCheckError "command '$ExpectedName' stderr not found: $stderrPath"
  } else {
    if ([int64]$Command.stderr_bytes -ne (Get-BundleEvidenceBytes $stderrPath)) {
      Add-BundleCheckError "command '$ExpectedName' stderr bytes mismatch"
    }
    if ("$($Command.stderr_sha256)" -ne (Get-BundleEvidenceHash $stderrPath)) {
      Add-BundleCheckError "command '$ExpectedName' stderr sha256 mismatch"
    }
  }
}

if ($RootDir -eq '') {
  $RootDir = (Get-Location).ProviderPath
}

if (-not (Test-Path -LiteralPath $BundleSummaryPath)) {
  throw "Bundle summary not found: $BundleSummaryPath"
}

$bundle = Get-Content -Raw -LiteralPath $BundleSummaryPath | ConvertFrom-Json
$artifacts = @($bundle.artifacts)
$commands = @($bundle.commands)
$pipelinePassed = "$($bundle.pipeline_status)" -eq 'passed'
$adapter = "$($bundle.adapter)"

if ($bundle.schema -ne 'lockwire.native-live-evidence-bundle.v1') {
  Add-BundleCheckError 'schema must be lockwire.native-live-evidence-bundle.v1'
}
if ($adapter -notin @('npcap', 'raw-socket')) {
  Add-BundleCheckError 'adapter must be npcap or raw-socket'
}
if ("$($bundle.status)" -notin @('needs-interface', 'ready', 'ready-unlisted-interface', 'failed')) {
  Add-BundleCheckError 'status must be needs-interface, ready, ready-unlisted-interface, or failed'
}
if ("$($bundle.pipeline_status)" -notin @('passed', 'failed')) {
  Add-BundleCheckError 'pipeline_status must be passed or failed'
}
if ([bool]$bundle.executes_live_io) {
  Add-BundleCheckError 'executes_live_io must be false'
}
if (-not $pipelinePassed -and -not $AllowFailedPipeline) {
  Add-BundleCheckError 'pipeline_status must be passed unless -AllowFailedPipeline is supplied'
}
if ($pipelinePassed -and "$($bundle.status)" -eq 'failed') {
  Add-BundleCheckError 'passed pipeline must not have status=failed'
}
if ($RequireReady -and "$($bundle.status)" -ne 'ready') {
  Add-BundleCheckError '-RequireReady requires status=ready'
}
if ("$($bundle.status)" -eq 'ready' -and -not [bool]$bundle.selected_interface_known) {
  Add-BundleCheckError 'ready bundle must have selected_interface_known=true'
}
if ("$($bundle.status)" -eq 'ready-unlisted-interface' -and -not $AllowUnlistedInterface) {
  Add-BundleCheckError 'ready-unlisted-interface requires -AllowUnlistedInterface'
}
if ($RequirePcapArtifactChecks -and -not [bool]$bundle.policy.require_pcap_artifact_checks) {
  Add-BundleCheckError '-RequirePcapArtifactChecks requires policy.require_pcap_artifact_checks=true'
}
if ($RequirePcapTSharkChecks -and -not [bool]$bundle.policy.require_pcap_tshark_checks) {
  Add-BundleCheckError '-RequirePcapTSharkChecks requires policy.require_pcap_tshark_checks=true'
}
$minInterfaceCount = if ($adapter -eq 'raw-socket') {
  if ($null -ne $bundle.policy.min_raw_socket_interface_count) { [int]$bundle.policy.min_raw_socket_interface_count } else { 0 }
} else {
  if ($null -ne $bundle.policy.min_npcap_interface_count) { [int]$bundle.policy.min_npcap_interface_count } else { 1 }
}
if ([int]$bundle.candidate_interface_count -lt $minInterfaceCount) {
  Add-BundleCheckError "candidate_interface_count is below adapter policy minimum $minInterfaceCount"
}

$expectedReady = $pipelinePassed -and "$($bundle.status)" -eq 'ready'
if ([bool]$bundle.ready_to_execute_live_plan -ne $expectedReady) {
  Add-BundleCheckError 'ready_to_execute_live_plan does not match pipeline/status'
}

if ($pipelinePassed) {
  if ($commands.Count -ne 3) {
    Add-BundleCheckError 'passed bundle must contain exactly three command records'
  }
  $readinessCommand = if ($commands.Count -gt 0) { $commands[0] } else { $null }
  $planCommand = if ($commands.Count -gt 1) { $commands[1] } else { $null }
  $checkCommand = if ($commands.Count -gt 2) { $commands[2] } else { $null }
  Test-BundleCommandRecord $readinessCommand 'native no-live readiness gate' $true
  Test-BundleCommandRecord $planCommand 'native live evidence plan' $true
  Test-BundleCommandRecord $checkCommand 'native live evidence plan checker' $true
}

$requiredArtifactLabels = @(
  'readiness_summary',
  'readiness_manifest',
  'live_evidence_plan',
  'live_evidence_commands',
  'readiness_gate_stdout',
  'readiness_gate_stderr',
  'live_evidence_plan_stdout',
  'live_evidence_plan_stderr',
  'live_evidence_plan_check_stdout',
  'live_evidence_plan_check_stderr'
)

$artifactPaths = @{}
foreach ($label in $requiredArtifactLabels) {
  $artifact = Get-BundleArtifact $artifacts $label
  $artifactPaths[$label] = Test-BundleArtifact $artifact $pipelinePassed
}

if ($pipelinePassed) {
  $readinessSummary = Read-BundleJson $artifactPaths['readiness_summary'] 'readiness summary'
  if ($null -ne $readinessSummary) {
    if ($readinessSummary.schema -ne 'lockwire.native-readiness-gate.v1') {
      Add-BundleCheckError 'readiness summary schema must be lockwire.native-readiness-gate.v1'
    }
    if ($readinessSummary.status -ne 'passed') {
      Add-BundleCheckError 'readiness summary status must be passed'
    }
  }

  $readinessManifest = Read-BundleJson $artifactPaths['readiness_manifest'] 'readiness manifest'
  if ($null -ne $readinessManifest) {
    if ($readinessManifest.schema -ne 'lockwire.native-live-preflight.v1') {
      Add-BundleCheckError 'readiness manifest schema must be lockwire.native-live-preflight.v1'
    }
    if ($readinessManifest.run_status -ne 'passed') {
      Add-BundleCheckError 'readiness manifest run_status must be passed'
    }
    if ($readinessManifest.live_attempt_permitted) {
      Add-BundleCheckError 'readiness manifest live_attempt_permitted must be false'
    }
  }

  $plan = Read-BundleJson $artifactPaths['live_evidence_plan'] 'live evidence plan'
  if ($null -ne $plan) {
    if ($plan.schema -ne 'lockwire.native-live-evidence-plan.v1') {
      Add-BundleCheckError 'live evidence plan schema must be lockwire.native-live-evidence-plan.v1'
    }
    if ([bool]$plan.executes_live_io) {
      Add-BundleCheckError 'live evidence plan executes_live_io must be false'
    }
    if ("$($plan.adapter)" -ne $adapter) {
      Add-BundleCheckError 'bundle adapter must match plan.adapter'
    }
    if ("$($plan.status)" -ne "$($bundle.live_plan.status)") {
      Add-BundleCheckError 'bundle live_plan.status must match plan.status'
    }
    if ("$($plan.status)" -ne "$($bundle.status)") {
      Add-BundleCheckError 'bundle status must match plan.status for passed bundles'
    }
    if (@($plan.candidate_interfaces).Count -ne [int]$bundle.candidate_interface_count) {
      Add-BundleCheckError 'candidate_interface_count must match plan candidate_interfaces'
    }
    if ([bool]$plan.selected_interface_known -ne [bool]$bundle.selected_interface_known) {
      Add-BundleCheckError 'selected_interface_known must match plan'
    }
  }

  $planCheckStdout = $artifactPaths['live_evidence_plan_check_stdout']
  if ([string]::IsNullOrWhiteSpace($planCheckStdout)) {
    Add-BundleCheckError 'plan checker stdout path is required'
  } elseif (-not (Select-String -LiteralPath $planCheckStdout -Pattern 'plan_check=PASS' -SimpleMatch -Quiet)) {
    Add-BundleCheckError 'plan checker stdout must contain plan_check=PASS'
  }
}

Require-BundleString $bundle.summary_path 'summary_path'
Require-BundleString $bundle.out_dir 'out_dir'

if ($script:Errors.Count -ne 0) {
  Write-Output 'bundle_check=FAIL'
  foreach ($errorMessage in $script:Errors) {
    Write-Output "error=$errorMessage"
  }
  exit 1
}

Write-Output 'bundle_check=PASS'
Write-Output "bundle_status=$($bundle.status)"
Write-Output "bundle_pipeline_status=$($bundle.pipeline_status)"
Write-Output "bundle_adapter=$($bundle.adapter)"
Write-Output "bundle_executes_live_io=$($bundle.executes_live_io)"
Write-Output "candidate_interface_count=$($bundle.candidate_interface_count)"
Write-Output "selected_interface_known=$($bundle.selected_interface_known)"
Write-Output "ready_to_execute_live_plan=$($bundle.ready_to_execute_live_plan)"
