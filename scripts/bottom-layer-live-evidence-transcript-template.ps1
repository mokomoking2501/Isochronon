param(
  [Parameter(Mandatory = $true)]
  [string]$RequestPath,

  [string]$OutDir = '_build\bottom-layer-live-evidence-transcript',
  [string]$Operator = '<OPERATOR>',
  [string]$LabId = '<LAB_ID>'
)

$ErrorActionPreference = 'Stop'

function Resolve-LiveTranscriptPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveTranscriptSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveTranscriptStringHash([string]$Text) {
  return Get-LiveTranscriptSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveTranscriptFileHash([string]$Path) {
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

function Get-LiveTranscriptFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Set-LiveTranscriptUtf8NoBomContent([string]$Path, [string]$Text) {
  $encoding = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function New-LiveTranscriptArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-LiveTranscriptFileBytes $Path
    sha256 = Get-LiveTranscriptFileHash $Path
  }
}

function Get-LiveTranscriptArgValue([object]$Command, [string]$Name) {
  $processArgs = @($Command.args)
  for ($i = 0; $i -lt $processArgs.Count; $i += 1) {
    if ("$($processArgs[$i])" -eq $Name -and ($i + 1) -lt $processArgs.Count) {
      return "$($processArgs[$i + 1])"
    }
  }
  return ''
}

function New-LiveTranscriptExpectedArtifact([string]$Label, [string]$Path, [bool]$Required) {
  return [ordered]@{
    label = $Label
    expected_path = $Path
    required_for_complete_transcript = $Required
  }
}

function New-LiveTranscriptCommandSlot(
  [int]$Index,
  [object]$Command,
  [hashtable]$RequiredArtifactByTarget,
  [string]$CompletionSummaryPath
) {
  $phase = "$($Command.phase)"
  $target = "$($Command.target)"
  $expectedArtifacts = @()
  if ($phase -eq 'prepare-live-bundle') {
    $bundleOutDir = Get-LiveTranscriptArgValue $Command '-OutDir'
    if (-not [string]::IsNullOrWhiteSpace($bundleOutDir)) {
      $expectedArtifacts += New-LiveTranscriptExpectedArtifact 'native live evidence bundle summary' (Join-Path $bundleOutDir 'bundle-summary.json') $true
    }
  } elseif ($phase -eq 'execute-live' -and $RequiredArtifactByTarget.ContainsKey($target)) {
    $expectedArtifacts += New-LiveTranscriptExpectedArtifact "$target guarded live run summary" "$($RequiredArtifactByTarget[$target])" $true
  } elseif ($phase -eq 'prepare-board-template' -and $RequiredArtifactByTarget.ContainsKey($target)) {
    $expectedArtifacts += New-LiveTranscriptExpectedArtifact "$target board evidence summary" "$($RequiredArtifactByTarget[$target])" $true
  } elseif ($phase -eq 'summarize-completion') {
    $expectedArtifacts += New-LiveTranscriptExpectedArtifact 'bottom-layer live evidence completion summary' $CompletionSummaryPath $true
  }

  return [ordered]@{
    index = $Index
    name = "$($Command.name)"
    target = $target
    phase = $phase
    command_text = "$($Command.command_text)"
    expected_may_open_device_when_run = [bool]$Command.may_open_device_when_run
    must_be_run_by_operator = [bool]$Command.must_be_run_by_operator
    expected_artifacts = @($expectedArtifacts)
    executed = $false
    exit_code = -1
    stdout_path = ''
    stdout_bytes = 0
    stdout_sha256 = ''
    stderr_path = ''
    stderr_bytes = 0
    stderr_sha256 = ''
    produced_artifacts = @()
    operator_notes = ''
  }
}

if (-not (Test-Path -LiteralPath $RequestPath)) {
  throw "bottom-layer live evidence request not found: $RequestPath"
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedRequestPath = Resolve-LiveTranscriptPath $RequestPath $repoRoot
$resolvedRequestPath = (Resolve-Path -LiteralPath $resolvedRequestPath).ProviderPath
$request = Get-Content -Raw -LiteralPath $resolvedRequestPath | ConvertFrom-Json
if ($request.schema -ne 'isochronon.bottom-layer-live-evidence-request.v1') {
  throw 'request schema must be isochronon.bottom-layer-live-evidence-request.v1'
}

$resolvedOutDir = Resolve-LiveTranscriptPath $OutDir $repoRoot
$transcriptPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-transcript.json'
$commandsTextPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-transcript.commands.txt'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null

$requiredArtifactByTarget = @{}
foreach ($target in @($request.targets)) {
  $requiredArtifactByTarget["$($target.target)"] = "$($target.required_artifact)"
}

$slots = @()
$index = 0
foreach ($command in @($request.commands)) {
  $slots += New-LiveTranscriptCommandSlot $index $command $requiredArtifactByTarget "$($request.completion_summary_path)"
  $index += 1
}

$commandsText = @(
  '# Generated by scripts/bottom-layer-live-evidence-transcript-template.ps1',
  '# Fill the transcript JSON after running the matching request commands. This file is a stable command-order aid only.',
  '# Commands marked expected_may_open_device_when_run=true can open NIC/raw-socket devices only when the operator executes them.'
) + (@($slots) | ForEach-Object { "$($_.index): $($_.command_text)" })
Set-LiveTranscriptUtf8NoBomContent $commandsTextPath (($commandsText -join [Environment]::NewLine) + [Environment]::NewLine)

$commandsTextSha = Get-LiveTranscriptFileHash $commandsTextPath
$slotDigestText = (@($slots | ForEach-Object {
      "$($_.index)|$($_.target)|$($_.phase)|$($_.name)|$($_.expected_may_open_device_when_run)|$($_.executed)|$($_.exit_code)|$($_.command_text)|$($_.stdout_sha256)|$($_.stderr_sha256)"
    }) -join "`n")
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-transcript.v1',
  'status=pending-operator-evidence',
  "request_sha256=$(Get-LiveTranscriptFileHash $resolvedRequestPath)",
  "request_digest=$($request.request_digest)",
  "operator=$Operator",
  "lab_id=$LabId",
  "command_slots=$slotDigestText",
  "commands_text_sha256=$commandsTextSha"
) -join "`n"

$transcript = [ordered]@{
  schema = 'isochronon.bottom-layer-live-evidence-transcript.v1'
  status = 'pending-operator-evidence'
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  transcript_path = $transcriptPath
  executes_live_io = $false
  may_open_device_now = $false
  live_execution_delegated_to_operator = $true
  operator = $Operator
  lab_id = $LabId
  request = [ordered]@{
    path = $resolvedRequestPath
    present = $true
    sha256 = Get-LiveTranscriptFileHash $resolvedRequestPath
    digest = "$($request.request_digest)"
    commands_text_path = "$($request.commands_text_path)"
    commands_text_sha256 = "$($request.commands_text_sha256)"
  }
  command_slots = @($slots)
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  artifacts = @(
    (New-LiveTranscriptArtifact 'bottom-layer live evidence request' $resolvedRequestPath),
    (New-LiveTranscriptArtifact 'transcript commands text' $commandsTextPath)
  )
  transcript_digest = Get-LiveTranscriptStringHash $digestText
  digest_source = $digestText
}

Set-LiveTranscriptUtf8NoBomContent $transcriptPath ($transcript | ConvertTo-Json -Depth 14)

Write-Output 'bottom_layer_live_evidence_transcript_template=PASS'
Write-Output "status=$($transcript.status)"
Write-Output "transcript_path=$transcriptPath"
Write-Output 'executes_live_io=false'
Write-Output "command_slot_count=$($slots.Count)"
Write-Output "digest=$($transcript.transcript_digest)"
