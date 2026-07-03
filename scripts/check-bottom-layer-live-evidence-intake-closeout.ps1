param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireComplete,
  [switch]$RequireBlocked,
  [switch]$RequireTranscript,
  [switch]$RequireCompletion
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-LiveCloseoutCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-LiveCloseoutCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveCloseoutCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveCloseoutCheckStringHash([string]$Text) {
  return Get-LiveCloseoutCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveCloseoutCheckFileHash([string]$Path) {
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

function Get-LiveCloseoutCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-LiveCloseoutLoggedFile([object]$Command, [string]$StreamName) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-LiveCloseoutCheckPath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-LiveCloseoutCheckError "command '$($Command.name)' $StreamName path is required"
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveCloseoutCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Command.$bytesField -ne (Get-LiveCloseoutCheckFileBytes $path)) {
    Add-LiveCloseoutCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-LiveCloseoutCheckFileHash $path)) {
    Add-LiveCloseoutCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-LiveCloseoutArtifact([object]$Artifact) {
  $label = "$($Artifact.label)"
  $path = Resolve-LiveCloseoutCheckPath "$($Artifact.path)" $RootDir
  if (-not [bool]$Artifact.present) {
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveCloseoutCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-LiveCloseoutCheckFileBytes $path)) {
    Add-LiveCloseoutCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-LiveCloseoutCheckFileHash $path)) {
    Add-LiveCloseoutCheckError "artifact '$label' sha256 mismatch"
  }
}

