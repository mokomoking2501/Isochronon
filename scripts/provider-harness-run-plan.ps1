param(
  [ValidateSet('moonecat', 'profinet')]
  [string]$Provider = 'moonecat',

  [string]$Handoff = 'scan',

  [ValidateSet('windows-npcap', 'linux-raw', 'stm32-threadx')]
  [string]$Target = 'windows-npcap',

  [ValidateSet('wasm-gc', 'native', 'js')]
  [string]$MoonTarget = 'wasm-gc',

  [string]$OutDir = '_build\fieldbus-provider-run-plan',
  [string]$InterfaceName = '',
  [switch]$AllowLiveExecution,
  [string]$ConfirmInterfaceName = ''
)

$ErrorActionPreference = 'Stop'

function Resolve-ProviderHarnessRunPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-ProviderHarnessRunFileHash([string]$Path) {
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

function Get-ProviderHarnessRunFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-ProviderHarnessRunArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-ProviderHarnessRunFileBytes $Path
    sha256 = Get-ProviderHarnessRunFileHash $Path
  }
}

function Parse-ProviderHarnessRunLine([string]$Line) {
  $item = [ordered]@{}
  foreach ($part in ($Line -split ' ')) {
    if ($part -match '^([^=]+)=(.*)$') {
      $item[$Matches[1]] = $Matches[2]
    }
  }
  return $item
}

function Read-ProviderHarnessRunBool([System.Collections.IDictionary]$Map, [string]$Key) {
  if (-not $Map.Contains($Key)) {
    return $false
  }
  return "$($Map[$Key])" -eq 'true'
}

function Read-ProviderHarnessRunInt([System.Collections.IDictionary]$Map, [string]$Key, [int]$Default) {
  if (-not $Map.Contains($Key)) {
    return $Default
  }
  return [int]$Map[$Key]
}

if ($ConfirmInterfaceName -ne '' -and -not $AllowLiveExecution) {
  throw '-ConfirmInterfaceName is only meaningful with -AllowLiveExecution'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ProviderHarnessRunPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$stdoutPath = Join-Path $logsDir 'provider-harness-run-plan.stdout.txt'
$stderrPath = Join-Path $logsDir 'provider-harness-run-plan.stderr.txt'
$summaryPath = Join-Path $resolvedOutDir 'provider-harness-run-plan-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$moonArgs = @(
  'run',
  'fieldbus_core/cmd/main',
  '--target',
  $MoonTarget,
  '--',
  'harness-run-plan',
  '--provider',
  $Provider,
  '--handoff',
  $Handoff,
  '--target',
  $Target,
  '--artifact-dir',
  $resolvedOutDir
)
if ($InterfaceName -ne '') {
  $moonArgs += '--interface'
  $moonArgs += $InterfaceName
}
if ($AllowLiveExecution) {
  $moonArgs += '--allow-live'
}
if ($ConfirmInterfaceName -ne '') {
  $moonArgs += '--confirm-interface'
  $moonArgs += $ConfirmInterfaceName
}

$status = 'passed'
$errorText = ''

try {
  Push-Location $repoRoot
  Write-Host ("moon " + ($moonArgs -join ' '))
  & moon @moonArgs 1> $stdoutPath 2> $stderrPath
  $exitCode = $LASTEXITCODE
  if ($exitCode -ne 0) {
    throw 'fieldbus provider harness run plan failed'
  }
} catch {
  $status = 'failed'
  $errorText = "$_"
  if ($null -eq $exitCode) {
    $exitCode = 1
  }
} finally {
  Pop-Location
}

