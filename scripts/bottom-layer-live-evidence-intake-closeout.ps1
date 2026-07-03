param(
  [Parameter(Mandatory = $true)]
  [string]$TranscriptPath,

  [Parameter(Mandatory = $true)]
  [string]$CompletionSummaryPath,

  [string]$OutDir = '_build\bottom-layer-live-evidence-intake-closeout'
)

$ErrorActionPreference = 'Stop'

function Resolve-LiveCloseoutPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveCloseoutSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveCloseoutStringHash([string]$Text) {
  return Get-LiveCloseoutSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveCloseoutFileHash([string]$Path) {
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

function Get-LiveCloseoutFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-LiveCloseoutArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-LiveCloseoutCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-LiveCloseoutArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-LiveCloseoutArg $_ })
  return $parts -join ' '
}

function Set-LiveCloseoutUtf8NoBomContent([string]$Path, [string]$Text) {
  $encoding = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Invoke-LiveCloseoutPowerShell(
  [string]$Name,
  [string[]]$ProcessArgs,
  [string]$StdoutPath,
  [string]$StderrPath
) {
  Write-Host "## $Name"
  Write-Host ("powershell " + ($ProcessArgs -join ' '))
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  $exitCode = $LASTEXITCODE
  return [ordered]@{
    name = $Name
    executable = 'powershell'
    args = $ProcessArgs
    command_text = Format-LiveCloseoutCommand 'powershell' $ProcessArgs
    exit_code = $exitCode
    stdout_path = $StdoutPath
    stdout_bytes = Get-LiveCloseoutFileBytes $StdoutPath
    stdout_sha256 = Get-LiveCloseoutFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-LiveCloseoutFileBytes $StderrPath
    stderr_sha256 = Get-LiveCloseoutFileHash $StderrPath
  }
}

function New-LiveCloseoutArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-LiveCloseoutFileBytes $Path
    sha256 = Get-LiveCloseoutFileHash $Path
  }
}

if (-not (Test-Path -LiteralPath $TranscriptPath)) {
  throw "bottom-layer live evidence transcript not found: $TranscriptPath"
}
if (-not (Test-Path -LiteralPath $CompletionSummaryPath)) {
  throw "bottom-layer live evidence completion summary not found: $CompletionSummaryPath"
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedTranscriptPath = (Resolve-Path -LiteralPath (Resolve-LiveCloseoutPath $TranscriptPath $repoRoot)).ProviderPath
$resolvedCompletionPath = (Resolve-Path -LiteralPath (Resolve-LiveCloseoutPath $CompletionSummaryPath $repoRoot)).ProviderPath
$resolvedOutDir = Resolve-LiveCloseoutPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-intake-closeout.json'
$commandsTextPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-intake-closeout.commands.txt'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$transcript = Get-Content -Raw -LiteralPath $resolvedTranscriptPath | ConvertFrom-Json
$completion = Get-Content -Raw -LiteralPath $resolvedCompletionPath | ConvertFrom-Json
$request = $null
if ($transcript.request -and [bool]$transcript.request.present -and (Test-Path -LiteralPath "$($transcript.request.path)")) {
  $request = Get-Content -Raw -LiteralPath "$($transcript.request.path)" | ConvertFrom-Json
}

$transcriptModeArg = if ("$($transcript.status)" -eq 'complete-transcript') { '-RequireCompleteTranscript' } else { '-RequirePendingTemplate' }
$completionModeArg = if ("$($completion.completion_status)" -eq 'complete') { '-RequireComplete' } else { '-RequireBlocked' }

$commandsText = @(
  '# Generated by scripts/bottom-layer-live-evidence-intake-closeout.ps1',
  '# This command checks existing transcript/completion artifacts only. It does not open NICs, run Linux raw sockets, compile STM32/ThreadX, or execute provider live I/O.'
)
$commands = @()

Push-Location $repoRoot
try {
  $transcriptArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-bottom-layer-live-evidence-transcript.ps1',
    '-TranscriptPath',
    $resolvedTranscriptPath,
    '-RequireNoLiveExecution',
    $transcriptModeArg,
    '-RequireRequest'
  )
  $commandsText += Format-LiveCloseoutCommand 'powershell' $transcriptArgs
  $commands += Invoke-LiveCloseoutPowerShell 'bottom-layer live evidence transcript checker' $transcriptArgs (Join-Path $logsDir 'transcript-check.stdout.txt') (Join-Path $logsDir 'transcript-check.stderr.txt')

  $completionArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-bottom-layer-live-evidence-completion.ps1',
    '-SummaryPath',
    $resolvedCompletionPath,
    '-RequireNoLiveExecution',
    '-RequireVerificationKit',
    $completionModeArg
  )
  if ("$($completion.completion_status)" -eq 'complete') {
    $completionArgs += '-RequireAllTargets'
  }
  $commandsText += Format-LiveCloseoutCommand 'powershell' $completionArgs
  $commands += Invoke-LiveCloseoutPowerShell 'bottom-layer live evidence completion checker' $completionArgs (Join-Path $logsDir 'completion-check.stdout.txt') (Join-Path $logsDir 'completion-check.stderr.txt')
} finally {
  Pop-Location
}

