param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveAttempt,
  [switch]$RequireLiveAttempt,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks,
  [switch]$RequireUdpLoopbackSmoke,
  [switch]$RequireNpcapInterfaceDiscovery,
  [switch]$RequireNpcapNoLiveDryRuns,
  [int]$MinNpcapInterfaceCount = 1,
  [switch]$RequireRawSocketInterfaceDiscovery,
  [switch]$RequireRawSocketNoLiveDryRuns,
  [int]$MinRawSocketInterfaceCount = 0,
  [switch]$RequireEnvironmentSnapshot,
  [switch]$RequireLiveEvidenceFields,
  [switch]$AllowFailedCommands
)

# D77 thinned: keeps only external actions (read manifest JSON, resolve paths,
# compute SHA256). Schema/status/policy validation delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `moon run oracle-check --oracle
# native-preflight-manifest`. Oracle correctness covered by `moon test` fixtures.

$ErrorActionPreference = 'Stop'

function Resolve-PreflightEvidencePath([string]$Path) {
  if ($Path -eq '') { return '' }
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return Join-Path $RootDir $Path
}

function Get-PreflightEvidenceHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
  $resolved = Resolve-PreflightEvidencePath $Path
  if (-not (Test-Path -LiteralPath $resolved)) { return $null }
  $resolved = (Resolve-Path -LiteralPath $resolved).ProviderPath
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

if (-not (Test-Path -LiteralPath $ManifestPath)) {
  throw "Preflight manifest not found: $ManifestPath"
}

$manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-preflight-manifest',
  '--json-file', $ManifestPath)
if ($RequireNoLiveAttempt) { $oracleArgs += '--require-no-live-attempt' }
if ($RequireLiveAttempt) { $oracleArgs += '--require-live-attempt' }
if ($AllowFailedCommands) { $oracleArgs += '--allow-failed-commands' }
if ($RequireUdpLoopbackSmoke) { $oracleArgs += '--require-udp-loopback-smoke' }
if ($RequireNpcapInterfaceDiscovery) { $oracleArgs += '--require-npcap-interface-discovery' }
if ($RequireNpcapNoLiveDryRuns) { $oracleArgs += '--require-npcap-no-live-dry-runs' }
if ($RequireRawSocketInterfaceDiscovery) { $oracleArgs += '--require-raw-socket-interface-discovery' }
if ($RequireRawSocketNoLiveDryRuns) { $oracleArgs += '--require-raw-socket-no-live-dry-runs' }
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

# Emit manifest summary facts (external collection); PASS/FAIL owned by oracle.
Write-Output "manifest_status=$($manifest.status)"
Write-Output "manifest_run_status=$($manifest.run_status)"
Write-Output "manifest_target=$($manifest.target)"
Write-Output "manifest_adapter=$($manifest.adapter)"

if ($oracleExitCode -ne 0) {
  Write-Output 'preflight_manifest_check=FAIL'
  exit 1
}
Write-Output 'preflight_manifest_check=PASS'
