param(
  [string]$OutDir = '_build\lockwire-run-stm32',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>'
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
    may_open_device_when_run = $false
    args = @($ProcessArgs)
    stdout_path = $StdoutPath
    stdout_bytes = Get-ThinRunnerFileBytes $StdoutPath
    stdout_sha256 = Get-ThinRunnerFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-ThinRunnerFileBytes $StderrPath
    stderr_sha256 = Get-ThinRunnerFileHash $StderrPath
  }
}

if ([string]::IsNullOrWhiteSpace($BoardId)) {
  throw '-BoardId is required'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ThinRunnerPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$handoffOutDir = Join-Path $resolvedOutDir 'threadx-handoff'
$summaryPath = Join-Path $resolvedOutDir 'run-stm32-summary.json'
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
    'scripts\threadx-board-evidence-handoff-plan.ps1',
    '-OutDir',
    $handoffOutDir,
    '-BoardId',
    $BoardId
  )
  $record = Invoke-ThinRunnerPowerShell 'stm32 threadx board evidence handoff plan' $args (Join-Path $logsDir 'threadx-handoff.stdout.txt') (Join-Path $logsDir 'threadx-handoff.stderr.txt')
  $commands += $record
  $artifacts += New-ThinRunnerArtifact 'stm32 threadx handoff plan' (Join-Path $handoffOutDir 'threadx-board-evidence-handoff-plan.json')
  $artifacts += New-ThinRunnerArtifact 'stm32 threadx board evidence summary' (Join-Path (Join-Path $handoffOutDir 'evidence') 'board.evidence-summary.json')
  if ($record.exit_code -ne 0) {
    throw 'stm32 threadx board evidence handoff plan failed'
  }
} catch {
  $status = 'failed'
  $errorText = "$_"
} finally {
  Pop-Location
}

$summary = [ordered]@{
  schema = 'lockwire.thin-runner.v1'
  runner = 'run-stm32'
  profile = 'threadx-board-handoff'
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

Write-Output "thin_runner=run-stm32"
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
if ($status -ne 'passed') {
  exit 1
}
