param(
  [ValidateSet('native')]
  [string]$Target = 'native',

  [ValidateSet('npcap', 'raw-socket', 'auto', 'both')]
  [string]$Adapter = 'npcap',

  [string]$OutDir = '_build\lockwire-native-readiness',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [int]$MinNpcapInterfaceCount = 1,
  [int]$MinRawSocketInterfaceCount = 0,
  [string]$ManifestPath = ''
)

$ErrorActionPreference = 'Stop'

function Get-ReadinessFileHash([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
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

function Get-ReadinessFileBytes([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Invoke-ReadinessPowerShell(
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
    exit_code = $exitCode
    stdout_path = $StdoutPath
    stdout_bytes = Get-ReadinessFileBytes $StdoutPath
    stdout_sha256 = Get-ReadinessFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-ReadinessFileBytes $StderrPath
    stderr_sha256 = Get-ReadinessFileHash $StderrPath
  }
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}
if ($MinNpcapInterfaceCount -lt 0) {
  throw '-MinNpcapInterfaceCount must be 0 or greater'
}
if ($MinRawSocketInterfaceCount -lt 0) {
  throw '-MinRawSocketInterfaceCount must be 0 or greater'
}

function Uses-ReadinessNpcap {
  return $Adapter -eq 'npcap' -or $Adapter -eq 'auto' -or $Adapter -eq 'both'
}

function Uses-ReadinessRawSocket {
  return $Adapter -eq 'raw-socket' -or $Adapter -eq 'auto' -or $Adapter -eq 'both'
}

$runnerPath = 'scripts\native-live-preflight.ps1'
$checkerPath = 'scripts\check-native-preflight-manifest.ps1'
if (-not (Test-Path -LiteralPath $runnerPath)) {
  throw "preflight runner not found: $runnerPath"
}
if (-not (Test-Path -LiteralPath $checkerPath)) {
  throw "manifest checker not found: $checkerPath"
}

New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
$resolvedManifestPath = if ($ManifestPath -eq '') {
  Join-Path $OutDir 'preflight-manifest.json'
} else {
  $ManifestPath
}
$runnerStdout = Join-Path $OutDir 'readiness-runner.stdout.txt'
$runnerStderr = Join-Path $OutDir 'readiness-runner.stderr.txt'
$checkerStdout = Join-Path $OutDir 'readiness-check.stdout.txt'
$checkerStderr = Join-Path $OutDir 'readiness-check.stderr.txt'
$summaryPath = Join-Path $OutDir 'readiness-summary.json'
$status = 'running'
$errorText = ''
$runnerRecord = $null
$checkerRecord = $null

$runnerArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  $runnerPath,
  '-Target',
  $Target,
  '-Adapter',
  $Adapter,
  '-OutDir',
  $OutDir,
  '-ManifestPath',
  $resolvedManifestPath,
  '-TimeoutMs',
  "$TimeoutMs",
  '-Attempts',
  "$Attempts",
  '-Filter',
  $Filter,
  '-Ethertype',
  $Ethertype,
  '-PayloadHex',
  $PayloadHex
)

$checkerArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  $checkerPath,
  '-ManifestPath',
  $resolvedManifestPath,
  '-RootDir',
  (Get-Location).ProviderPath,
  '-RequireNoLiveAttempt',
  '-RequireEnvironmentSnapshot',
  '-RequireUdpLoopbackSmoke'
)

$policyNames = @(
  'RequireNoLiveAttempt',
  'RequireEnvironmentSnapshot',
  'RequireUdpLoopbackSmoke'
)

if (Uses-ReadinessNpcap) {
  $checkerArgs += @(
  '-RequireNpcapInterfaceDiscovery',
  '-MinNpcapInterfaceCount',
  "$MinNpcapInterfaceCount",
  '-RequireNpcapNoLiveDryRuns'
  )
  $policyNames += @(
    'RequireNpcapInterfaceDiscovery',
    'RequireNpcapNoLiveDryRuns'
  )
}

if (Uses-ReadinessRawSocket) {
  $checkerArgs += @(
    '-RequireRawSocketInterfaceDiscovery',
    '-MinRawSocketInterfaceCount',
    "$MinRawSocketInterfaceCount",
    '-RequireRawSocketNoLiveDryRuns'
  )
  $policyNames += @(
    'RequireRawSocketInterfaceDiscovery',
    'RequireRawSocketNoLiveDryRuns'
  )
}

try {
  Write-Output "lockwire native no-live readiness gate target=$Target adapter=$Adapter out_dir=$OutDir"
  $runnerRecord = Invoke-ReadinessPowerShell 'native no-live preflight runner' $runnerArgs $runnerStdout $runnerStderr
  if ([int]$runnerRecord['exit_code'] -ne 0) {
    throw "preflight runner failed with exit code $($runnerRecord['exit_code'])"
  }
  $checkerRecord = Invoke-ReadinessPowerShell 'native preflight manifest checker' $checkerArgs $checkerStdout $checkerStderr
  if ([int]$checkerRecord['exit_code'] -ne 0) {
    throw "manifest checker failed with exit code $($checkerRecord['exit_code'])"
  }
  $status = 'passed'
} catch {
  $status = 'failed'
  $errorText = $_.Exception.Message
  throw
} finally {
  $summary = [ordered]@{
    schema = 'lockwire.native-readiness-gate.v1'
    generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
    status = $status
    error = $errorText
    target = $Target
    adapter = $Adapter
    out_dir = $OutDir
    manifest_path = $resolvedManifestPath
    summary_path = $summaryPath
    policies = $policyNames
    min_npcap_interface_count = $MinNpcapInterfaceCount
    min_raw_socket_interface_count = $MinRawSocketInterfaceCount
    runner = $runnerRecord
    checker = $checkerRecord
  }
  $summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding UTF8
  Write-Output "readiness_summary_path=$summaryPath"
  Write-Output "readiness_manifest_path=$resolvedManifestPath"
  if ($status -eq 'passed') {
    Write-Output 'readiness_gate=PASS'
  } else {
    Write-Output 'readiness_gate=FAIL'
  }
}
