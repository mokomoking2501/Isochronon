param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireComplete,
  [switch]$RequireBlocked,
  [switch]$RequireVerificationKit,
  [switch]$RequireAllTargets
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-LiveCompletionCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-LiveCompletionCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveCompletionCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveCompletionCheckStringHash([string]$Text) {
  return Get-LiveCompletionCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveCompletionCheckFileHash([string]$Path) {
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

function Get-LiveCompletionCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-LiveCompletionLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-LiveCompletionCheckPath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-LiveCompletionCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveCompletionCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Command.$bytesField -ne (Get-LiveCompletionCheckFileBytes $path)) {
    Add-LiveCompletionCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-LiveCompletionCheckFileHash $path)) {
    Add-LiveCompletionCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-LiveCompletionArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-LiveCompletionCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ([bool]$Artifact.present) {
      Add-LiveCompletionCheckError "artifact '$label' path is required when present"
    }
    return
  }
  if (-not [bool]$Artifact.present) {
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveCompletionCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-LiveCompletionCheckFileBytes $path)) {
    Add-LiveCompletionCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-LiveCompletionCheckFileHash $path)) {
    Add-LiveCompletionCheckError "artifact '$label' sha256 mismatch"
  }
}

if ($RequireComplete -and $RequireBlocked) {
  throw '-RequireComplete and -RequireBlocked are mutually exclusive'
}
if (-not (Test-Path -LiteralPath $SummaryPath)) {
  throw "bottom-layer live evidence completion summary not found: $SummaryPath"
}

$resolvedSummaryPath = (Resolve-Path -LiteralPath $SummaryPath).ProviderPath
$summary = Get-Content -Raw -LiteralPath $resolvedSummaryPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($summary.workspace_root -and "$($summary.workspace_root)" -ne '') {
    $RootDir = "$($summary.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($summary.schema -ne 'isochronon.bottom-layer-live-evidence-completion.v1') {
  Add-LiveCompletionCheckError 'schema must be isochronon.bottom-layer-live-evidence-completion.v1'
}
if ("$($summary.completion_status)" -notin @('complete', 'blocked-missing-evidence', 'failed')) {
  Add-LiveCompletionCheckError 'completion_status must be complete, blocked-missing-evidence, or failed'
}
if ([bool]$summary.executes_live_io) {
  Add-LiveCompletionCheckError 'executes_live_io must be false'
}
if ([bool]$summary.may_open_device_now) {
  Add-LiveCompletionCheckError 'may_open_device_now must be false'
}
if (-not [bool]$summary.live_evidence_required) {
  Add-LiveCompletionCheckError 'live_evidence_required must be true'
}
if ($RequireNoLiveExecution -and ([bool]$summary.executes_live_io -or [bool]$summary.may_open_device_now)) {
  Add-LiveCompletionCheckError '-RequireNoLiveExecution requires checker-only behavior'
}
if ($RequireComplete) {
  if ("$($summary.completion_status)" -ne 'complete') {
    Add-LiveCompletionCheckError '-RequireComplete requires completion_status=complete'
  }
  if (-not [bool]$summary.live_evidence_verified) {
    Add-LiveCompletionCheckError '-RequireComplete requires live_evidence_verified=true'
  }
}
if ($RequireBlocked) {
  if ("$($summary.completion_status)" -ne 'blocked-missing-evidence') {
    Add-LiveCompletionCheckError '-RequireBlocked requires completion_status=blocked-missing-evidence'
  }
  if ([bool]$summary.live_evidence_verified) {
    Add-LiveCompletionCheckError '-RequireBlocked requires live_evidence_verified=false'
  }
}

$policy = $summary.policy
foreach ($field in @('require_pcap_artifact_checks', 'require_pcap_tshark_checks', 'require_windows_npcap_live', 'require_linux_raw_live', 'require_stm32_threadx_board')) {
  if ($null -eq $policy.PSObject.Properties[$field]) {
    Add-LiveCompletionCheckError "policy.$field is required"
  }
}

$kit = $summary.verification_kit
if ($RequireVerificationKit -and -not [bool]$kit.present) {
  Add-LiveCompletionCheckError '-RequireVerificationKit requires verification kit artifact'
}
if ([bool]$kit.present) {
  $kitPath = Resolve-LiveCompletionCheckPath "$($kit.path)" $RootDir
  if (-not (Test-Path -LiteralPath $kitPath)) {
    Add-LiveCompletionCheckError "verification kit not found: $kitPath"
  } else {
    if ((Get-LiveCompletionCheckFileHash $kitPath) -ne "$($kit.sha256)") {
      Add-LiveCompletionCheckError 'verification kit sha256 mismatch'
    }
    $kitJson = Get-Content -Raw -LiteralPath $kitPath | ConvertFrom-Json
    if ("$($kitJson.kit_digest)" -ne "$($kit.digest)") {
      Add-LiveCompletionCheckError 'verification kit digest mismatch'
    }
  }
}

