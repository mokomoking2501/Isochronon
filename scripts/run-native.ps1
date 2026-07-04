param(
  [ValidateSet('readiness', 'target-handoff', 'session-handoff')]
  [string]$Profile = 'readiness',

  [ValidateSet('npcap', 'raw-socket', 'auto', 'both')]
  [string]$Adapter = 'npcap',

  [ValidateSet('send-capture', 'capture-only', 'send-only')]
  [string]$Mode = 'send-capture',

  [string]$OutDir = '_build\lockwire-run-native',
  [string]$InterfaceName = '',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [switch]$SkipPcapArtifacts,
  [switch]$SkipTShark,
  [switch]$AllowLiveExecution,
  [string]$ConfirmInterfaceName = ''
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
  [string]$StderrPath,
  [bool]$MayOpenNic
) {
  Write-Host "## $Name"
  Write-Host ("powershell " + ($ProcessArgs -join ' '))
  & powershell @ProcessArgs 1> $StdoutPath 2> $StderrPath
  return [ordered]@{
    name = $Name
    exit_code = $LASTEXITCODE
    may_open_nic_when_run = $MayOpenNic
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
if ($ConfirmInterfaceName -ne '' -and -not $AllowLiveExecution) {
  throw '-ConfirmInterfaceName is only meaningful with -AllowLiveExecution'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-ThinRunnerPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'run-native-summary.json'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$commands = @()
$artifacts = @()
$status = 'passed'
$errorText = ''

try {
  Push-Location $repoRoot

  $coverageArgs = @(
    '-NoProfile',
    '-Command',
    'moon run fieldbus_core\cmd\main harness-coverage'
  )
  $coverageStdoutPath = Join-Path $logsDir 'provider-cli-coverage.stdout.txt'
  $coverageRecord = Invoke-ThinRunnerPowerShell 'provider CLI coverage matrix' $coverageArgs $coverageStdoutPath (Join-Path $logsDir 'provider-cli-coverage.stderr.txt') $false
  $commands += $coverageRecord
  $artifacts += New-ThinRunnerArtifact 'provider CLI coverage report' $coverageStdoutPath
  if ($coverageRecord.exit_code -ne 0) {
    throw 'provider CLI coverage matrix failed'
  }

  $providerHandoffRoot = Join-Path $resolvedOutDir 'provider-handoff'
  New-Item -ItemType Directory -Path $providerHandoffRoot -Force | Out-Null
  $providerHandoffCases = @(
    [pscustomobject]@{
      Provider = 'moonecat'
      Handoff = 'scan'
      Target = 'windows-npcap'
    },
    [pscustomobject]@{
      Provider = 'profinet'
      Handoff = 'scan'
      Target = 'windows-npcap'
    }
  )
  foreach ($case in $providerHandoffCases) {
    $caseId = "$($case.Provider)-$($case.Handoff)-$($case.Target)"
    $runPlanOutDir = Join-Path $providerHandoffRoot "$caseId-run-plan"
    $execOutDir = Join-Path $providerHandoffRoot "$caseId-exec"

    $runPlanArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\provider-harness-run-plan.ps1',
      '-Provider',
      $case.Provider,
      '-Handoff',
      $case.Handoff,
      '-Target',
      $case.Target,
      '-OutDir',
      $runPlanOutDir
    )
    $runPlanName = "provider harness run-plan $($case.Provider) $($case.Handoff)"
    $runPlanRecord = Invoke-ThinRunnerPowerShell $runPlanName $runPlanArgs (Join-Path $logsDir "$caseId-run-plan.stdout.txt") (Join-Path $logsDir "$caseId-run-plan.stderr.txt") $false
    $commands += $runPlanRecord
    $artifacts += New-ThinRunnerArtifact "$runPlanName summary" (Join-Path $runPlanOutDir 'provider-harness-run-plan-summary.json')
    if ($runPlanRecord.exit_code -ne 0) {
      throw "$runPlanName failed"
    }

    $execArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\provider-harness-exec.ps1',
      '-Provider',
      $case.Provider,
      '-Handoff',
      $case.Handoff,
      '-Target',
      $case.Target,
      '-OutDir',
      $execOutDir
    )
    $execName = "provider harness exec $($case.Provider) $($case.Handoff)"
    $execRecord = Invoke-ThinRunnerPowerShell $execName $execArgs (Join-Path $logsDir "$caseId-exec.stdout.txt") (Join-Path $logsDir "$caseId-exec.stderr.txt") $false
    $commands += $execRecord
    $artifacts += New-ThinRunnerArtifact "$execName summary" (Join-Path $execOutDir 'provider-harness-exec-summary.json')
    if ($execRecord.exit_code -ne 0) {
      throw "$execName failed"
    }
  }

  if ($Profile -eq 'readiness') {
    $readinessOutDir = Join-Path $resolvedOutDir 'readiness'
    $args = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\native-readiness-gate.ps1',
      '-Adapter',
      $Adapter,
      '-OutDir',
      $readinessOutDir,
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
    $record = Invoke-ThinRunnerPowerShell 'native readiness gate' $args (Join-Path $logsDir 'readiness.stdout.txt') (Join-Path $logsDir 'readiness.stderr.txt') $false
    $commands += $record
    $artifacts += New-ThinRunnerArtifact 'native readiness summary' (Join-Path $readinessOutDir 'readiness-summary.json')
    if ($record.exit_code -ne 0) {
      throw 'native readiness gate failed'
    }
  } elseif ($Profile -eq 'target-handoff') {
    if ($Adapter -eq 'auto' -or $Adapter -eq 'both') {
      throw "-Profile target-handoff requires Adapter npcap or raw-socket"
    }
    $target = if ($Adapter -eq 'raw-socket') { 'linux-raw' } else { 'windows-npcap' }
    $targetOutDir = Join-Path $resolvedOutDir 'target-handoff'
    $args = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\link-readiness-handoff-target-plan.ps1',
      '-Target',
      $target,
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
    $record = Invoke-ThinRunnerPowerShell 'native target handoff plan' $args (Join-Path $logsDir 'target-handoff.stdout.txt') (Join-Path $logsDir 'target-handoff.stderr.txt') $false
    $commands += $record
    $artifacts += New-ThinRunnerArtifact 'native target handoff plan' (Join-Path (Join-Path $targetOutDir $target) 'link-readiness-handoff-target-plan.json')
    if ($record.exit_code -ne 0) {
      throw 'native target handoff plan failed'
    }
  } else {
    if ($Adapter -eq 'auto' -or $Adapter -eq 'both') {
      throw "-Profile session-handoff requires Adapter npcap or raw-socket"
    }
    $sessionOutDir = Join-Path $resolvedOutDir 'session'
    $handoffOutDir = Join-Path $resolvedOutDir 'handoff'
    $handoffRunOutDir = Join-Path $resolvedOutDir 'handoff-run'
    $sessionSummaryPath = Join-Path $sessionOutDir 'native-live-evidence-session-summary.json'
    $handoffPlanPath = Join-Path $handoffOutDir 'live-evidence-handoff-plan.json'

    $sessionArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\native-live-evidence-session.ps1',
      '-OutDir',
      $sessionOutDir,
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
      $PayloadHex
    )
    if ($SkipPcapArtifacts) {
      $sessionArgs += '-SkipPcapArtifacts'
    }
    if ($SkipTShark) {
      $sessionArgs += '-SkipTShark'
    }
    if ($InterfaceName -ne '') {
      $sessionArgs += '-InterfaceName'
      $sessionArgs += $InterfaceName
    }
    $sessionRecord = Invoke-ThinRunnerPowerShell 'native evidence session' $sessionArgs (Join-Path $logsDir 'session.stdout.txt') (Join-Path $logsDir 'session.stderr.txt') $false
    $commands += $sessionRecord
    $artifacts += New-ThinRunnerArtifact 'native evidence session summary' $sessionSummaryPath
    if ($sessionRecord.exit_code -ne 0) {
      throw 'native evidence session failed'
    }

    $handoffArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\native-live-evidence-handoff-plan.ps1',
      '-SessionSummaryPath',
      $sessionSummaryPath,
      '-OutDir',
      $handoffOutDir,
      '-LiveOutDir',
      $handoffRunOutDir
    )
    if (-not $SkipPcapArtifacts) {
      $handoffArgs += '-RequirePcapArtifactChecks'
    }
    if (-not $SkipTShark) {
      $handoffArgs += '-RequirePcapTSharkChecks'
    }
    $handoffRecord = Invoke-ThinRunnerPowerShell 'native evidence handoff plan' $handoffArgs (Join-Path $logsDir 'handoff.stdout.txt') (Join-Path $logsDir 'handoff.stderr.txt') $false
    $commands += $handoffRecord
    $artifacts += New-ThinRunnerArtifact 'native evidence handoff plan' $handoffPlanPath
    if ($handoffRecord.exit_code -ne 0) {
      throw 'native evidence handoff plan failed'
    }

    $runArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\run-native-live-evidence-handoff.ps1',
      '-HandoffPlanPath',
      $handoffPlanPath,
      '-OutDir',
      $handoffRunOutDir
    )
    if ($AllowLiveExecution) {
      $runArgs += '-AllowLiveExecution'
      if ($ConfirmInterfaceName -ne '') {
        $runArgs += '-ConfirmInterfaceName'
        $runArgs += $ConfirmInterfaceName
      }
    }
    if (-not $SkipPcapArtifacts) {
      $runArgs += '-RequirePcapArtifactChecks'
    }
    if (-not $SkipTShark) {
      $runArgs += '-RequirePcapTSharkChecks'
    }
    $runRecord = Invoke-ThinRunnerPowerShell 'native guarded handoff run' $runArgs (Join-Path $logsDir 'handoff-run.stdout.txt') (Join-Path $logsDir 'handoff-run.stderr.txt') $AllowLiveExecution
    $commands += $runRecord
    $artifacts += New-ThinRunnerArtifact 'native guarded handoff run summary' (Join-Path $handoffRunOutDir 'handoff-run-summary.json')
    if ($runRecord.exit_code -ne 0) {
      throw 'native guarded handoff run failed'
    }
  }
} catch {
  $status = 'failed'
  $errorText = "$_"
} finally {
  Pop-Location
}

$summary = [ordered]@{
  schema = 'lockwire.thin-runner.v1'
  runner = 'run-native'
  profile = $Profile
  script_boundary = 'execute-and-collect'
  adds_correctness_oracle = $false
  live_evidence_claim = $false
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  status = $status
  error = $errorText
  commands = @($commands)
  artifacts = @($artifacts)
}
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding utf8

Write-Output "thin_runner=run-native"
Write-Output "status=$status"
Write-Output "summary_path=$summaryPath"
if ($status -ne 'passed') {
  exit 1
}
