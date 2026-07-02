param(
  [ValidateSet('windows-npcap', 'linux-raw', 'stm32-threadx')]
  [string]$Target = 'windows-npcap',

  [string]$OutDir = '_build\lockwire-link-readiness-handoff',
  [string]$InterfaceName = '',
  [string]$BoardProfile = '<STM32_THREADX_BSP_PROFILE>',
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

function Get-TargetPlanSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-TargetPlanStringHash([string]$Text) {
  return Get-TargetPlanSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-TargetPlanFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path).ProviderPath)
  return Get-TargetPlanSha256Bytes $bytes
}

function Quote-TargetPlanArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-TargetPlanCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-TargetPlanArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-TargetPlanArg $_ })
  return $parts -join ' '
}

function New-TargetPlanCommand(
  [string]$Name,
  [string[]]$CommandArgs,
  [bool]$MayOpenNic,
  [string]$Purpose
) {
  return [ordered]@{
    name = $Name
    purpose = $Purpose
    may_open_nic_when_run = $MayOpenNic
    executes_now = $false
    args = @($CommandArgs)
    command_line = Format-TargetPlanCommand 'powershell' $CommandArgs
  }
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $repoRoot $OutDir }
$targetOutDir = Join-Path $resolvedOutDir $Target
$commandsTextPath = Join-Path $targetOutDir 'link-readiness-handoff-target.commands.txt'
$summaryPath = Join-Path $targetOutDir 'link-readiness-handoff-target-plan.json'
New-Item -ItemType Directory -Path $targetOutDir -Force | Out-Null

$targetId = ''
$adapter = ''
$interfacePlaceholder = ''
$status = 'needs-interface'
$selectedInterface = $InterfaceName
$blockedReasons = @()
$commands = @()
$existingScriptRefs = @()
$handoffKind = 'native-guarded-live'

if ($Target -eq 'windows-npcap') {
  $targetId = 'target.windows.npcap.full_link'
  $adapter = 'npcap'
  $interfacePlaceholder = '<NPF_INTERFACE_NAME>'
} elseif ($Target -eq 'linux-raw') {
  $targetId = 'target.linux.raw_udp_pcap.full_link'
  $adapter = 'raw-socket'
  $interfacePlaceholder = '<RAW_SOCKET_INTERFACE_NAME>'
} else {
  $targetId = 'target.stm32.threadx.mac_can_uart'
  $adapter = 'threadx-bsp'
  $interfacePlaceholder = '<STM32_BOARD_PROFILE>'
  $handoffKind = 'embedded-bsp-placeholder'
}

if ($Target -eq 'stm32-threadx') {
  $status = 'blocked'
  $selectedInterface = if ($BoardProfile -ne '') { $BoardProfile } else { '<STM32_THREADX_BSP_PROFILE>' }
  $blockedReasons = @(
    'missing STM32 BSP profile and board selection',
    'missing ThreadX build/project integration',
    'missing board-level MAC/DMA/CAN/UART HAL driver binding',
    'missing embedded packet/trace artifact path',
    'missing board smoke evidence and pcap/tshark or equivalent oracle'
  )
  $existingScriptRefs = @()
  $commands = @()
} else {
  if ($selectedInterface -eq '') {
    $selectedInterface = $interfacePlaceholder
    $status = 'needs-interface'
  } else {
    $status = 'ready'
  }

  $readinessOutDir = Join-Path $targetOutDir 'readiness'
  $bundleOutDir = Join-Path $targetOutDir 'bundle'
  $guardedOutDir = Join-Path $targetOutDir 'guarded-live'
  $bundleSummaryPath = Join-Path $bundleOutDir 'bundle-summary.json'
  $guardedSummaryPath = Join-Path $guardedOutDir 'guarded-live-run-summary.json'

  $readinessArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\native-readiness-gate.ps1',
    '-Adapter',
    $adapter,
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

  $bundleArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\native-live-evidence-bundle.ps1',
    '-Adapter',
    $adapter,
    '-OutDir',
    $bundleOutDir,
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
    $bundleArgs += @('-InterfaceName', $InterfaceName, '-RequireReady')
  }
  if ($SkipPcapArtifacts) {
    $bundleArgs += '-SkipPcapArtifacts'
  }
  if ($SkipTShark) {
    $bundleArgs += '-SkipTShark'
  }

  $guardedArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\run-native-live-evidence-bundle.ps1',
    '-BundleSummaryPath',
    $bundleSummaryPath,
    '-OutDir',
    $guardedOutDir,
    '-RequireReady',
    '-AllowLiveExecution',
    '-ConfirmInterfaceName',
    $selectedInterface
  )

  $guardedCheckArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-native-live-evidence-guarded-run.ps1',
    '-GuardedRunSummaryPath',
    $guardedSummaryPath,
    '-RootDir',
    $repoRoot,
    '-RequireLiveExecution',
    '-RequireReadyBundle',
    '-RequireExecutedLiveCommands'
  )
  if (-not $SkipPcapArtifacts) {
    $guardedCheckArgs += '-RequirePcapArtifactChecks'
  }
  if (-not $SkipTShark) {
    $guardedCheckArgs += '-RequirePcapTSharkChecks'
  }

  $commands = @(
    (New-TargetPlanCommand 'target no-live readiness gate' $readinessArgs $false 'Build no-live readiness evidence for the selected target adapter.')
    (New-TargetPlanCommand 'target no-live evidence bundle' $bundleArgs $false 'Build and check the no-live bundle that the guarded runner will consume.')
    (New-TargetPlanCommand 'target guarded live execution' $guardedArgs $true 'Run the existing guarded live runner after operator review and exact interface confirmation.')
    (New-TargetPlanCommand 'target guarded live summary checker' $guardedCheckArgs $false 'Check the guarded live run summary after live execution.')
  )
  $existingScriptRefs = @(
    'scripts\native-readiness-gate.ps1',
    'scripts\native-live-evidence-bundle.ps1',
    'scripts\run-native-live-evidence-bundle.ps1',
    'scripts\check-native-live-evidence-guarded-run.ps1'
  )
}