Set-LiveCloseoutUtf8NoBomContent $commandsTextPath (($commandsText -join [Environment]::NewLine) + [Environment]::NewLine)

$expectedCompletionFromRequest = if ($null -ne $request) { "$($request.completion_summary_path)" } else { '' }
$expectedCompletionResolved = if (-not [string]::IsNullOrWhiteSpace($expectedCompletionFromRequest)) {
  Resolve-LiveCloseoutPath $expectedCompletionFromRequest $repoRoot
} else {
  ''
}
$expectedCompletionMatches = -not [string]::IsNullOrWhiteSpace($expectedCompletionResolved) -and (Test-Path -LiteralPath $expectedCompletionResolved) -and ((Resolve-Path -LiteralPath $expectedCompletionResolved).ProviderPath -eq $resolvedCompletionPath)
$allChecksPass = (@($commands | Where-Object { [int]$_.exit_code -ne 0 }).Count -eq 0)
$closeoutStatus = if (-not $allChecksPass -or -not $expectedCompletionMatches) {
  'failed'
} elseif ("$($transcript.status)" -eq 'complete-transcript' -and "$($completion.completion_status)" -eq 'complete') {
  'complete'
} else {
  'blocked-missing-live-evidence'
}

$commandsTextSha = Get-LiveCloseoutFileHash $commandsTextPath
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-intake-closeout.v1',
  "closeout_status=$closeoutStatus",
  "transcript_sha256=$(Get-LiveCloseoutFileHash $resolvedTranscriptPath)",
  "transcript_digest=$($transcript.transcript_digest)",
  "transcript_status=$($transcript.status)",
  "completion_sha256=$(Get-LiveCloseoutFileHash $resolvedCompletionPath)",
  "completion_digest=$($completion.completion_digest)",
  "completion_status=$($completion.completion_status)",
  "expected_completion_matches=$expectedCompletionMatches",
  "commands_text_sha256=$commandsTextSha"
) -join "`n"

$summary = [ordered]@{
  schema = 'isochronon.bottom-layer-live-evidence-intake-closeout.v1'
  closeout_status = $closeoutStatus
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  executes_live_io = $false
  may_open_device_now = $false
  live_execution_delegated_to_operator = $true
  live_evidence_verified = ($closeoutStatus -eq 'complete')
  transcript = [ordered]@{
    path = $resolvedTranscriptPath
    present = $true
    sha256 = Get-LiveCloseoutFileHash $resolvedTranscriptPath
    digest = "$($transcript.transcript_digest)"
    status = "$($transcript.status)"
    check_command_name = "$($commands[0].name)"
    check_exit_code = [int]$commands[0].exit_code
  }
  completion = [ordered]@{
    path = $resolvedCompletionPath
    present = $true
    sha256 = Get-LiveCloseoutFileHash $resolvedCompletionPath
    digest = "$($completion.completion_digest)"
    status = "$($completion.completion_status)"
    check_command_name = "$($commands[1].name)"
    check_exit_code = [int]$commands[1].exit_code
  }
  alignment = [ordered]@{
    request_path = if ($null -ne $request) { "$($transcript.request.path)" } else { '' }
    request_digest = if ($null -ne $request) { "$($request.request_digest)" } else { '' }
    expected_completion_summary_path = $expectedCompletionFromRequest
    expected_completion_summary_resolved_path = $expectedCompletionResolved
    completion_summary_path_matches_request = $expectedCompletionMatches
  }
  commands = @($commands)
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  artifacts = @(
    (New-LiveCloseoutArtifact 'bottom-layer live evidence transcript' $resolvedTranscriptPath),
    (New-LiveCloseoutArtifact 'bottom-layer live evidence completion summary' $resolvedCompletionPath),
    (New-LiveCloseoutArtifact 'intake closeout commands text' $commandsTextPath)
  )
  closeout_digest = Get-LiveCloseoutStringHash $digestText
  digest_source = $digestText
}

Set-LiveCloseoutUtf8NoBomContent $summaryPath ($summary | ConvertTo-Json -Depth 12)

Write-Output 'bottom_layer_live_evidence_intake_closeout=PASS'
Write-Output "closeout_status=$closeoutStatus"
Write-Output "summary_path=$summaryPath"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "digest=$($summary.closeout_digest)"

if ($closeoutStatus -eq 'failed') {
  exit 1
}
