param(
  [Parameter(Mandatory = $true)]
  [string]$TranscriptPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePendingTemplate,
  [switch]$RequireCompleteTranscript,
  [switch]$RequireRequest
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-LiveTranscriptCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-LiveTranscriptCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveTranscriptCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveTranscriptCheckStringHash([string]$Text) {
  return Get-LiveTranscriptCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveTranscriptCheckFileHash([string]$Path) {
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

function Get-LiveTranscriptCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-LiveTranscriptLoggedFile([object]$Slot, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-LiveTranscriptCheckPath "$($Slot.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-LiveTranscriptCheckError "slot '$($Slot.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveTranscriptCheckError "slot '$($Slot.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Slot.$bytesField -ne (Get-LiveTranscriptCheckFileBytes $path)) {
    Add-LiveTranscriptCheckError "slot '$($Slot.name)' $StreamName bytes mismatch"
  }
  if ("$($Slot.$hashField)" -ne (Get-LiveTranscriptCheckFileHash $path)) {
    Add-LiveTranscriptCheckError "slot '$($Slot.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-LiveTranscriptArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-LiveTranscriptCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ([bool]$Artifact.present) {
      Add-LiveTranscriptCheckError "artifact '$label' path is required when present"
    }
    return
  }
  if (-not [bool]$Artifact.present) {
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveTranscriptCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-LiveTranscriptCheckFileBytes $path)) {
    Add-LiveTranscriptCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-LiveTranscriptCheckFileHash $path)) {
    Add-LiveTranscriptCheckError "artifact '$label' sha256 mismatch"
  }
}

function Test-LiveTranscriptProducedArtifact([object]$Slot, [object]$Expected) {
  $expectedPath = Resolve-LiveTranscriptCheckPath "$($Expected.expected_path)" $RootDir
  $matches = @($Slot.produced_artifacts | Where-Object {
      (Resolve-LiveTranscriptCheckPath "$($_.path)" $RootDir) -eq $expectedPath
    })
  if ($matches.Count -lt 1) {
    Add-LiveTranscriptCheckError "slot '$($Slot.name)' must record produced artifact: $expectedPath"
    return
  }
  foreach ($artifact in $matches) {
    Test-LiveTranscriptArtifact $artifact
  }
}

if ($RequirePendingTemplate -and $RequireCompleteTranscript) {
  throw '-RequirePendingTemplate and -RequireCompleteTranscript are mutually exclusive'
}
if (-not (Test-Path -LiteralPath $TranscriptPath)) {
  throw "bottom-layer live evidence transcript not found: $TranscriptPath"
}

$resolvedTranscriptPath = (Resolve-Path -LiteralPath $TranscriptPath).ProviderPath
$transcript = Get-Content -Raw -LiteralPath $resolvedTranscriptPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($transcript.workspace_root -and "$($transcript.workspace_root)" -ne '') {
    $RootDir = "$($transcript.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($transcript.schema -ne 'isochronon.bottom-layer-live-evidence-transcript.v1') {
  Add-LiveTranscriptCheckError 'schema must be isochronon.bottom-layer-live-evidence-transcript.v1'
}
if ("$($transcript.status)" -notin @('pending-operator-evidence', 'complete-transcript')) {
  Add-LiveTranscriptCheckError 'status must be pending-operator-evidence or complete-transcript'
}
if ([bool]$transcript.executes_live_io) {
  Add-LiveTranscriptCheckError 'executes_live_io must be false'
}
if ([bool]$transcript.may_open_device_now) {
  Add-LiveTranscriptCheckError 'may_open_device_now must be false'
}
if (-not [bool]$transcript.live_execution_delegated_to_operator) {
  Add-LiveTranscriptCheckError 'live_execution_delegated_to_operator must be true'
}
if ($RequireNoLiveExecution -and ([bool]$transcript.executes_live_io -or [bool]$transcript.may_open_device_now)) {
  Add-LiveTranscriptCheckError '-RequireNoLiveExecution requires template/checker-only behavior'
}
if ($RequirePendingTemplate -and "$($transcript.status)" -ne 'pending-operator-evidence') {
  Add-LiveTranscriptCheckError '-RequirePendingTemplate requires status=pending-operator-evidence'
}
if ($RequireCompleteTranscript -and "$($transcript.status)" -ne 'complete-transcript') {
  Add-LiveTranscriptCheckError '-RequireCompleteTranscript requires status=complete-transcript'
}

$requestRef = $transcript.request
$request = $null
if ($RequireRequest -and (-not [bool]$requestRef.present)) {
  Add-LiveTranscriptCheckError '-RequireRequest requires request artifact'
}
if ([bool]$requestRef.present) {
  $requestPath = Resolve-LiveTranscriptCheckPath "$($requestRef.path)" $RootDir
  if (-not (Test-Path -LiteralPath $requestPath)) {
    Add-LiveTranscriptCheckError "request artifact not found: $requestPath"
  } else {
    if ((Get-LiveTranscriptCheckFileHash $requestPath) -ne "$($requestRef.sha256)") {
      Add-LiveTranscriptCheckError 'request sha256 mismatch'
    }
    $request = Get-Content -Raw -LiteralPath $requestPath | ConvertFrom-Json
    if ($request.schema -ne 'isochronon.bottom-layer-live-evidence-request.v1') {
      Add-LiveTranscriptCheckError 'request schema mismatch'
    }
    if ("$($request.request_digest)" -ne "$($requestRef.digest)") {
      Add-LiveTranscriptCheckError 'request digest mismatch'
    }
    $requestCommandsTextPath = Resolve-LiveTranscriptCheckPath "$($requestRef.commands_text_path)" $RootDir
    if (-not (Test-Path -LiteralPath $requestCommandsTextPath)) {
      Add-LiveTranscriptCheckError "request commands text not found: $requestCommandsTextPath"
    } elseif ((Get-LiveTranscriptCheckFileHash $requestCommandsTextPath) -ne "$($requestRef.commands_text_sha256)") {
      Add-LiveTranscriptCheckError 'request commands text sha256 mismatch'
    }
  }
}

