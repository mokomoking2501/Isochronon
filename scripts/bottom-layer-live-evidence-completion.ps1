param(
  [string]$OutDir = '_build\bottom-layer-live-evidence-completion',
  [string]$KitPath = '',
  [string]$WindowsGuardedRunSummaryPath = '',
  [string]$LinuxGuardedRunSummaryPath = '',
  [string]$ThreadXBoardEvidenceSummaryPath = '',
  [switch]$SkipPcapArtifactChecks,
  [switch]$SkipPcapTSharkChecks
)

$ErrorActionPreference = 'Stop'

function Resolve-LiveCompletionPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveCompletionSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveCompletionStringHash([string]$Text) {
  return Get-LiveCompletionSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveCompletionFileHash([string]$Path) {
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

function Get-LiveCompletionFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-LiveCompletionArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-LiveCompletionCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-LiveCompletionArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-LiveCompletionArg $_ })
  return $parts -join ' '
}

function Set-LiveCompletionUtf8NoBomContent([string]$Path, [string]$Text) {
  $encoding = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Invoke-LiveCompletionPowerShell(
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
    executable = 'powershell'
    args = $ProcessArgs
    command_text = Format-LiveCompletionCommand 'powershell' $ProcessArgs
    exit_code = $exitCode
    stdout_path = $StdoutPath
    stdout_bytes = Get-LiveCompletionFileBytes $StdoutPath
    stdout_sha256 = Get-LiveCompletionFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-LiveCompletionFileBytes $StderrPath
    stderr_sha256 = Get-LiveCompletionFileHash $StderrPath
  }
}

function Read-LiveCompletionJsonOrNull([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function New-LiveCompletionArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-LiveCompletionFileBytes $Path
    sha256 = Get-LiveCompletionFileHash $Path
  }
}

function New-LiveCompletionEvidenceEntry(
  [string]$Target,
  [string]$Kind,
  [string]$Path,
  [object]$CheckCommand
) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $status = if (-not $present) {
    'missing'
  } elseif ($null -eq $CheckCommand) {
    'not-checked'
  } elseif ([int]$CheckCommand.exit_code -eq 0) {
    'passed'
  } else {
    'failed'
  }
  return [ordered]@{
    target = $Target
    kind = $Kind
    path = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
    present = $present
    bytes = Get-LiveCompletionFileBytes $Path
    sha256 = Get-LiveCompletionFileHash $Path
    status = $status
    check_command_name = if ($null -ne $CheckCommand) { "$($CheckCommand.name)" } else { '' }
    check_exit_code = if ($null -ne $CheckCommand) { [int]$CheckCommand.exit_code } else { -1 }
  }
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-LiveCompletionPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$summaryPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-completion.json'
$commandsTextPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-completion.commands.txt'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$resolvedKitPath = Resolve-LiveCompletionPath $KitPath $repoRoot
$resolvedWindowsPath = Resolve-LiveCompletionPath $WindowsGuardedRunSummaryPath $repoRoot
$resolvedLinuxPath = Resolve-LiveCompletionPath $LinuxGuardedRunSummaryPath $repoRoot
$resolvedThreadXPath = Resolve-LiveCompletionPath $ThreadXBoardEvidenceSummaryPath $repoRoot

$commandsText = @(
  '# Generated by scripts/bottom-layer-live-evidence-completion.ps1',
  '# This command checks existing evidence artifacts only. It does not open NICs, run Linux raw sockets, compile STM32/ThreadX, or execute provider live I/O.'
)
$commands = @()
$kitCommand = $null
$windowsCommand = $null
$linuxCommand = $null
$threadxCommand = $null