$targets = @($summary.target_evidence)
foreach ($targetName in @('windows-npcap', 'linux-raw', 'stm32-threadx')) {
  $matches = @($targets | Where-Object { "$($_.target)" -eq $targetName })
  if ($matches.Count -ne 1) {
    Add-LiveCompletionCheckError "target evidence '$targetName' must appear exactly once"
  }
}
foreach ($target in $targets) {
  if ("$($target.status)" -notin @('passed', 'missing', 'failed', 'not-checked')) {
    Add-LiveCompletionCheckError "target '$($target.target)' status is invalid"
  }
  if ($RequireAllTargets -and "$($target.status)" -ne 'passed') {
    Add-LiveCompletionCheckError "-RequireAllTargets requires target '$($target.target)' to pass"
  }
  if ([bool]$target.present) {
    $targetPath = Resolve-LiveCompletionCheckPath "$($target.path)" $RootDir
    if (-not (Test-Path -LiteralPath $targetPath)) {
      Add-LiveCompletionCheckError "target '$($target.target)' artifact not found: $targetPath"
    } else {
      if ([int64]$target.bytes -ne (Get-LiveCompletionCheckFileBytes $targetPath)) {
        Add-LiveCompletionCheckError "target '$($target.target)' bytes mismatch"
      }
      if ("$($target.sha256)" -ne (Get-LiveCompletionCheckFileHash $targetPath)) {
        Add-LiveCompletionCheckError "target '$($target.target)' sha256 mismatch"
      }
    }
  }
}

$commandsTextPath = Resolve-LiveCompletionCheckPath "$($summary.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-LiveCompletionCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-LiveCompletionCheckFileHash $commandsTextPath) -ne "$($summary.commands_text_sha256)") {
  Add-LiveCompletionCheckError 'commands_text_sha256 mismatch'
}

foreach ($command in @($summary.commands)) {
  if ([int]$command.exit_code -ne 0) {
    Add-LiveCompletionCheckError "command '$($command.name)' exit_code must be 0"
  }
  $stdoutPath = Test-LiveCompletionLoggedFile $command 'stdout' $true
  $null = Test-LiveCompletionLoggedFile $command 'stderr' $true
  if ($stdoutPath -ne '') {
    $stdout = Get-Content -Raw -LiteralPath $stdoutPath
    if ("$($command.name)" -match 'verification kit' -and $stdout -notmatch 'bottom_layer_live_verification_kit_check=PASS') {
      Add-LiveCompletionCheckError "command '$($command.name)' stdout must include verification kit pass marker"
    }
    if ("$($command.name)" -match 'guarded live' -and $stdout -notmatch 'guarded_run_check=PASS') {
      Add-LiveCompletionCheckError "command '$($command.name)' stdout must include guarded run pass marker"
    }
    if ("$($command.name)" -match 'board evidence' -and $stdout -notmatch 'threadx_board_evidence_summary_check=PASS') {
      Add-LiveCompletionCheckError "command '$($command.name)' stdout must include threadx board pass marker"
    }
  }
}

foreach ($artifact in @($summary.artifacts)) {
  Test-LiveCompletionArtifact $artifact
}

$targetDigestLines = @($targets | ForEach-Object { "$($_.target)|$($_.status)|$($_.sha256)|$($_.check_exit_code)" })
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-completion.v1',
  "completion_status=$($summary.completion_status)",
  "kit_sha256=$($kit.sha256)",
  "kit_digest=$($kit.digest)",
  "require_pcap_artifact_checks=$([bool]$policy.require_pcap_artifact_checks)",
  "require_pcap_tshark_checks=$([bool]$policy.require_pcap_tshark_checks)",
  "target_evidence=$($targetDigestLines -join ';')",
  "commands_text_sha256=$($summary.commands_text_sha256)"
) -join "`n"
if ((Get-LiveCompletionCheckStringHash $digestText) -ne "$($summary.completion_digest)") {
  Add-LiveCompletionCheckError 'completion_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'bottom_layer_live_evidence_completion_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'bottom_layer_live_evidence_completion_check=PASS'
Write-Output "completion_status=$($summary.completion_status)"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "digest=$($summary.completion_digest)"
