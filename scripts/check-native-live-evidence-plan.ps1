param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [string]$RootDir = '',
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-PlanCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-PlanEvidencePath([string]$Path) {
  if ($Path -eq '') {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $RootDir $Path
}

function Get-PlanEvidenceHash([string]$Path) {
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

function Read-PlanJson([string]$Path, [string]$Label) {
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-PlanCheckError "$Label not found: $Path"
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function Require-String([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-PlanCheckError "$Field is required"
  }
}

function Test-PlanArg([object]$Command, [string]$Arg) {
  return @($Command.args | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-PlanArgValue([object]$Command, [string]$Arg) {
  $args = @($Command.args)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ("$($args[$i])" -eq $Arg) {
      return "$($args[$i + 1])"
    }
  }
  return ''
}

function Require-PlanArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (-not (Test-PlanArg $Command $Arg)) {
    Add-PlanCheckError "$Prefix must include $Arg"
  }
}

function Require-PlanNoArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (Test-PlanArg $Command $Arg) {
    Add-PlanCheckError "$Prefix must not include $Arg"
  }
}

function Require-PlanArgValue([object]$Command, [string]$Arg, [string]$Expected, [string]$Prefix) {
  $actual = Get-PlanArgValue $Command $Arg
  if ($actual -ne $Expected) {
    Add-PlanCheckError "$Prefix $Arg must be '$Expected', got '$actual'"
  }
}

function Require-FileHash([string]$Path, [string]$ExpectedHash, [string]$Field) {
  if ($ExpectedHash -eq '') {
    Add-PlanCheckError "$Field hash is required"
    return
  }
  if (-not (Test-Path -LiteralPath $Path)) {
    Add-PlanCheckError "$Field file not found: $Path"
    return
  }
  $actualHash = Get-PlanEvidenceHash $Path
  if ($actualHash -ne $ExpectedHash) {
    Add-PlanCheckError "$Field hash mismatch"
  }
}

if ($RootDir -eq '') {
  $RootDir = (Get-Location).ProviderPath
}

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "Plan not found: $PlanPath"
}

$plan = Get-Content -Raw -LiteralPath $PlanPath | ConvertFrom-Json
$commands = @($plan.commands)
$interfaces = @($plan.candidate_interfaces)

if ($plan.schema -ne 'lockwire.native-live-evidence-plan.v1') {
  Add-PlanCheckError 'schema must be lockwire.native-live-evidence-plan.v1'
}
if ("$($plan.status)" -notin @('needs-interface', 'ready', 'ready-unlisted-interface')) {
  Add-PlanCheckError 'status must be needs-interface, ready, or ready-unlisted-interface'
}
if ([bool]$plan.executes_live_io) {
  Add-PlanCheckError 'executes_live_io must be false'
}
$adapter = "$($plan.adapter)"
$interfacePlaceholder = if ($adapter -eq 'raw-socket') { '<RAW_SOCKET_INTERFACE_NAME>' } else { '<NPF_INTERFACE_NAME>' }
if ($adapter -notin @('npcap', 'raw-socket')) {
  Add-PlanCheckError 'adapter must be npcap or raw-socket'
}
if ("$($plan.mode)" -notin @('send-capture', 'capture-only', 'send-only')) {
  Add-PlanCheckError 'mode must be send-capture, capture-only, or send-only'
}
if (-not $plan.policy.require_live_attempt) {
  Add-PlanCheckError 'policy.require_live_attempt must be true'
}
if (-not $plan.policy.require_environment_snapshot) {
  Add-PlanCheckError 'policy.require_environment_snapshot must be true'
}
if (-not $plan.policy.require_live_evidence_fields) {
  Add-PlanCheckError 'policy.require_live_evidence_fields must be true'
}

$summaryPath = Resolve-PlanEvidencePath "$($plan.readiness_summary_path)"
$manifestPath = Resolve-PlanEvidencePath "$($plan.readiness_manifest_path)"
$discoveryStdoutPath = Resolve-PlanEvidencePath "$($plan.discovery_stdout_path)"
$commandTextPath = Resolve-PlanEvidencePath "$($plan.command_text_path)"

Require-String $plan.readiness_summary_path 'readiness_summary_path'
Require-String $plan.readiness_summary_sha256 'readiness_summary_sha256'
Require-String $plan.readiness_manifest_path 'readiness_manifest_path'
Require-String $plan.readiness_manifest_sha256 'readiness_manifest_sha256'
Require-String $plan.discovery_stdout_path 'discovery_stdout_path'
Require-String $plan.discovery_stdout_sha256 'discovery_stdout_sha256'
Require-String $plan.command_text_path 'command_text_path'
Require-String $plan.command_text_sha256 'command_text_sha256'
Require-String $plan.live_manifest_path 'live_manifest_path'
Require-String $plan.selected_interface 'selected_interface'

Require-FileHash $summaryPath "$($plan.readiness_summary_sha256)" 'readiness_summary'
Require-FileHash $manifestPath "$($plan.readiness_manifest_sha256)" 'readiness_manifest'
Require-FileHash $discoveryStdoutPath "$($plan.discovery_stdout_sha256)" 'discovery_stdout'
Require-FileHash $commandTextPath "$($plan.command_text_sha256)" 'command_text'

$summary = Read-PlanJson $summaryPath 'readiness summary'
if ($null -ne $summary) {
  if ($summary.schema -ne 'lockwire.native-readiness-gate.v1') {
    Add-PlanCheckError 'readiness summary schema must be lockwire.native-readiness-gate.v1'
  }
  if ($summary.status -ne 'passed') {
    Add-PlanCheckError 'readiness summary status must be passed'
  }
  if ("$($summary.adapter)" -notin @($adapter, 'auto', 'both')) {
    Add-PlanCheckError 'readiness summary adapter must match plan adapter or be auto/both'
  }
}

$manifest = Read-PlanJson $manifestPath 'preflight manifest'
if ($null -ne $manifest) {
  if ($manifest.schema -ne 'lockwire.native-live-preflight.v1') {
    Add-PlanCheckError 'preflight manifest schema must be lockwire.native-live-preflight.v1'
  }
  if ($manifest.run_status -ne 'passed') {
    Add-PlanCheckError 'preflight manifest run_status must be passed'
  }
  if ($manifest.live_attempt_permitted) {
    Add-PlanCheckError 'preflight manifest live_attempt_permitted must be false'
  }
  if ("$($manifest.adapter)" -notin @($adapter, 'auto', 'both')) {
    Add-PlanCheckError 'preflight manifest adapter must match plan adapter or be auto/both'
  }
}

if ($adapter -eq 'npcap' -and $interfaces.Count -eq 0) {
  Add-PlanCheckError 'npcap candidate_interfaces must not be empty'
}

$selectedInterface = "$($plan.selected_interface)"
$selectedInCandidates = @($interfaces | Where-Object { "$($_.name)" -eq $selectedInterface }).Count -ne 0
if ("$($plan.status)" -eq 'needs-interface') {
  if ($selectedInterface -ne $interfacePlaceholder) {
    Add-PlanCheckError "needs-interface plan must use $interfacePlaceholder placeholder"
  }
  if ($plan.selected_interface_known) {
    Add-PlanCheckError 'needs-interface plan selected_interface_known must be false'
  }
}
if ("$($plan.status)" -eq 'ready') {
  if ($selectedInterface -eq $interfacePlaceholder) {
    Add-PlanCheckError 'ready plan must not use interface placeholder'
  }
  if (-not $plan.selected_interface_known) {
    Add-PlanCheckError 'ready plan selected_interface_known must be true'
  }
  if (-not $selectedInCandidates) {
    Add-PlanCheckError 'ready plan selected interface must be in candidate_interfaces'
  }
}
if ("$($plan.status)" -eq 'ready-unlisted-interface' -and (-not $AllowUnlistedInterface)) {
  Add-PlanCheckError 'ready-unlisted-interface requires -AllowUnlistedInterface'
}
if ($RequireReady -and "$($plan.status)" -ne 'ready') {
  Add-PlanCheckError '-RequireReady requires status=ready'
}

if ($commands.Count -ne 2) {
  Add-PlanCheckError 'commands must contain exactly runner and checker'
}

$runner = $null
$checker = $null
if ($commands.Count -ge 1) {
  $runner = $commands[0]
}
if ($commands.Count -ge 2) {
  $checker = $commands[1]
}

if ($null -ne $runner) {
  if ("$($runner.name)" -ne 'native live preflight') {
    Add-PlanCheckError 'commands[0].name must be native live preflight'
  }
  if (-not $runner.may_open_nic_when_run) {
    Add-PlanCheckError 'runner may_open_nic_when_run must be true'
  }
  Require-PlanArgValue $runner '-File' 'scripts\native-live-preflight.ps1' 'runner'
  Require-PlanArgValue $runner '-Adapter' $adapter 'runner'
  Require-PlanArgValue $runner '-InterfaceName' $selectedInterface 'runner'
  Require-PlanArgValue $runner '-OutDir' "$($plan.live_out_dir)" 'runner'

  if ("$($plan.mode)" -eq 'send-capture') {
    Require-PlanArg $runner '-AllowSend' 'runner'
    Require-PlanArg $runner '-AllowCapture' 'runner'
  } elseif ("$($plan.mode)" -eq 'capture-only') {
    Require-PlanNoArg $runner '-AllowSend' 'runner'
    Require-PlanArg $runner '-AllowCapture' 'runner'
  } elseif ("$($plan.mode)" -eq 'send-only') {
    Require-PlanArg $runner '-AllowSend' 'runner'
    Require-PlanNoArg $runner '-AllowCapture' 'runner'
  }

  if ($plan.policy.require_pcap_artifact_checks) {
    Require-PlanArg $runner '-CheckPcapArtifacts' 'runner'
  } else {
    Require-PlanNoArg $runner '-CheckPcapArtifacts' 'runner'
  }
  if ($plan.policy.require_pcap_tshark_checks) {
    Require-PlanArg $runner '-CheckPcapWithTShark' 'runner'
  } else {
    Require-PlanNoArg $runner '-CheckPcapWithTShark' 'runner'
  }
}

if ($null -ne $checker) {
  if ("$($checker.name)" -ne 'native live manifest checker') {
    Add-PlanCheckError 'commands[1].name must be native live manifest checker'
  }
  if ($checker.may_open_nic_when_run) {
    Add-PlanCheckError 'checker may_open_nic_when_run must be false'
  }
  Require-PlanArgValue $checker '-File' 'scripts\check-native-preflight-manifest.ps1' 'checker'
  Require-PlanArgValue $checker '-ManifestPath' "$($plan.live_manifest_path)" 'checker'
  Require-PlanArg $checker '-RootDir' 'checker'
  Require-PlanArg $checker '-RequireLiveAttempt' 'checker'
  Require-PlanArg $checker '-RequireEnvironmentSnapshot' 'checker'
  Require-PlanArg $checker '-RequireLiveEvidenceFields' 'checker'

  if ($plan.policy.require_pcap_artifact_checks) {
    Require-PlanArg $checker '-RequirePcapArtifactChecks' 'checker'
  } else {
    Require-PlanNoArg $checker '-RequirePcapArtifactChecks' 'checker'
  }
  if ($plan.policy.require_pcap_tshark_checks) {
    Require-PlanArg $checker '-RequirePcapTSharkChecks' 'checker'
  } else {
    Require-PlanNoArg $checker '-RequirePcapTSharkChecks' 'checker'
  }
}

if ($RequirePcapArtifactChecks -and -not $plan.policy.require_pcap_artifact_checks) {
  Add-PlanCheckError '-RequirePcapArtifactChecks requires plan.policy.require_pcap_artifact_checks=true'
}
if ($RequirePcapTSharkChecks -and -not $plan.policy.require_pcap_tshark_checks) {
  Add-PlanCheckError '-RequirePcapTSharkChecks requires plan.policy.require_pcap_tshark_checks=true'
}

if (Test-Path -LiteralPath $commandTextPath) {
  $commandLines = @(
    Get-Content -LiteralPath $commandTextPath |
      Where-Object { "$_".Trim() -ne '' -and -not "$_".Trim().StartsWith('#') }
  )
  if ($commandLines.Count -ne $commands.Count) {
    Add-PlanCheckError 'command text command count must match plan.commands'
  } else {
    for ($i = 0; $i -lt $commands.Count; $i += 1) {
      if ("$($commandLines[$i])" -ne "$($commands[$i].command)") {
        Add-PlanCheckError "command text line $i does not match plan.commands[$i].command"
      }
    }
  }
}

if ($script:Errors.Count -ne 0) {
  Write-Output 'plan_check=FAIL'
  foreach ($errorMessage in $script:Errors) {
    Write-Output "error=$errorMessage"
  }
  exit 1
}

Write-Output 'plan_check=PASS'
Write-Output "plan_status=$($plan.status)"
Write-Output "plan_executes_live_io=$($plan.executes_live_io)"
Write-Output "candidate_interface_count=$($interfaces.Count)"
Write-Output "selected_interface_known=$($plan.selected_interface_known)"
Write-Output "runner_may_open_nic_when_run=$($commands[0].may_open_nic_when_run)"
Write-Output "checker_may_open_nic_when_run=$($commands[1].may_open_nic_when_run)"