Push-Location $repoRoot
try {
  if (-not [string]::IsNullOrWhiteSpace($resolvedKitPath) -and (Test-Path -LiteralPath $resolvedKitPath)) {
    $kitArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\check-bottom-layer-live-verification-kit.ps1',
      '-KitPath',
      $resolvedKitPath,
      '-RequireNoLiveExecution',
      '-RequireMultitargetSuite',
      '-RequireProviderManifest',
      '-RequireBlockedLiveEvidence'
    )
    $commandsText += Format-LiveCompletionCommand 'powershell' $kitArgs
    $kitCommand = Invoke-LiveCompletionPowerShell 'bottom-layer verification kit checker' $kitArgs (Join-Path $logsDir 'verification-kit-check.stdout.txt') (Join-Path $logsDir 'verification-kit-check.stderr.txt')
    $commands += $kitCommand
  }

  foreach ($targetSpec in @(
      [pscustomobject]@{ target = 'windows-npcap'; path = $resolvedWindowsPath; stem = 'windows-npcap-live' },
      [pscustomobject]@{ target = 'linux-raw'; path = $resolvedLinuxPath; stem = 'linux-raw-live' }
    )) {
    if (-not [string]::IsNullOrWhiteSpace($targetSpec.path) -and (Test-Path -LiteralPath $targetSpec.path)) {
      $args = @(
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        'scripts\check-native-live-evidence-guarded-run.ps1',
        '-GuardedRunSummaryPath',
        $targetSpec.path,
        '-RequireLiveExecution',
        '-RequireReadyBundle',
        '-RequireExecutedLiveCommands'
      )
      if (-not $SkipPcapArtifactChecks) {
        $args += '-RequirePcapArtifactChecks'
      }
      if (-not $SkipPcapTSharkChecks) {
        $args += '-RequirePcapTSharkChecks'
      }
      $commandsText += Format-LiveCompletionCommand 'powershell' $args
      $command = Invoke-LiveCompletionPowerShell "$($targetSpec.target) guarded live evidence checker" $args (Join-Path $logsDir "$($targetSpec.stem)-check.stdout.txt") (Join-Path $logsDir "$($targetSpec.stem)-check.stderr.txt")
      $commands += $command
      if ($targetSpec.target -eq 'windows-npcap') {
        $windowsCommand = $command
      } else {
        $linuxCommand = $command
      }
    }
  }

  if (-not [string]::IsNullOrWhiteSpace($resolvedThreadXPath) -and (Test-Path -LiteralPath $resolvedThreadXPath)) {
    $threadxArgs = @(
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'scripts\check-threadx-board-evidence-summary.ps1',
      '-SummaryPath',
      $resolvedThreadXPath,
      '-RequireCompleteEvidence'
    )
    $commandsText += Format-LiveCompletionCommand 'powershell' $threadxArgs
    $threadxCommand = Invoke-LiveCompletionPowerShell 'stm32-threadx board evidence checker' $threadxArgs (Join-Path $logsDir 'stm32-threadx-board-check.stdout.txt') (Join-Path $logsDir 'stm32-threadx-board-check.stderr.txt')
    $commands += $threadxCommand
  }
} finally {
  Pop-Location
}

Set-LiveCompletionUtf8NoBomContent $commandsTextPath (($commandsText -join [Environment]::NewLine) + [Environment]::NewLine)

$targetEvidence = @(
  (New-LiveCompletionEvidenceEntry 'windows-npcap' 'guarded-live-run-summary' $resolvedWindowsPath $windowsCommand),
  (New-LiveCompletionEvidenceEntry 'linux-raw' 'guarded-live-run-summary' $resolvedLinuxPath $linuxCommand),
  (New-LiveCompletionEvidenceEntry 'stm32-threadx' 'threadx-board-evidence-summary' $resolvedThreadXPath $threadxCommand)
)
$passedCount = @($targetEvidence | Where-Object { "$($_.status)" -eq 'passed' }).Count
$missingCount = @($targetEvidence | Where-Object { "$($_.status)" -eq 'missing' }).Count
$failedCount = @($targetEvidence | Where-Object { "$($_.status)" -eq 'failed' }).Count
$kitPresent = -not [string]::IsNullOrWhiteSpace($resolvedKitPath) -and (Test-Path -LiteralPath $resolvedKitPath)
$kitStatus = if (-not $kitPresent) {
  'missing'
} elseif ($null -ne $kitCommand -and [int]$kitCommand.exit_code -eq 0) {
  'passed'
} else {
  'failed'
}
$completionStatus = if ($kitStatus -eq 'passed' -and $passedCount -eq 3 -and $missingCount -eq 0 -and $failedCount -eq 0) {
  'complete'
} elseif ($failedCount -gt 0 -or $kitStatus -eq 'failed') {
  'failed'
} else {
  'blocked-missing-evidence'
}

