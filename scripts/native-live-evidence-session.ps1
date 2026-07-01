param(
  [string]$OutDir = '_build\lockwire-live-evidence-session',
  [string]$InterfaceName = '',
  [ValidateSet('npcap', 'raw-socket')]
  [string]$Adapter = 'npcap',
  [ValidateSet('send-capture', 'capture-only', 'send-only')]
  [string]$Mode = 'send-capture',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [int]$MinNpcapInterfaceCount = 1,
  [int]$MinRawSocketInterfaceCount = 0,
  [switch]$RequireReady,
  [switch]$AllowUnlistedInterface,
  [switch]$SkipPcapArtifacts,
  [switch]$SkipTShark
)

$ErrorActionPreference = 'Stop'

function Resolve-SessionOutputPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-SessionFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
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

function Get-SessionFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-SessionArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-SessionFileBytes $Path
    sha256 = Get-SessionFileHash $Path
  }
}

function Invoke-SessionPowerShell(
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
    executes_live_io = $false
    stdout_path = $StdoutPath
    stdout_bytes = Get-SessionFileBytes $StdoutPath
    stdout_sha256 = Get-SessionFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-SessionFileBytes $StderrPath
    stderr_sha256 = Get-SessionFileHash $StderrPath
    args = @($ProcessArgs)
  }
}

function Read-SessionJsonOrNull([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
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
if ($AllowUnlistedInterface -and $RequireReady) {
  throw '-AllowUnlistedInterface and -RequireReady are intentionally separate; ready sessions require a discovered interface'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-SessionOutputPath $OutDir $repoRoot
$bundleOutDir = Join-Path $resolvedOutDir 'bundle'
$guardedOutDir = Join-Path $resolvedOutDir 'guarded-run'
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'native-live-evidence-session-summary.json'
$bundleSummaryPath = Join-Path $bundleOutDir 'bundle-summary.json'
$guardedSummaryPath = Join-Path $guardedOutDir 'guarded-live-run-summary.json'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $bundleOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $guardedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$modeCaptures = $Mode -eq 'send-capture' -or $Mode -eq 'capture-only'
$requirePcapArtifactChecks = if ($Adapter -eq 'raw-socket') {
  $Mode -eq 'send-capture' -and (-not $SkipPcapArtifacts)
} else {
  $modeCaptures -and (-not $SkipPcapArtifacts)
}
$requirePcapTSharkChecks = if ($Adapter -eq 'raw-socket') {
  $Mode -eq 'send-capture' -and (-not $SkipTShark)
} else {
  $modeCaptures -and (-not $SkipTShark)
}

$bundleArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-live-evidence-bundle.ps1',
  '-OutDir',
  $bundleOutDir,
  '-Adapter',
  $Adapter,
  '-Mode',
  $Mode,
  '-TimeoutMs',
  "$TimeoutMs",
  '-Attempts',
  "$Attempts",
  '-Filter',
  $Filter,
  '-Ethertype',
  $Ethertype,
  '-PayloadHex',
  $PayloadHex,
  '-MinNpcapInterfaceCount',
  "$MinNpcapInterfaceCount",
  '-MinRawSocketInterfaceCount',
  "$MinRawSocketInterfaceCount"
)
if ($InterfaceName -ne '') {
  $bundleArgs += @('-InterfaceName', $InterfaceName)
}
if ($RequireReady) {
  $bundleArgs += '-RequireReady'
}
if ($AllowUnlistedInterface) {
  $bundleArgs += '-AllowUnlistedInterface'
}
if ($SkipPcapArtifacts) {
  $bundleArgs += '-SkipPcapArtifacts'
}
if ($SkipTShark) {
  $bundleArgs += '-SkipTShark'
}

$bundleCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-bundle.ps1',
  '-BundleSummaryPath',
  $bundleSummaryPath,
  '-RootDir',
  $repoRoot
)
if ($RequireReady) {
  $bundleCheckArgs += '-RequireReady'
}
if ($AllowUnlistedInterface) {
  $bundleCheckArgs += '-AllowUnlistedInterface'
}
if ($requirePcapArtifactChecks) {
  $bundleCheckArgs += '-RequirePcapArtifactChecks'
}
if ($requirePcapTSharkChecks) {
  $bundleCheckArgs += '-RequirePcapTSharkChecks'
}

$guardedArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\run-native-live-evidence-bundle.ps1',
  '-BundleSummaryPath',
  $bundleSummaryPath,
  '-OutDir',
  $guardedOutDir
)
if ($RequireReady) {
  $guardedArgs += '-RequireReady'
}
if ($AllowUnlistedInterface) {
  $guardedArgs += '-AllowUnlistedInterface'
}
if ($requirePcapArtifactChecks) {
  $guardedArgs += '-RequirePcapArtifactChecks'
}
if ($requirePcapTSharkChecks) {
  $guardedArgs += '-RequirePcapTSharkChecks'
}

$guardedCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-guarded-run.ps1',
  '-GuardedRunSummaryPath',
  $guardedSummaryPath,
  '-RootDir',
  $repoRoot,
  '-RequireNoLiveExecution'
)
if ($RequireReady) {
  $guardedCheckArgs += '-RequireReadyBundle'
}
if ($requirePcapArtifactChecks) {
  $guardedCheckArgs += '-RequirePcapArtifactChecks'
}
if ($requirePcapTSharkChecks) {
  $guardedCheckArgs += '-RequirePcapTSharkChecks'
}

$commands = @()
$pipelineStatus = 'running'
$errorText = ''
$originalLocation = (Get-Location).ProviderPath

try {
  Push-Location $repoRoot

  $commands += Invoke-SessionPowerShell `
    'native live evidence bundle' `
    $bundleArgs `
    (Join-Path $logsDir 'bundle.stdout.txt') `
    (Join-Path $logsDir 'bundle.stderr.txt')
  if ([int]$commands[-1]['exit_code'] -ne 0) {
    throw "native live evidence bundle failed with exit code $($commands[-1]['exit_code'])"
  }

  $commands += Invoke-SessionPowerShell `
    'native live evidence bundle checker' `
    $bundleCheckArgs `
    (Join-Path $logsDir 'bundle-check.stdout.txt') `
    (Join-Path $logsDir 'bundle-check.stderr.txt')
  if ([int]$commands[-1]['exit_code'] -ne 0) {
    throw "native live evidence bundle checker failed with exit code $($commands[-1]['exit_code'])"
  }

  $commands += Invoke-SessionPowerShell `
    'native guarded live evidence dry-run' `
    $guardedArgs `
    (Join-Path $logsDir 'guarded-run.stdout.txt') `
    (Join-Path $logsDir 'guarded-run.stderr.txt')
  if ([int]$commands[-1]['exit_code'] -ne 0) {
    throw "native guarded live evidence dry-run failed with exit code $($commands[-1]['exit_code'])"
  }

  $commands += Invoke-SessionPowerShell `
    'native guarded live evidence checker' `
    $guardedCheckArgs `
    (Join-Path $logsDir 'guarded-check.stdout.txt') `
    (Join-Path $logsDir 'guarded-check.stderr.txt')
  if ([int]$commands[-1]['exit_code'] -ne 0) {
    throw "native guarded live evidence checker failed with exit code $($commands[-1]['exit_code'])"
  }

  $pipelineStatus = 'passed'
} catch {
  $pipelineStatus = 'failed'
  $errorText = $_.Exception.Message
} finally {
  if ((Get-Location).ProviderPath -ne $originalLocation) {
    Pop-Location
  }
}

$bundle = Read-SessionJsonOrNull $bundleSummaryPath
$guarded = Read-SessionJsonOrNull $guardedSummaryPath
$sessionStatus = if ($pipelineStatus -eq 'passed') {
  if ($null -ne $bundle) {
    "$($bundle.status)"
  } else {
    'failed'
  }
} else {
  'failed'
}

