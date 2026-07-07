param(
  [Parameter(Mandatory = $true)]
  [string]$TranscriptPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequirePendingTemplate,
  [switch]$RequireCompleteTranscript,
  [switch]$RequireRequest
)

# D77b thinned: this wrapper reads transcript/request digest facts and delegates
# schema, slot, request, and no-live policy to lockwire/test/transcript.

$ErrorActionPreference = 'Stop'

function Resolve-LiveTranscriptCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-LiveTranscriptCheckFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead((Resolve-Path -LiteralPath $Path).ProviderPath)
  try {
    $digest = $sha.ComputeHash($stream)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

function Read-LiveTranscriptDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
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

$requestPath = Resolve-LiveTranscriptCheckPath "$($transcript.request.path)" $RootDir
$requestCommandsTextPath = Resolve-LiveTranscriptCheckPath "$($transcript.request.commands_text_path)" $RootDir
$requestSha256 = Get-LiveTranscriptCheckFileHash $requestPath
$requestDigest = Read-LiveTranscriptDigestField $requestPath 'request_digest'
$requestCommandsTextSha256 = Get-LiveTranscriptCheckFileHash $requestCommandsTextPath

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'live-transcript',
  '--json-file', $resolvedTranscriptPath,
  '--request-sha256', $requestSha256,
  '--request-digest', $requestDigest,
  '--request-commands-text-sha256', $requestCommandsTextSha256
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequirePendingTemplate) { $oracleArgs += '--require-pending-template' }
if ($RequireCompleteTranscript) { $oracleArgs += '--require-complete-transcript' }
if ($RequireRequest) { $oracleArgs += '--require-request' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "status=$($transcript.status)"
Write-Output "command_slot_count=$(@($transcript.command_slots).Count)"
Write-Output "request_sha256=$requestSha256"
Write-Output "request_digest=$requestDigest"
Write-Output "request_commands_text_sha256=$requestCommandsTextSha256"
Write-Output "digest=$($transcript.transcript_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bottom_layer_live_evidence_transcript_check=FAIL'
  exit 1
}

Write-Output 'bottom_layer_live_evidence_transcript_check=PASS'