$stdoutText = if (Test-Path -LiteralPath $stdoutPath) { Get-Content -Raw -LiteralPath $stdoutPath } else { '' }
$stdoutLines = @($stdoutText -split "`r?`n" | Where-Object { $_ -ne '' })
$header = if ($stdoutLines.Count -ge 1) { Parse-ProviderHarnessRunLine $stdoutLines[0] } else { [ordered]@{} }
$execution = if ($stdoutLines.Count -ge 3) { Parse-ProviderHarnessRunLine $stdoutLines[2] } else { [ordered]@{} }
$boundary = if ($stdoutLines.Count -ge 4) { Parse-ProviderHarnessRunLine $stdoutLines[3] } else { [ordered]@{} }
$artifactsLine = if ($stdoutLines.Count -ge 5) { Parse-ProviderHarnessRunLine $stdoutLines[4] } else { [ordered]@{} }

$commandEntry = [ordered]@{
  name = 'fieldbus provider harness run plan'
  executable = 'moon'
  args = $moonArgs
  exit_code = $exitCode
  may_open_device_when_run = $false
  stdout_path = $stdoutPath
  stdout_bytes = Get-ProviderHarnessRunFileBytes $stdoutPath
  stdout_sha256 = Get-ProviderHarnessRunFileHash $stdoutPath
  stderr_path = $stderrPath
  stderr_bytes = Get-ProviderHarnessRunFileBytes $stderrPath
  stderr_sha256 = Get-ProviderHarnessRunFileHash $stderrPath
}

$plan = [ordered]@{
  schema = "$($header.schema)"
  status = "$($header.status)"
  provider = "$($header.provider)"
  handoff_command = "$($header.handoff)"
  target = "$($header.target)"
  live_execution_requested = Read-ProviderHarnessRunBool $execution 'live_requested'
  live_execution_authorized = Read-ProviderHarnessRunBool $execution 'live_authorized'
  executes_live_io_now = Read-ProviderHarnessRunBool $execution 'executes_live_io_now'
  may_open_device_when_run = Read-ProviderHarnessRunBool $execution 'may_open_device_when_run'
  exact_confirmation_required = Read-ProviderHarnessRunBool $execution 'exact_confirmation_required'
  exact_confirmation_matched = Read-ProviderHarnessRunBool $execution 'exact_confirmation_matched'
  protocol_stack_dependency = "$($boundary.protocol_stack_dependency)"
  provider_harness_boundary_ok = Read-ProviderHarnessRunBool $boundary 'provider_harness_boundary_ok'
  lockwire_dependency_count = Read-ProviderHarnessRunInt $boundary 'lockwire_dependency_count' -1
  live_evidence_claim = Read-ProviderHarnessRunBool $boundary 'live_evidence_claim'
  manual_evidence_slot = "$($artifactsLine.manual_evidence_slot)"
  artifact_dir = "$($artifactsLine.artifact_dir)"
  command_count = Read-ProviderHarnessRunInt $artifactsLine 'command_count' -1
  artifact_slot_count = Read-ProviderHarnessRunInt $artifactsLine 'artifact_slot_count' -1
}

$artifacts = @(
  New-ProviderHarnessRunArtifact 'run-plan-stdout' $stdoutPath
  New-ProviderHarnessRunArtifact 'run-plan-stderr' $stderrPath
)

$summary = [ordered]@{
  schema = 'fieldbus_core.provider-harness-run-plan-summary.v1'
  status = $status
  script_boundary = 'execute-and-collect'
  adds_correctness_oracle = $false
  live_evidence_claim = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  request = [ordered]@{
    provider = $Provider
    handoff_command = $Handoff
    target = $Target
    moon_target = $MoonTarget
    interface_name = $InterfaceName
    allow_live_execution = [bool]$AllowLiveExecution
    confirm_interface_name = $ConfirmInterfaceName
  }
  command = $commandEntry
  plan = $plan
  artifacts = $artifacts
  error = $errorText
}
$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding utf8

Write-Output 'provider_harness_run_plan=PASS'
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
Write-Output "plan_status=$($plan.status)"
Write-Output "live_authorized=$($plan.live_execution_authorized)"
if ($status -ne 'passed') {
  exit 1
}
