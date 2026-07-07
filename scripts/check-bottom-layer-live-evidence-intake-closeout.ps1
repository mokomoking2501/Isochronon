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

# D77b thinned: this wrapper reads the closeout JSON and referenced transcript /
# completion summaries, then forwards digest facts to the MoonBit oracle.

$ErrorActionPreference = 'Stop'

function Resolve-LiveCloseoutCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Read-LiveCloseoutDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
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

$transcriptPath = Resolve-LiveCloseoutCheckPath "$($summary.transcript.path)" $RootDir
$completionPath = Resolve-LiveCloseoutCheckPath "$($summary.completion.path)" $RootDir
$transcriptDigest = Read-LiveCloseoutDigestField $transcriptPath 'transcript_digest'
$completionDigest = Read-LiveCloseoutDigestField $completionPath 'completion_digest'

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'intake-closeout',
  '--json-file', $resolvedSummaryPath,
  '--transcript-digest', $transcriptDigest,
  '--completion-digest', $completionDigest
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireComplete) { $oracleArgs += '--require-complete' }
if ($RequireBlocked) { $oracleArgs += '--require-blocked' }
if ($RequireTranscript) { $oracleArgs += '--require-transcript' }
if ($RequireCompletion) { $oracleArgs += '--require-completion' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "closeout_status=$($summary.closeout_status)"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "transcript_digest=$transcriptDigest"
Write-Output "completion_digest=$completionDigest"
Write-Output "digest=$($summary.closeout_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bottom_layer_live_evidence_intake_closeout_check=FAIL'
  exit 1
}

Write-Output 'bottom_layer_live_evidence_intake_closeout_check=PASS'
