param(
  [string]$OutDir = '_build\lockwire-run-linux',
  [string]$InterfaceName = '',
  [ValidateSet('send-capture', 'capture-only', 'send-only')]
  [string]$Mode = 'send-capture',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [switch]$SkipPcapArtifacts,
  [switch]$SkipTShark
)

$ErrorActionPreference = 'Stop'

function Resolve-ThinRunnerPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-ThinRunnerFileHash([string]$Path) {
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

function Get-ThinRunnerFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-ThinRunnerArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-ThinRunnerFileBytes $Path
    sha256 = Get-ThinRunnerFileHash $Path
  }
}

function Invoke-ThinRunnerPowerShell(
  [string]$Name,
  [string[]]$ProcessArgs,
  [string]$StdoutPath,
  [string]$StderrPath
) {
  Write-Host "## $Name"
  Write-Host ("powershell " + ($ProcessArgs -join ' '))
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  return [ordered]@{
    name = $Name
    exit_code = $LASTEXITCODE
    may_open_nic_when_run = $false
    args = @($ProcessArgs)
    stdout_path = $StdoutPath
    stdout_bytes = Get-ThinRunnerFileBytes $StdoutPath
    stdout_sha256 = Get-ThinRunnerFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-ThinRunnerFileBytes $StderrPath
    stderr_sha256 = Get-ThinRunnerFileHash $StderrPath
  }
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ThinRunnerPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$targetOutDir = Join-Path $resolvedOutDir 'target-handoff'
$summaryPath = Join-Path $resolvedOutDir 'run-linux-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$commands = @()
$artifacts = @()
$status = 'passed'
$errorText = ''

try {
  Push-Location $repoRoot
  $args = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\link-readiness-handoff-target-plan.ps1',
    '-Target',
    'linux-raw',
    '-OutDir',
    $targetOutDir,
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
  if ($SkipPcapArtifacts) {
    $args += '-SkipPcapArtifacts'
  }
  if ($SkipTShark) {
    $args += '-SkipTShark'
  }
  if ($InterfaceName -ne '') {
    $args += '-InterfaceName'
    $args += $InterfaceName
  }
  $record = Invoke-ThinRunnerPowerShell 'linux raw target handoff plan' $args (Join-Path $logsDir 'linux-target-handoff.stdout.txt') (Join-Path $logsDir 'linux-target-handoff.stderr.txt')
  $commands += $record
  $artifacts += New-ThinRunnerArtifact 'linux raw target handoff plan' (Join-Path (Join-Path $targetOutDir 'linux-raw') 'link-readiness-handoff-target-plan.json')
  if ($record.exit_code -ne 0) {
    throw 'linux raw target handoff plan failed'
  }
} catch {
  $status = 'failed'
  $errorText = "$_"
} finally {
  Pop-Location
}

$summary = [ordered]@{
  schema = 'lockwire.thin-runner.v1'
  runner = 'run-linux'
  profile = 'target-handoff'
  script_boundary = 'execute-and-collect'
  adds_correctness_oracle = $false
  accepted_assurance_claim_emitted = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  status = $status
  error = $errorText
  commands = @($commands)
  artifacts = @($artifacts)
}
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding utf8

Write-Output "thin_runner=run-linux"
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
if ($status -ne 'passed') {
  exit 1
}
