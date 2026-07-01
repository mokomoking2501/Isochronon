param(
  [string]$OutDir = '_build\lockwire-live-evidence-bundle',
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

function Resolve-BundleOutputPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-BundleFileHash([string]$Path) {
  if ($Path -eq '' -or -not (Test-Path -LiteralPath $Path)) {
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

function Get-BundleFileBytes([string]$Path) {
  if ($Path -eq '' -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-BundleArtifact([string]$Label, [string]$Path) {
  $present = $Path -ne '' -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-BundleFileBytes $Path
    sha256 = Get-BundleFileHash $Path
  }
}

function Invoke-BundlePowerShell(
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
    stdout_bytes = Get-BundleFileBytes $StdoutPath
    stdout_sha256 = Get-BundleFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-BundleFileBytes $StderrPath
    stderr_sha256 = Get-BundleFileHash $StderrPath
  }
}

function Read-BundleJsonOrNull([string]$Path) {
  if ($Path -eq '' -or -not (Test-Path -LiteralPath $Path)) {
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

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-BundleOutputPath $OutDir $repoRoot
$readinessOutDir = Join-Path $resolvedOutDir 'readiness'
$liveOutDir = Join-Path $resolvedOutDir 'live'
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'bundle-summary.json'
$readinessSummaryPath = Join-Path $readinessOutDir 'readiness-summary.json'
$readinessManifestPath = Join-Path $readinessOutDir 'preflight-manifest.json'
$planPath = Join-Path (Join-Path $liveOutDir 'plans') 'live-evidence-plan.json'
$commandTextPath = Join-Path (Join-Path $liveOutDir 'plans') 'live-evidence-plan.commands.txt'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $readinessOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $liveOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$readinessStdout = Join-Path $logsDir 'readiness-gate.stdout.txt'
$readinessStderr = Join-Path $logsDir 'readiness-gate.stderr.txt'
$planStdout = Join-Path $logsDir 'live-evidence-plan.stdout.txt'
$planStderr = Join-Path $logsDir 'live-evidence-plan.stderr.txt'
$checkStdout = Join-Path $logsDir 'live-evidence-plan-check.stdout.txt'
$checkStderr = Join-Path $logsDir 'live-evidence-plan-check.stderr.txt'

$readinessArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-readiness-gate.ps1',
  '-Adapter',
  $Adapter,
  '-OutDir',
  $readinessOutDir,
  '-ManifestPath',
  $readinessManifestPath,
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

$planArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-live-evidence-plan.ps1',
  '-Adapter',
  $Adapter,
  '-ReadinessOutDir',
  $readinessOutDir,
  '-ReadinessSummaryPath',
  $readinessSummaryPath,
  '-ManifestPath',
  $readinessManifestPath,
  '-LiveOutDir',
  $liveOutDir,
  '-PlanPath',
  $planPath,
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
  $PayloadHex
)
if ($InterfaceName -ne '') {
  $planArgs += @('-InterfaceName', $InterfaceName)
}
if ($SkipPcapArtifacts) {
  $planArgs += '-SkipPcapArtifacts'
}
if ($SkipTShark) {
  $planArgs += '-SkipTShark'
}

$checkArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-plan.ps1',
  '-PlanPath',
  $planPath,
  '-RootDir',
  $repoRoot
)
if ($RequireReady) {
  $checkArgs += '-RequireReady'
}
if ($AllowUnlistedInterface) {
  $checkArgs += '-AllowUnlistedInterface'
}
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
if ($requirePcapArtifactChecks) {
  $checkArgs += '-RequirePcapArtifactChecks'
}
if ($requirePcapTSharkChecks) {
  $checkArgs += '-RequirePcapTSharkChecks'
}

$pipelineStatus = 'running'
$bundleStatus = 'running'
$errorText = ''
$readinessRecord = $null
$planRecord = $null
$checkRecord = $null
$originalLocation = (Get-Location).ProviderPath

try {
  Push-Location $repoRoot
  $readinessRecord = Invoke-BundlePowerShell 'native no-live readiness gate' $readinessArgs $readinessStdout $readinessStderr
  if ([int]$readinessRecord['exit_code'] -ne 0) {
    throw "readiness gate failed with exit code $($readinessRecord['exit_code'])"
  }

  $planRecord = Invoke-BundlePowerShell 'native live evidence plan' $planArgs $planStdout $planStderr
  if ([int]$planRecord['exit_code'] -ne 0) {
    throw "live evidence plan failed with exit code $($planRecord['exit_code'])"
  }

  $checkRecord = Invoke-BundlePowerShell 'native live evidence plan checker' $checkArgs $checkStdout $checkStderr
  if ([int]$checkRecord['exit_code'] -ne 0) {
    throw "live evidence plan checker failed with exit code $($checkRecord['exit_code'])"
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

$plan = Read-BundleJsonOrNull $planPath
$readinessSummary = Read-BundleJsonOrNull $readinessSummaryPath
$readinessManifest = Read-BundleJsonOrNull $readinessManifestPath

if ($pipelineStatus -eq 'passed' -and $null -ne $plan) {
  $bundleStatus = "$($plan.status)"
} else {
  $bundleStatus = 'failed'
}

$summary = [ordered]@{
  schema = 'lockwire.native-live-evidence-bundle.v1'
  generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
  status = $bundleStatus
  pipeline_status = $pipelineStatus
  error = $errorText
  executes_live_io = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  adapter = $Adapter
  mode = $Mode
  selected_interface = if ($null -ne $plan) { "$($plan.selected_interface)" } else { $InterfaceName }
  selected_interface_known = if ($null -ne $plan) { [bool]$plan.selected_interface_known } else { $false }
  candidate_interface_count = if ($null -ne $plan) { @($plan.candidate_interfaces).Count } else { 0 }
  ready_to_execute_live_plan = $pipelineStatus -eq 'passed' -and $null -ne $plan -and "$($plan.status)" -eq 'ready'
  require_ready = [bool]$RequireReady
  allow_unlisted_interface = [bool]$AllowUnlistedInterface
  policy = [ordered]@{
    require_pcap_artifact_checks = $requirePcapArtifactChecks
    require_pcap_tshark_checks = $requirePcapTSharkChecks
    min_npcap_interface_count = $MinNpcapInterfaceCount
    min_raw_socket_interface_count = $MinRawSocketInterfaceCount
  }
  readiness = [ordered]@{
    out_dir = $readinessOutDir
    status = if ($null -ne $readinessSummary) { "$($readinessSummary.status)" } else { '' }
    manifest_run_status = if ($null -ne $readinessManifest) { "$($readinessManifest.run_status)" } else { '' }
    live_attempt_permitted = if ($null -ne $readinessManifest) { [bool]$readinessManifest.live_attempt_permitted } else { $false }
  }
  live_plan = [ordered]@{
    out_dir = $liveOutDir
    status = if ($null -ne $plan) { "$($plan.status)" } else { '' }
    path = $planPath
    command_text_path = $commandTextPath
    live_manifest_path = if ($null -ne $plan) { "$($plan.live_manifest_path)" } else { Join-Path $liveOutDir 'preflight-manifest.json' }
  }
  commands = @($readinessRecord, $planRecord, $checkRecord) | Where-Object { $null -ne $_ }
  artifacts = @(
    (New-BundleArtifact 'readiness_summary' $readinessSummaryPath)
    (New-BundleArtifact 'readiness_manifest' $readinessManifestPath)
    (New-BundleArtifact 'live_evidence_plan' $planPath)
    (New-BundleArtifact 'live_evidence_commands' $commandTextPath)
    (New-BundleArtifact 'readiness_gate_stdout' $readinessStdout)
    (New-BundleArtifact 'readiness_gate_stderr' $readinessStderr)
    (New-BundleArtifact 'live_evidence_plan_stdout' $planStdout)
    (New-BundleArtifact 'live_evidence_plan_stderr' $planStderr)
    (New-BundleArtifact 'live_evidence_plan_check_stdout' $checkStdout)
    (New-BundleArtifact 'live_evidence_plan_check_stderr' $checkStderr)
  )
}

$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "bundle_summary_path=$summaryPath"
Write-Output "bundle_status=$bundleStatus"
Write-Output "bundle_pipeline_status=$pipelineStatus"
Write-Output 'bundle_executes_live_io=false'
Write-Output "readiness_status=$($summary.readiness.status)"
Write-Output "plan_status=$($summary.live_plan.status)"
Write-Output "candidate_interface_count=$($summary.candidate_interface_count)"
Write-Output "selected_interface_known=$($summary.selected_interface_known)"
Write-Output "ready_to_execute_live_plan=$($summary.ready_to_execute_live_plan)"

if ($pipelineStatus -ne 'passed') {
  exit 1
}
