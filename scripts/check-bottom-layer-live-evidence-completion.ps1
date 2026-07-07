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

# D77b thinned: this wrapper reads completion digest facts and delegates summary
# policy and digest-source correctness to lockwire/test/completion.

$ErrorActionPreference = 'Stop'

function Resolve-LiveCompletionCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-LiveCompletionCheckFileHash([string]$Path) {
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

function Read-LiveCompletionDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
}

function Get-LiveCompletionTargetHash([object[]]$Targets, [string]$TargetName, [string]$BaseDir) {
  $matches = @($Targets | Where-Object { "$($_.target)" -eq $TargetName })
  if ($matches.Count -eq 0) { return '' }
  $path = Resolve-LiveCompletionCheckPath "$($matches[0].path)" $BaseDir
  return Get-LiveCompletionCheckFileHash $path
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

$kitPath = Resolve-LiveCompletionCheckPath "$($summary.verification_kit.path)" $RootDir
$kitSha256 = Get-LiveCompletionCheckFileHash $kitPath
$kitDigest = Read-LiveCompletionDigestField $kitPath 'kit_digest'
$targets = @($summary.target_evidence)
$windowsSha256 = Get-LiveCompletionTargetHash $targets 'windows-npcap' $RootDir
$linuxSha256 = Get-LiveCompletionTargetHash $targets 'linux-raw' $RootDir
$stm32Sha256 = Get-LiveCompletionTargetHash $targets 'stm32-threadx' $RootDir

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'live-completion',
  '--json-file', $resolvedSummaryPath,
  '--verification-kit-sha256', $kitSha256,
  '--verification-kit-digest', $kitDigest,
  '--windows-npcap-summary-sha256', $windowsSha256,
  '--linux-raw-summary-sha256', $linuxSha256,
  '--stm32-threadx-board-sha256', $stm32Sha256
)
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireComplete) { $oracleArgs += '--require-complete' }
if ($RequireBlocked) { $oracleArgs += '--require-blocked' }
if ($RequireVerificationKit) { $oracleArgs += '--require-verification-kit' }
if ($RequireAllTargets) { $oracleArgs += '--require-all-targets' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "completion_status=$($summary.completion_status)"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "verification_kit_sha256=$kitSha256"
Write-Output "verification_kit_digest=$kitDigest"
Write-Output "windows_npcap_summary_sha256=$windowsSha256"
Write-Output "linux_raw_summary_sha256=$linuxSha256"
Write-Output "stm32_threadx_board_sha256=$stm32Sha256"
Write-Output "digest=$($summary.completion_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bottom_layer_live_evidence_completion_check=FAIL'
  exit 1
}

Write-Output 'bottom_layer_live_evidence_completion_check=PASS'
