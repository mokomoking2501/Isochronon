param(
  [ValidateSet('moonecat', 'profinet')]
  [string]$Provider = 'moonecat',

  [string]$Handoff = 'scan',

  [ValidateSet('windows-npcap', 'linux-raw', 'stm32-threadx')]
  [string]$Target = 'windows-npcap',

  [ValidateSet('wasm-gc', 'native', 'js')]
  [string]$MoonTarget = 'wasm-gc',

  [string]$OutDir = '_build\fieldbus-provider-exec',
  [string]$InterfaceName = '',
  [switch]$AllowLiveExecution,
  [string]$ConfirmInterfaceName = '',
  [string[]]$ProviderArg = @()
)

$ErrorActionPreference = 'Stop'

function Resolve-ProviderHarnessExecPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-ProviderHarnessExecFileHash([string]$Path) {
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

function Get-ProviderHarnessExecFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-ProviderHarnessExecArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [pscustomobject][ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-ProviderHarnessExecFileBytes $Path
    sha256 = Get-ProviderHarnessExecFileHash $Path
  }
}

function Parse-ProviderHarnessExecLine([string]$Line) {
  $item = [ordered]@{}
  foreach ($part in ($Line -split ' ')) {
    if ($part -match '^([^=]+)=(.*)$') {
      $item[$Matches[1]] = $Matches[2]
    }
  }
  return $item
}

function Parse-ProviderHarnessExecCommandLine([string]$Line) {
  $item = [ordered]@{}
  if ($Line -match '^command executable=([^ ]*) argv_count=([0-9-]+) text=(.*)$') {
    $item.executable = $Matches[1]
    $item.argv_count = [int]$Matches[2]
    $item.command_text = $Matches[3]
  }
  return $item
}

function Parse-ProviderHarnessExecProviderLine([string]$Line) {
  $item = [ordered]@{}
  if ($Line -match '^provider package=([^ ]*) interface_flag=([^ ]*) interface_required=([^ ]*) backend_arg=([^ ]*) provider_args_required=([^ ]*) provider_arg_count=([0-9-]+)$') {
    $item.package = $Matches[1]
    $item.interface_flag = $Matches[2]
    $item.interface_required = $Matches[3]
    $item.backend_arg = $Matches[4]
    $item.provider_args_required = $Matches[5]
    $item.provider_arg_count = [int]$Matches[6]
  }
  return $item
}

function Parse-ProviderHarnessExecArtifactsLine([string]$Line) {
  $item = [ordered]@{}
  if ($Line -match '^artifacts manual_evidence_slot=([^ ]*) artifact_dir=(.*)$') {
    $item.manual_evidence_slot = $Matches[1]
    $item.artifact_dir = $Matches[2]
  }
  return $item
}

function Read-ProviderHarnessExecBool([System.Collections.IDictionary]$Map, [string]$Key) {
  if (-not $Map.Contains($Key)) {
    return $false
  }
  return "$($Map[$Key])" -eq 'true'
}

function Read-ProviderHarnessExecInt([System.Collections.IDictionary]$Map, [string]$Key, [int]$Default) {
  if (-not $Map.Contains($Key)) {
    return $Default
  }
  return [int]$Map[$Key]
}