$kitJson = Read-LiveCompletionJsonOrNull $resolvedKitPath
$commandsTextSha = Get-LiveCompletionFileHash $commandsTextPath
$targetDigestLines = @($targetEvidence | ForEach-Object { "$($_.target)|$($_.status)|$($_.sha256)|$($_.check_exit_code)" })
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-completion.v1',
  "completion_status=$completionStatus",
  "kit_sha256=$(Get-LiveCompletionFileHash $resolvedKitPath)",
  "kit_digest=$(if ($null -ne $kitJson) { "$($kitJson.kit_digest)" } else { '' })",
  "require_pcap_artifact_checks=$(-not [bool]$SkipPcapArtifactChecks)",
  "require_pcap_tshark_checks=$(-not [bool]$SkipPcapTSharkChecks)",
  "target_evidence=$($targetDigestLines -join ';')",
  "commands_text_sha256=$commandsTextSha"
) -join "`n"

$summary = [ordered]@{
  schema = 'isochronon.bottom-layer-live-evidence-completion.v1'
  completion_status = $completionStatus
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  summary_path = $summaryPath
  executes_live_io = $false
  may_open_device_now = $false
  live_evidence_required = $true
  live_evidence_verified = ($completionStatus -eq 'complete')
  policy = [ordered]@{
    require_pcap_artifact_checks = -not [bool]$SkipPcapArtifactChecks
    require_pcap_tshark_checks = -not [bool]$SkipPcapTSharkChecks
    require_windows_npcap_live = $true
    require_linux_raw_live = $true
    require_stm32_threadx_board = $true
  }
  verification_kit = [ordered]@{
    path = $resolvedKitPath
    present = $kitPresent
    sha256 = Get-LiveCompletionFileHash $resolvedKitPath
    digest = if ($null -ne $kitJson) { "$($kitJson.kit_digest)" } else { '' }
    status = $kitStatus
    check_command_name = if ($null -ne $kitCommand) { "$($kitCommand.name)" } else { '' }
    check_exit_code = if ($null -ne $kitCommand) { [int]$kitCommand.exit_code } else { -1 }
  }
  target_evidence = $targetEvidence
  missing_or_blocked = @($targetEvidence | Where-Object { "$($_.status)" -ne 'passed' } | ForEach-Object { "$($_.target)" })
  commands = @($commands)
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  artifacts = @(
    (New-LiveCompletionArtifact 'completion commands text' $commandsTextPath),
    (New-LiveCompletionArtifact 'bottom-layer verification kit' $resolvedKitPath),
    (New-LiveCompletionArtifact 'windows-npcap guarded run summary' $resolvedWindowsPath),
    (New-LiveCompletionArtifact 'linux-raw guarded run summary' $resolvedLinuxPath),
    (New-LiveCompletionArtifact 'stm32-threadx board evidence summary' $resolvedThreadXPath)
  )
  completion_digest = Get-LiveCompletionStringHash $digestText
  digest_source = $digestText
}

Set-LiveCompletionUtf8NoBomContent $summaryPath ($summary | ConvertTo-Json -Depth 12)

Write-Output 'bottom_layer_live_evidence_completion=PASS'
Write-Output "completion_status=$completionStatus"
Write-Output "summary_path=$summaryPath"
Write-Output "live_evidence_verified=$($summary.live_evidence_verified)"
Write-Output "digest=$($summary.completion_digest)"

if ($completionStatus -eq 'failed') {
  exit 1
}