$slots = @($transcript.command_slots)
if ($null -ne $request) {
  $requestCommands = @($request.commands)
  if ($slots.Count -ne $requestCommands.Count) {
    Add-LiveTranscriptCheckError 'command slot count must match request command count'
  }
  for ($i = 0; $i -lt [Math]::Min($slots.Count, $requestCommands.Count); $i += 1) {
    $slot = $slots[$i]
    $command = $requestCommands[$i]
    if ([int]$slot.index -ne $i) {
      Add-LiveTranscriptCheckError "slot index $i is not stable"
    }
    foreach ($field in @('name', 'target', 'phase', 'command_text')) {
      if ("$($slot.$field)" -ne "$($command.$field)") {
        Add-LiveTranscriptCheckError "slot $i field '$field' does not match request"
      }
    }
    if ([bool]$slot.expected_may_open_device_when_run -ne [bool]$command.may_open_device_when_run) {
      Add-LiveTranscriptCheckError "slot $i may-open flag does not match request"
    }
    if (-not [bool]$slot.must_be_run_by_operator) {
      Add-LiveTranscriptCheckError "slot $i must_be_run_by_operator must be true"
    }
  }
}

$commandsTextPath = Resolve-LiveTranscriptCheckPath "$($transcript.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-LiveTranscriptCheckError "transcript commands text not found: $commandsTextPath"
} elseif ((Get-LiveTranscriptCheckFileHash $commandsTextPath) -ne "$($transcript.commands_text_sha256)") {
  Add-LiveTranscriptCheckError 'transcript commands_text_sha256 mismatch'
}

foreach ($slot in $slots) {
  if ($RequirePendingTemplate) {
    if ([bool]$slot.executed) {
      Add-LiveTranscriptCheckError "pending slot '$($slot.name)' must not be executed"
    }
    if ([int]$slot.exit_code -ne -1) {
      Add-LiveTranscriptCheckError "pending slot '$($slot.name)' exit_code must be -1"
    }
    if (-not [string]::IsNullOrWhiteSpace("$($slot.stdout_path)") -or -not [string]::IsNullOrWhiteSpace("$($slot.stderr_path)")) {
      Add-LiveTranscriptCheckError "pending slot '$($slot.name)' must not contain stdout/stderr paths"
    }
    if (@($slot.produced_artifacts).Count -ne 0) {
      Add-LiveTranscriptCheckError "pending slot '$($slot.name)' must not contain produced artifacts"
    }
  }

  if ($RequireCompleteTranscript) {
    if (-not [bool]$slot.executed) {
      Add-LiveTranscriptCheckError "complete slot '$($slot.name)' must be executed"
    }
    if ([int]$slot.exit_code -ne 0) {
      Add-LiveTranscriptCheckError "complete slot '$($slot.name)' exit_code must be 0"
    }
    $stdoutPath = Test-LiveTranscriptLoggedFile $slot 'stdout' $true
    $null = Test-LiveTranscriptLoggedFile $slot 'stderr' $true
    if ($stdoutPath -ne '') {
      $stdout = Get-Content -Raw -LiteralPath $stdoutPath
      if ("$($slot.phase)" -eq 'check-live' -and $stdout -notmatch 'guarded_run_check=PASS') {
        Add-LiveTranscriptCheckError "slot '$($slot.name)' stdout must include guarded_run_check=PASS"
      }
      if ("$($slot.phase)" -eq 'check-board-evidence' -and $stdout -notmatch 'threadx_board_evidence_summary_check=PASS') {
        Add-LiveTranscriptCheckError "slot '$($slot.name)' stdout must include threadx_board_evidence_summary_check=PASS"
      }
      if ("$($slot.phase)" -eq 'check-completion' -and $stdout -notmatch 'bottom_layer_live_evidence_completion_check=PASS') {
        Add-LiveTranscriptCheckError "slot '$($slot.name)' stdout must include bottom_layer_live_evidence_completion_check=PASS"
      }
    }
    foreach ($expected in @($slot.expected_artifacts | Where-Object { [bool]$_.required_for_complete_transcript })) {
      Test-LiveTranscriptProducedArtifact $slot $expected
    }
  }
}

foreach ($artifact in @($transcript.artifacts)) {
  Test-LiveTranscriptArtifact $artifact
}

$slotDigestText = (@($slots | ForEach-Object {
      "$($_.index)|$($_.target)|$($_.phase)|$($_.name)|$($_.expected_may_open_device_when_run)|$($_.executed)|$($_.exit_code)|$($_.command_text)|$($_.stdout_sha256)|$($_.stderr_sha256)"
    }) -join "`n")
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-transcript.v1',
  "status=$($transcript.status)",
  "request_sha256=$($requestRef.sha256)",
  "request_digest=$($requestRef.digest)",
  "operator=$($transcript.operator)",
  "lab_id=$($transcript.lab_id)",
  "command_slots=$slotDigestText",
  "commands_text_sha256=$($transcript.commands_text_sha256)"
) -join "`n"
if ((Get-LiveTranscriptCheckStringHash $digestText) -ne "$($transcript.transcript_digest)") {
  Add-LiveTranscriptCheckError 'transcript_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'bottom_layer_live_evidence_transcript_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'bottom_layer_live_evidence_transcript_check=PASS'
Write-Output "status=$($transcript.status)"
Write-Output "command_slot_count=$($slots.Count)"
Write-Output "digest=$($transcript.transcript_digest)"
