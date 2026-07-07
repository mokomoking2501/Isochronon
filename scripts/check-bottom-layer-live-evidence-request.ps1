param(
  [Parameter(Mandatory = $true)]
  [string]$RequestPath,

  [string]$RootDir = '',
  [switch]$RequireVerificationKit,
  [switch]$RequireNoLiveExecution,
  [switch]$RequireAllTargets,
  [switch]$RequireCompletionCommand
)

# D77b thinned: this wrapper reads the request JSON, commands text, and
# verification kit digest facts, then delegates correctness to MoonBit.

$ErrorActionPreference = 'Stop'

function Resolve-LiveRequestCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $BaseDir $Path
}

function Get-LiveRequestCheckFileHash([string]$Path) {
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

function Read-LiveRequestDigestField([string]$Path, [string]$FieldName) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return ''
  }
  $json = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
  $value = $json.$FieldName
  if ($null -eq $value) { return '' }
  return "$value"
}

if (-not (Test-Path -LiteralPath $RequestPath)) {
  throw "bottom-layer live evidence request not found: $RequestPath"
}

$resolvedRequestPath = (Resolve-Path -LiteralPath $RequestPath).ProviderPath
$request = Get-Content -Raw -LiteralPath $resolvedRequestPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($request.workspace_root -and "$($request.workspace_root)" -ne '') {
    $RootDir = "$($request.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$kitPath = Resolve-LiveRequestCheckPath "$($request.verification_kit.path)" $RootDir
$commandsTextPath = Resolve-LiveRequestCheckPath "$($request.commands_text_path)" $RootDir
$kitSha256 = Get-LiveRequestCheckFileHash $kitPath
$kitDigest = Read-LiveRequestDigestField $kitPath 'kit_digest'
$commandsTextSha256 = Get-LiveRequestCheckFileHash $commandsTextPath

$oracleArgs = @(
  'run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'live-request',
  '--json-file', $resolvedRequestPath,
  '--verification-kit-sha256', $kitSha256,
  '--verification-kit-digest', $kitDigest,
  '--commands-text-sha256', $commandsTextSha256
)
if ($RequireVerificationKit) { $oracleArgs += '--require-verification-kit' }
if ($RequireNoLiveExecution) { $oracleArgs += '--require-no-live' }
if ($RequireAllTargets) { $oracleArgs += '--require-all-targets' }
if ($RequireCompletionCommand) { $oracleArgs += '--require-completion-command' }

$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
foreach ($line in @($oracleOutput)) { Write-Output $line }

Write-Output "target_count=$(@($request.targets).Count)"
Write-Output "command_count=$(@($request.commands).Count)"
Write-Output "verification_kit_sha256=$kitSha256"
Write-Output "verification_kit_digest=$kitDigest"
Write-Output "commands_text_sha256=$commandsTextSha256"
Write-Output "digest=$($request.request_digest)"

if ($oracleExitCode -ne 0) {
  Write-Output 'bottom_layer_live_evidence_request_check=FAIL'
  exit 1
}

Write-Output 'bottom_layer_live_evidence_request_check=PASS'