if ($ConfirmInterfaceName -ne '' -and -not $AllowLiveExecution) {
  throw '-ConfirmInterfaceName is only meaningful with -AllowLiveExecution'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ProviderHarnessExecPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$stdoutPath = Join-Path $logsDir 'provider-harness-exec.stdout.txt'
$stderrPath = Join-Path $logsDir 'provider-harness-exec.stderr.txt'
$summaryPath = Join-Path $resolvedOutDir 'provider-harness-exec-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$moonArgs = @(
  'run',
  'fieldbus_core/cmd/main',
  '--target',
  $MoonTarget,
  '--',
  'harness-exec',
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
foreach ($arg in @($ProviderArg)) {
  $moonArgs += '--provider-arg'
  $moonArgs += $arg
}

$status = 'passed'
$errorText = ''
$exitCode = 0

try {
  Push-Location $repoRoot
  Write-Host ("moon " + ($moonArgs -join ' '))
  & moon @moonArgs 1> $stdoutPath 2> $stderrPath
  $exitCode = $LASTEXITCODE
  if ($exitCode -ne 0) {
    throw 'fieldbus provider harness exec failed'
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
$header = if ($stdoutLines.Count -ge 1) { Parse-ProviderHarnessExecLine $stdoutLines[0] } else { [ordered]@{} }
$commandLine = if ($stdoutLines.Count -ge 2) { Parse-ProviderHarnessExecCommandLine $stdoutLines[1] } else { [ordered]@{} }
$providerLine = if ($stdoutLines.Count -ge 3) { Parse-ProviderHarnessExecProviderLine $stdoutLines[2] } else { [ordered]@{} }
$execution = if ($stdoutLines.Count -ge 4) { Parse-ProviderHarnessExecLine $stdoutLines[3] } else { [ordered]@{} }
$boundary = if ($stdoutLines.Count -ge 5) { Parse-ProviderHarnessExecLine $stdoutLines[4] } else { [ordered]@{} }
$artifactsLine = if ($stdoutLines.Count -ge 6) { Parse-ProviderHarnessExecArtifactsLine $stdoutLines[5] } else { [ordered]@{} }

$commandEntry = [pscustomobject][ordered]@{
  name = 'fieldbus provider harness exec'
  executable = 'moon'
  args = $moonArgs
  exit_code = $exitCode
  may_open_device_now = $false
  stdout_path = $stdoutPath
  stdout_bytes = Get-ProviderHarnessExecFileBytes $stdoutPath
  stdout_sha256 = Get-ProviderHarnessExecFileHash $stdoutPath
  stderr_path = $stderrPath
  stderr_bytes = Get-ProviderHarnessExecFileBytes $stderrPath
  stderr_sha256 = Get-ProviderHarnessExecFileHash $stderrPath
}

$handoffInfo = [pscustomobject][ordered]@{
  schema = "$($header.schema)"
  status = "$($header.status)"
  provider = "$($header.provider)"
  handoff_command = "$($header.handoff)"
  target = "$($header.target)"
  executable = "$($commandLine.executable)"
  argv_count = Read-ProviderHarnessExecInt $commandLine 'argv_count' -1
  command_text = "$($commandLine.command_text)"
  provider_cli_package = "$($providerLine.package)"
  provider_interface_flag = "$($providerLine.interface_flag)"
  provider_interface_required = Read-ProviderHarnessExecBool $providerLine 'interface_required'
  provider_backend_arg = "$($providerLine.backend_arg)"
  provider_args_required = Read-ProviderHarnessExecBool $providerLine 'provider_args_required'
  provider_arg_count = Read-ProviderHarnessExecInt $providerLine 'provider_arg_count' -1
  live_execution_authorized = Read-ProviderHarnessExecBool $execution 'live_authorized'
  executes_live_io_now = Read-ProviderHarnessExecBool $execution 'executes_live_io_now'
  may_open_device_when_run = Read-ProviderHarnessExecBool $execution 'may_open_device_when_run'
  requires_external_runner = Read-ProviderHarnessExecBool $execution 'requires_external_runner'
  protocol_stack_dependency = "$($boundary.protocol_stack_dependency)"
  provider_harness_boundary_ok = Read-ProviderHarnessExecBool $boundary 'provider_harness_boundary_ok'
  live_evidence_claim = Read-ProviderHarnessExecBool $boundary 'live_evidence_claim'
  policy_failure_count = Read-ProviderHarnessExecInt $boundary 'policy_failure_count' -1
  manual_evidence_slot = "$($artifactsLine.manual_evidence_slot)"
  artifact_dir = "$($artifactsLine.artifact_dir)"
}

$artifacts = @(
  New-ProviderHarnessExecArtifact 'exec-stdout' $stdoutPath
  New-ProviderHarnessExecArtifact 'exec-stderr' $stderrPath
)

$summary = [pscustomobject][ordered]@{
  schema = 'fieldbus_core.provider-harness-exec-summary.v1'
  status = $status
  script_boundary = 'execute-and-collect'
  adds_correctness_oracle = $false
  live_evidence_claim = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  request = [pscustomobject][ordered]@{
    provider = $Provider
    handoff_command = $Handoff
    target = $Target
    moon_target = $MoonTarget
    interface_name = $InterfaceName
    allow_live_execution = [bool]$AllowLiveExecution
    confirm_interface_name = $ConfirmInterfaceName
    provider_args = @($ProviderArg)
  }
  command = $commandEntry
  handoff = $handoffInfo
  provider_command = [pscustomobject][ordered]@{
    execution_requested = $false
    executed = $false
    exit_code = -1
    may_open_device_when_run = $handoffInfo.may_open_device_when_run
    command_text = $handoffInfo.command_text
  }
  artifacts = $artifacts
  error = $errorText
}
$summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $summaryPath -Encoding utf8

Write-Output 'provider_harness_exec=PASS'
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
Write-Output "handoff_status=$($handoffInfo.status)"
Write-Output "provider_command_executed=false"
if ($status -ne 'passed') {
  exit 1
}