$summary = [ordered]@{
  schema = 'lockwire.native-live-evidence-session.v1'
  generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
  status = $sessionStatus
  pipeline_status = $pipelineStatus
  error = $errorText
  executes_live_io = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  adapter = $Adapter
  mode = $Mode
  selected_interface = if ($null -ne $bundle) { "$($bundle.selected_interface)" } else { $InterfaceName }
  selected_interface_known = if ($null -ne $bundle) { [bool]$bundle.selected_interface_known } else { $false }
  candidate_interface_count = if ($null -ne $bundle) { [int]$bundle.candidate_interface_count } else { 0 }
  ready_to_execute_live_plan = if ($null -ne $bundle) { [bool]$bundle.ready_to_execute_live_plan } else { $false }
  require_ready = [bool]$RequireReady
  allow_unlisted_interface = [bool]$AllowUnlistedInterface
  policy = [ordered]@{
    require_pcap_artifact_checks = $requirePcapArtifactChecks
    require_pcap_tshark_checks = $requirePcapTSharkChecks
    min_npcap_interface_count = $MinNpcapInterfaceCount
    min_raw_socket_interface_count = $MinRawSocketInterfaceCount
  }
  bundle = [ordered]@{
    out_dir = $bundleOutDir
    summary_path = $bundleSummaryPath
    status = if ($null -ne $bundle) { "$($bundle.status)" } else { '' }
    pipeline_status = if ($null -ne $bundle) { "$($bundle.pipeline_status)" } else { '' }
    executes_live_io = if ($null -ne $bundle) { [bool]$bundle.executes_live_io } else { $false }
  }
  guarded_run = [ordered]@{
    out_dir = $guardedOutDir
    summary_path = $guardedSummaryPath
    status = if ($null -ne $guarded) { "$($guarded.status)" } else { '' }
    mode = if ($null -ne $guarded) { "$($guarded.mode)" } else { '' }
    executes_live_io = if ($null -ne $guarded) { [bool]$guarded.executes_live_io } else { $false }
    planned_command_count = if ($null -ne $guarded) { [int]$guarded.planned_command_count } else { 0 }
  }
  commands = @($commands)
  artifacts = @(
    (New-SessionArtifact 'bundle_summary' $bundleSummaryPath)
    (New-SessionArtifact 'guarded_run_summary' $guardedSummaryPath)
    (New-SessionArtifact 'session_bundle_stdout' (Join-Path $logsDir 'bundle.stdout.txt'))
    (New-SessionArtifact 'session_bundle_stderr' (Join-Path $logsDir 'bundle.stderr.txt'))
    (New-SessionArtifact 'session_bundle_check_stdout' (Join-Path $logsDir 'bundle-check.stdout.txt'))
    (New-SessionArtifact 'session_bundle_check_stderr' (Join-Path $logsDir 'bundle-check.stderr.txt'))
    (New-SessionArtifact 'session_guarded_run_stdout' (Join-Path $logsDir 'guarded-run.stdout.txt'))
    (New-SessionArtifact 'session_guarded_run_stderr' (Join-Path $logsDir 'guarded-run.stderr.txt'))
    (New-SessionArtifact 'session_guarded_check_stdout' (Join-Path $logsDir 'guarded-check.stdout.txt'))
    (New-SessionArtifact 'session_guarded_check_stderr' (Join-Path $logsDir 'guarded-check.stderr.txt'))
  )
}

$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "native_live_evidence_session_summary_path=$summaryPath"
Write-Output "native_live_evidence_session_status=$sessionStatus"
Write-Output "native_live_evidence_session_pipeline_status=$pipelineStatus"
Write-Output 'native_live_evidence_session_executes_live_io=false'
Write-Output "bundle_status=$($summary.bundle.status)"
Write-Output "guarded_run_status=$($summary.guarded_run.status)"
Write-Output "guarded_run_mode=$($summary.guarded_run.mode)"
Write-Output "candidate_interface_count=$($summary.candidate_interface_count)"
Write-Output "ready_to_execute_live_plan=$($summary.ready_to_execute_live_plan)"

if ($pipelineStatus -ne 'passed') {
  exit 1
}
