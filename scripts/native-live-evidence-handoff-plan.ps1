param(
  [Parameter(Mandatory = $true)]
  [string]$SessionSummaryPath,

  [string]$OutDir = '_build\lockwire-live-evidence-handoff',
  [string]$LiveOutDir = '_build\lockwire-live-evidence-live-run',
  [string]$RootDir = '',
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks
)

$ErrorActionPreference = 'Stop'

function Resolve-HandoffPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-HandoffFileHash([string]$Path) {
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

function Get-HandoffFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function New-HandoffArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-HandoffFileBytes $Path
    sha256 = Get-HandoffFileHash $Path
  }
}

function ConvertTo-HandoffCommandLine([string[]]$CommandArgs) {
  $quoted = @()
  foreach ($arg in $CommandArgs) {
    if ($arg -match '^[A-Za-z0-9_@%+=:,./\\{}-]+$') {
      $quoted += $arg
    } else {
      $quoted += "'" + ($arg -replace "'", "''") + "'"
    }
  }
  return 'powershell ' + ($quoted -join ' ')
}

function Invoke-HandoffChecker([string[]]$CommandArgs, [string]$StdoutPath, [string]$StderrPath) {
  & powershell @CommandArgs 1> $StdoutPath 2> $StderrPath
  return [ordered]@{
    name = 'native live evidence session checker'
    exit_code = $LASTEXITCODE
    executes_live_io = $false
    stdout_path = $StdoutPath
    stdout_bytes = Get-HandoffFileBytes $StdoutPath
    stdout_sha256 = Get-HandoffFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-HandoffFileBytes $StderrPath
    stderr_sha256 = Get-HandoffFileHash $StderrPath
    args = @($CommandArgs)
  }
}

if (-not (Test-Path -LiteralPath $SessionSummaryPath)) {
  throw "Session summary not found: $SessionSummaryPath"
}

$repoRoot = if ($RootDir -ne '') {
  (Resolve-Path -LiteralPath $RootDir).ProviderPath
} else {
  (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
}
$resolvedSessionPath = (Resolve-Path -LiteralPath $SessionSummaryPath).ProviderPath
$session = Get-Content -Raw -LiteralPath $resolvedSessionPath | ConvertFrom-Json
$resolvedBundleSummaryPath = Resolve-HandoffPath "$($session.bundle.summary_path)" $repoRoot

$resolvedOutDir = Resolve-HandoffPath $OutDir $repoRoot
$resolvedLiveOutDir = Resolve-HandoffPath $LiveOutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'live-evidence-handoff-plan.json'
$commandsTextPath = Join-Path $resolvedOutDir 'live-evidence-handoff.commands.txt'
$liveGuardedSummaryPath = Join-Path $resolvedLiveOutDir 'guarded-live-run-summary.json'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
if (Test-Path -LiteralPath $commandsTextPath) {
  Remove-Item -LiteralPath $commandsTextPath -Force
}

$requirePcapArtifact = $RequirePcapArtifactChecks -or [bool]$session.policy.require_pcap_artifact_checks
$requireTShark = $RequirePcapTSharkChecks -or [bool]$session.policy.require_pcap_tshark_checks

$sessionCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-session.ps1',
  '-SessionSummaryPath',
  $resolvedSessionPath,
  '-RootDir',
  $repoRoot,
  '-RequireNoLiveExecution',
  '-RequireReady'
)
if ($requirePcapArtifact) {
  $sessionCheckArgs += '-RequirePcapArtifactChecks'
}
if ($requireTShark) {
  $sessionCheckArgs += '-RequirePcapTSharkChecks'
}

$checker = $null
$status = 'ready'
$errorText = ''
$commands = @()