$commandText = @(
  '# Generated by scripts/link-readiness-handoff-target-plan.ps1',
  '# The generator only writes this plan; it does not execute these commands.',
  "# target=$Target status=$status"
)
if ($commands.Count -eq 0) {
  $commandText += '# No live or no-live commands are generated for this blocked target.'
  foreach ($reason in $blockedReasons) {
    $commandText += "# blocked: $reason"
  }
} else {
  foreach ($command in $commands) {
    $commandText += $command.command_line
  }
}
$commandText | Set-Content -LiteralPath $commandsTextPath -Encoding UTF8

$commandsTextSha = Get-TargetPlanFileHash $commandsTextPath
$digestText = @(
  "schema=lockwire.link-readiness-handoff-target.v1",
  "target=$Target",
  "target_id=$targetId",
  "status=$status",
  "adapter=$adapter",
  "selected=$selectedInterface",
  "commands_sha256=$commandsTextSha",
  "blocked=$($blockedReasons -join '|')"
) -join "`n"

$summary = [ordered]@{
  schema = 'lockwire.link-readiness-handoff-target.v1'
  target = $Target
  target_id = $targetId
  status = $status
  handoff_kind = $handoffKind
  adapter = $adapter
  selected_interface = $selectedInterface
  interface_placeholder = $interfacePlaceholder
  executes_live_io = $false
  may_open_device_now = $false
  workspace_root = $repoRoot
  out_dir = $targetOutDir
  summary_path = $summaryPath
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  plan_digest = Get-TargetPlanStringHash $digestText
  mode = $Mode
  policy = [ordered]@{
    existing_guarded_runner = 'scripts\run-native-live-evidence-bundle.ps1'
    existing_guarded_checker = 'scripts\check-native-live-evidence-guarded-run.ps1'
    require_operator_review = $true
    require_exact_interface_confirmation = $Target -ne 'stm32-threadx'
    skip_pcap_artifacts = [bool]$SkipPcapArtifacts
    skip_tshark = [bool]$SkipTShark
  }
  existing_script_refs = @($existingScriptRefs)
  commands = @($commands)
  blocked_reasons = @($blockedReasons)
  digest_source = $digestText
}

$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Output "link_readiness_handoff_target=$Target"
Write-Output "link_readiness_handoff_status=$status"
Write-Output "link_readiness_handoff_plan=$summaryPath"
Write-Output "link_readiness_handoff_commands=$commandsTextPath"
Write-Output "link_readiness_handoff_executes_live_io=false"
Write-Output "link_readiness_handoff_digest=$($summary.plan_digest)"