if ($RequireComplete -and $RequireBlocked) {
  throw '-RequireComplete and -RequireBlocked are mutually exclusive'
}
if (-not (Test-Path -LiteralPath $SummaryPath)) {
  throw "bottom-layer live evidence intake closeout summary not found: $SummaryPath"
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

if ($summary.schema -ne 'isochronon.bottom-layer-live-evidence-intake-closeout.v1') {
  Add-LiveCloseoutCheckError 'schema must be isochronon.bottom-layer-live-evidence-intake-closeout.v1'
}
if ("$($summary.closeout_status)" -notin @('complete', 'blocked-missing-live-evidence', 'failed')) {
  Add-LiveCloseoutCheckError 'closeout_status must be complete, blocked-missing-live-evidence, or failed'
}
if ([bool]$summary.executes_live_io) {
  Add-LiveCloseoutCheckError 'executes_live_io must be false'
}
if ([bool]$summary.may_open_device_now) {
  Add-LiveCloseoutCheckError 'may_open_device_now must be false'
}
if ($RequireNoLiveExecution -and ([bool]$summary.executes_live_io -or [bool]$summary.may_open_device_now)) {
  Add-LiveCloseoutCheckError '-RequireNoLiveExecution requires checker-only behavior'
}
if ($RequireComplete) {
  if ("$($summary.closeout_status)" -ne 'complete') {
    Add-LiveCloseoutCheckError '-RequireComplete requires closeout_status=complete'
  }
  if (-not [bool]$summary.live_evidence_verified) {
    Add-LiveCloseoutCheckError '-RequireComplete requires live_evidence_verified=true'
  }
}
if ($RequireBlocked) {
  if ("$($summary.closeout_status)" -ne 'blocked-missing-live-evidence') {
    Add-LiveCloseoutCheckError '-RequireBlocked requires closeout_status=blocked-missing-live-evidence'
  }
  if ([bool]$summary.live_evidence_verified) {
    Add-LiveCloseoutCheckError '-RequireBlocked requires live_evidence_verified=false'
  }
}

$transcript = $summary.transcript
if ($RequireTranscript -and -not [bool]$transcript.present) {
  Add-LiveCloseoutCheckError '-RequireTranscript requires transcript artifact'
}
if ([bool]$transcript.present) {
  $transcriptPath = Resolve-LiveCloseoutCheckPath "$($transcript.path)" $RootDir
  if (-not (Test-Path -LiteralPath $transcriptPath)) {
    Add-LiveCloseoutCheckError "transcript artifact not found: $transcriptPath"
  } else {
    if ((Get-LiveCloseoutCheckFileHash $transcriptPath) -ne "$($transcript.sha256)") {
      Add-LiveCloseoutCheckError 'transcript sha256 mismatch'
    }
    $transcriptJson = Get-Content -Raw -LiteralPath $transcriptPath | ConvertFrom-Json
    if ("$($transcriptJson.transcript_digest)" -ne "$($transcript.digest)") {
      Add-LiveCloseoutCheckError 'transcript digest mismatch'
    }
  }
}

$completion = $summary.completion
if ($RequireCompletion -and -not [bool]$completion.present) {
  Add-LiveCloseoutCheckError '-RequireCompletion requires completion summary artifact'
}
if ([bool]$completion.present) {
  $completionPath = Resolve-LiveCloseoutCheckPath "$($completion.path)" $RootDir
  if (-not (Test-Path -LiteralPath $completionPath)) {
    Add-LiveCloseoutCheckError "completion summary artifact not found: $completionPath"
  } else {
    if ((Get-LiveCloseoutCheckFileHash $completionPath) -ne "$($completion.sha256)") {
      Add-LiveCloseoutCheckError 'completion summary sha256 mismatch'
    }
    $completionJson = Get-Content -Raw -LiteralPath $completionPath | ConvertFrom-Json
    if ("$($completionJson.completion_digest)" -ne "$($completion.digest)") {
      Add-LiveCloseoutCheckError 'completion digest mismatch'
    }
  }
}

if (-not [bool]$summary.alignment.completion_summary_path_matches_request) {
  Add-LiveCloseoutCheckError 'completion summary path must match transcript request completion_summary_path'
}

$commands = @($summary.commands)
if ($commands.Count -ne 2) {
  Add-LiveCloseoutCheckError 'closeout must contain exactly two checker commands'
}
foreach ($command in $commands) {
  if ([int]$command.exit_code -ne 0) {
    Add-LiveCloseoutCheckError "command '$($command.name)' exit_code must be 0"
  }
  $stdoutPath = Test-LiveCloseoutLoggedFile $command 'stdout'
  $null = Test-LiveCloseoutLoggedFile $command 'stderr'
  if ($stdoutPath -ne '') {
    $stdout = Get-Content -Raw -LiteralPath $stdoutPath
    if ("$($command.name)" -match 'transcript' -and $stdout -notmatch 'bottom_layer_live_evidence_transcript_check=PASS') {
      Add-LiveCloseoutCheckError "command '$($command.name)' stdout must include transcript pass marker"
    }
    if ("$($command.name)" -match 'completion' -and $stdout -notmatch 'bottom_layer_live_evidence_completion_check=PASS') {
      Add-LiveCloseoutCheckError "command '$($command.name)' stdout must include completion pass marker"
    }
  }
}

$commandsTextPath = Resolve-LiveCloseoutCheckPath "$($summary.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-LiveCloseoutCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-LiveCloseoutCheckFileHash $commandsTextPath) -ne "$($summary.commands_text_sha256)") {
  Add-LiveCloseoutCheckError 'commands_text_sha256 mismatch'
}

foreach ($artifact in @($summary.artifacts)) {
  Test-LiveCloseoutArtifact $artifact
}

$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-intake-closeout.v1',
  "closeout_status=$($summary.closeout_status)",
  "transcript_sha256=$($transcript.sha256)",
  "transcript_digest=$($transcript.digest)",
  "transcript_status=$($transcript.status)",
  "completion_sha256=$($completion.sha256)",
  "completion_digest=$($completion.digest)",
  "completion_status=$($completion.status)",
  "expected_completion_matches=$([bool]$summary.alignment.completion_summary_path_matches_request)",
  "commands_text_sha256=$($summary.commands_text_sha256)"
) -join "`n"
if ((Get-LiveCloseoutCheckStringHash $digestText) -ne "$($summary.closeout_digest)") {
  Add-LiveCloseoutCheckError 'closeout_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'bottom_layer_live_evidence_intake_closeout_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'bottom_layer_live_evidence_intake_closeout_check=PASS'
Write-Output "closeout_status=$($summary.closeout_status)"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "digest=$($summary.closeout_digest)"