Push-Location $repoRoot
try {
  $checker = Invoke-HandoffChecker `
    $sessionCheckArgs `
    (Join-Path $logsDir 'session-check.stdout.txt') `
    (Join-Path $logsDir 'session-check.stderr.txt')
  if ([int]$checker.exit_code -ne 0) {
    $status = 'failed'
    $errorText = 'session checker failed'
  }
} finally {
  Pop-Location
}

if ($status -eq 'ready') {
  $selectedInterface = "$($session.selected_interface)"
  $liveRunArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\run-native-live-evidence-bundle.ps1',
    '-BundleSummaryPath',
    $resolvedBundleSummaryPath,
    '-OutDir',
    $resolvedLiveOutDir,
    '-RequireReady',
    '-AllowLiveExecution',
    '-ConfirmInterfaceName',
    $selectedInterface
  )
  if ($requirePcapArtifact) {
    $liveRunArgs += '-RequirePcapArtifactChecks'
  }
  if ($requireTShark) {
    $liveRunArgs += '-RequirePcapTSharkChecks'
  }

  $liveCheckArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-native-live-evidence-guarded-run.ps1',
    '-GuardedRunSummaryPath',
    $liveGuardedSummaryPath,
    '-RootDir',
    $repoRoot,
    '-RequireLiveExecution',
    '-RequireReadyBundle',
    '-RequireExecutedLiveCommands'
  )
  if ($requirePcapArtifact) {
    $liveCheckArgs += '-RequirePcapArtifactChecks'
  }
  if ($requireTShark) {
    $liveCheckArgs += '-RequirePcapTSharkChecks'
  }

  $commands = @(
    [ordered]@{
      name = 'native guarded live execution'
      may_open_nic_when_run = $true
      executes_now = $false
      args = @($liveRunArgs)
      command_line = ConvertTo-HandoffCommandLine $liveRunArgs
    },
    [ordered]@{
      name = 'native live execution guarded summary checker'
      may_open_nic_when_run = $false
      executes_now = $false
      args = @($liveCheckArgs)
      command_line = ConvertTo-HandoffCommandLine $liveCheckArgs
    }
  )

  $commandText = @(
    '# Generated by scripts/native-live-evidence-handoff-plan.ps1'
    '# These commands are not executed by the handoff generator.'
    '# The first command can open the selected NIC only when run manually.'
    $commands[0].command_line
    $commands[1].command_line
  )
  $commandText | Set-Content -LiteralPath $commandsTextPath -Encoding UTF8
}

$summary = [ordered]@{
  schema = 'lockwire.native-live-evidence-handoff.v1'
  generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
  status = $status
  error = $errorText
  executes_live_io = $false
  adapter = "$($session.adapter)"
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  commands_text_path = $commandsTextPath
  source_session = [ordered]@{
    summary_path = $resolvedSessionPath
    summary_sha256 = Get-HandoffFileHash $resolvedSessionPath
    adapter = "$($session.adapter)"
    status = "$($session.status)"
    pipeline_status = "$($session.pipeline_status)"
    selected_interface = "$($session.selected_interface)"
    selected_interface_known = [bool]$session.selected_interface_known
    ready_to_execute_live_plan = [bool]$session.ready_to_execute_live_plan
    executes_live_io = [bool]$session.executes_live_io
  }
  bundle = [ordered]@{
    summary_path = $resolvedBundleSummaryPath
    summary_sha256 = Get-HandoffFileHash $resolvedBundleSummaryPath
    adapter = "$($session.adapter)"
    status = "$($session.bundle.status)"
  }
  live_execution = [ordered]@{
    out_dir = $resolvedLiveOutDir
    guarded_run_summary_path = $liveGuardedSummaryPath
    requires_manual_execution = $true
    adapter = "$($session.adapter)"
    selected_interface = "$($session.selected_interface)"
  }
  policy = [ordered]@{
    require_pcap_artifact_checks = [bool]$requirePcapArtifact
    require_pcap_tshark_checks = [bool]$requireTShark
  }
  session_check = $checker
  commands = @($commands)
  artifacts = @(
    (New-HandoffArtifact 'source_session_summary' $resolvedSessionPath)
    (New-HandoffArtifact 'session_check_stdout' (Join-Path $logsDir 'session-check.stdout.txt'))
    (New-HandoffArtifact 'session_check_stderr' (Join-Path $logsDir 'session-check.stderr.txt'))
    (New-HandoffArtifact 'handoff_commands_text' $commandsTextPath)
  )
}

$summary | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "handoff_plan_path=$summaryPath"
Write-Output "handoff_status=$status"
Write-Output 'handoff_executes_live_io=false'
Write-Output "source_session_status=$($summary.source_session.status)"
Write-Output "selected_interface=$($summary.source_session.selected_interface)"
Write-Output "commands_text_path=$commandsTextPath"
Write-Output "planned_command_count=$($commands.Count)"

if ($status -ne 'ready') {
  exit 1
}
