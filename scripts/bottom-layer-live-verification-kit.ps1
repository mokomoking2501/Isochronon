param(
  [string]$OutDir = '_build\bottom-layer-live-verification-kit',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>',
  [ValidateSet('all', 'moonecat', 'profinet')]
  [string]$Provider = 'all',
  [ValidateSet('wasm-gc', 'native', 'js')]
  [string]$Target = 'wasm-gc',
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

function Resolve-BottomLayerKitPath([string]$Path, [string]$BaseDir) {
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-BottomLayerKitSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-BottomLayerKitStringHash([string]$Text) {
  return Get-BottomLayerKitSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-BottomLayerKitFileHash([string]$Path) {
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

function Get-BottomLayerKitFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-BottomLayerKitArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-BottomLayerKitCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-BottomLayerKitArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-BottomLayerKitArg $_ })
  return $parts -join ' '
}

function Set-BottomLayerKitUtf8NoBomContent([string]$Path, [string]$Text) {
  $encoding = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Invoke-BottomLayerKitPowerShell(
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
    command_text = Format-BottomLayerKitCommand 'powershell' $ProcessArgs
    exit_code = $exitCode
    stdout_path = $StdoutPath
    stdout_bytes = Get-BottomLayerKitFileBytes $StdoutPath
    stdout_sha256 = Get-BottomLayerKitFileHash $StdoutPath
    stderr_path = $StderrPath
    stderr_bytes = Get-BottomLayerKitFileBytes $StderrPath
    stderr_sha256 = Get-BottomLayerKitFileHash $StderrPath
  }
}

function Read-BottomLayerKitJsonOrNull([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function New-BottomLayerKitArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-BottomLayerKitFileBytes $Path
    sha256 = Get-BottomLayerKitFileHash $Path
  }
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}
if ([string]::IsNullOrWhiteSpace($BoardId)) {
  throw '-BoardId is required'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-BottomLayerKitPath $OutDir $repoRoot
$logsDir = Join-Path $resolvedOutDir 'logs'
$multitargetOutDir = Join-Path $resolvedOutDir 'multitarget-link-evidence'
$providerOutDir = Join-Path $resolvedOutDir 'provider-harness'
$kitPath = Join-Path $resolvedOutDir 'bottom-layer-live-verification-kit.json'
$commandsTextPath = Join-Path $resolvedOutDir 'bottom-layer-live-verification-kit.commands.txt'
$multitargetSummaryPath = Join-Path $multitargetOutDir 'multitarget-link-evidence-handoff-suite.json'
$providerManifestPath = Join-Path $providerOutDir 'provider-harness-handoff-manifest.json'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null
New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

$multitargetArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\multitarget-link-evidence-handoff-suite.ps1',
  '-OutDir',
  $multitargetOutDir,
  '-BoardId',
  $BoardId,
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
  $multitargetArgs += '-SkipPcapArtifacts'
}
if ($SkipTShark) {
  $multitargetArgs += '-SkipTShark'
}

$multitargetCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-multitarget-link-evidence-handoff-suite.ps1',
  '-SummaryPath',
  $multitargetSummaryPath,
  '-RequireNoLiveExecution',
  '-RequireHostTargets',
  '-RequireEmbeddedBlocked'
)
$providerArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\provider-harness-handoff-manifest.ps1',
  '-OutDir',
  $providerOutDir,
  '-Provider',
  $Provider,
  '-Target',
  $Target
)
$providerCheckArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-provider-harness-handoff-manifest.ps1',
  '-ManifestPath',
  $providerManifestPath,
  '-RequireNoLiveExecution',
  '-RequireEvidenceSlots'
)
if ($Provider -eq 'all') {
  $providerCheckArgs += '-RequireBothProviders'
}

$commandsText = @(
  '# Generated by scripts/bottom-layer-live-verification-kit.ps1',
  '# This kit only runs no-live handoff generators and checkers. It does not open NICs, run Linux raw socket live I/O, compile STM32/ThreadX BSP, or execute provider live commands.',
  (Format-BottomLayerKitCommand 'powershell' $multitargetArgs),
  (Format-BottomLayerKitCommand 'powershell' $multitargetCheckArgs),
  (Format-BottomLayerKitCommand 'powershell' $providerArgs),
  (Format-BottomLayerKitCommand 'powershell' $providerCheckArgs)
)
Set-BottomLayerKitUtf8NoBomContent $commandsTextPath (($commandsText -join [Environment]::NewLine) + [Environment]::NewLine)

$commands = @()
Push-Location $repoRoot
try {
  $commands += Invoke-BottomLayerKitPowerShell 'multitarget link evidence handoff suite' $multitargetArgs (Join-Path $logsDir 'multitarget-suite.stdout.txt') (Join-Path $logsDir 'multitarget-suite.stderr.txt')
  $commands += Invoke-BottomLayerKitPowerShell 'multitarget link evidence handoff suite checker' $multitargetCheckArgs (Join-Path $logsDir 'multitarget-suite-check.stdout.txt') (Join-Path $logsDir 'multitarget-suite-check.stderr.txt')
  $commands += Invoke-BottomLayerKitPowerShell 'provider harness handoff manifest' $providerArgs (Join-Path $logsDir 'provider-manifest.stdout.txt') (Join-Path $logsDir 'provider-manifest.stderr.txt')
  $commands += Invoke-BottomLayerKitPowerShell 'provider harness handoff manifest checker' $providerCheckArgs (Join-Path $logsDir 'provider-manifest-check.stdout.txt') (Join-Path $logsDir 'provider-manifest-check.stderr.txt')
} finally {
  Pop-Location
}

$multitargetSummary = Read-BottomLayerKitJsonOrNull $multitargetSummaryPath
$providerManifest = Read-BottomLayerKitJsonOrNull $providerManifestPath
$allCommandsPass = @($commands | Where-Object { [int]$_.exit_code -ne 0 }).Count -eq 0
$multitargetReady = $null -ne $multitargetSummary -and "$($multitargetSummary.status)" -eq 'handoff-suite-ready' -and -not [bool]$multitargetSummary.executes_live_io -and -not [bool]$multitargetSummary.may_open_device_now
$providerReady = $null -ne $providerManifest -and "$($providerManifest.status)" -eq 'handoff-manifest-ready' -and -not [bool]$providerManifest.executes_live_io -and -not [bool]$providerManifest.may_open_device_now
$status = if ($allCommandsPass -and $multitargetReady -and $providerReady) { 'verification-kit-ready' } else { 'failed' }

$blockedRequirements = @(
  [ordered]@{
    id = 'windows-npcap-live'
    status = 'blocked'
    reason = 'requires operator-selected Npcap interface plus explicit live runner authorization'
  },
  [ordered]@{
    id = 'linux-raw-live'
    status = 'blocked'
    reason = 'requires Linux host, raw socket capability, interface selection, and guarded live command execution'
  },
  [ordered]@{
    id = 'stm32-threadx-board'
    status = 'blocked'
    reason = 'requires BSP build, board flash, ThreadX/NetX runtime, and board-side MAC/CAN/UART evidence'
  },
  [ordered]@{
    id = 'pcap-tshark-oracle'
    status = 'blocked'
    reason = 'requires real pcap artifacts and Wireshark/TShark parse evidence after live execution'
  },
  [ordered]@{
    id = 'device-interoperability'
    status = 'blocked'
    reason = 'requires real EtherCAT/PROFINET/CANopen devices or certification oracle evidence'
  }
)

$providerLiveCliMigration = @(
  [ordered]@{
    id = 'moonecat-list-if-scan'
    from = 'MoonECAT/cmd/main live list-if and scan commands'
    to = 'fieldbus_core/moonecat_master_harness provider entry'
    status = 'handoff-required'
  },
  [ordered]@{
    id = 'profinet-dcp-rpc-pcap'
    from = 'profinet_master/cmd/main dcp, rpc-b4*, and pcap-baseline live commands'
    to = 'fieldbus_core/profinet_master_harness provider entry'
    status = 'handoff-required'
  }
)

$commandsTextSha = Get-BottomLayerKitFileHash $commandsTextPath
$multitargetSha = Get-BottomLayerKitFileHash $multitargetSummaryPath
$providerSha = Get-BottomLayerKitFileHash $providerManifestPath
$blockedIds = (@($blockedRequirements | ForEach-Object { "$($_.id)" }) -join ',')
$migrationIds = (@($providerLiveCliMigration | ForEach-Object { "$($_.id)" }) -join ',')
$digestText = @(
  'schema=isochronon.bottom-layer-live-verification-kit.v1',
  "status=$status",
  "provider_filter=$Provider",
  "target=$Target",
  "multitarget_sha256=$multitargetSha",
  "multitarget_digest=$(if ($null -ne $multitargetSummary) { "$($multitargetSummary.plan_digest)" } else { '' })",
  "provider_sha256=$providerSha",
  "provider_digest=$(if ($null -ne $providerManifest) { "$($providerManifest.manifest_digest)" } else { '' })",
  "commands_text_sha256=$commandsTextSha",
  "blocked=$blockedIds",
  "migration=$migrationIds"
) -join "`n"

$kit = [ordered]@{
  schema = 'isochronon.bottom-layer-live-verification-kit.v1'
  status = $status
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  provider_filter = $Provider
  target = $Target
  executes_live_io = $false
  may_open_device_now = $false
  live_evidence_present = $false
  composition_boundary = [ordered]@{
    lockwire_protocol_stack_dependency = 'none'
    protocol_stack_lockwire_dependency = 'none'
    composition_seam = 'fieldbus_core provider harness'
    provider_harness_boundary = 'fieldbus_core/*_harness'
  }
  multitarget_suite = [ordered]@{
    path = $multitargetSummaryPath
    sha256 = $multitargetSha
    digest = if ($null -ne $multitargetSummary) { "$($multitargetSummary.plan_digest)" } else { '' }
    status = if ($null -ne $multitargetSummary) { "$($multitargetSummary.status)" } else { 'missing' }
    target_count = if ($null -ne $multitargetSummary) { [int]$multitargetSummary.target_count } else { 0 }
  }
  provider_manifest = [ordered]@{
    path = $providerManifestPath
    sha256 = $providerSha
    digest = if ($null -ne $providerManifest) { "$($providerManifest.manifest_digest)" } else { '' }
    status = if ($null -ne $providerManifest) { "$($providerManifest.status)" } else { 'missing' }
    provider_count = if ($null -ne $providerManifest) { [int]$providerManifest.provider_count } else { 0 }
    handoff_count = if ($null -ne $providerManifest) { [int]$providerManifest.handoff_count } else { 0 }
    evidence_slot_count = if ($null -ne $providerManifest) { [int]$providerManifest.evidence_slot_count } else { 0 }
  }
  provider_live_cli_migration = $providerLiveCliMigration
  blocked_live_evidence = $blockedRequirements
  commands = @($commands)
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  artifacts = @(
    (New-BottomLayerKitArtifact 'bottom-layer kit commands text' $commandsTextPath)
    (New-BottomLayerKitArtifact 'multitarget handoff suite summary' $multitargetSummaryPath)
    (New-BottomLayerKitArtifact 'provider harness handoff manifest' $providerManifestPath)
  )
  kit_digest = Get-BottomLayerKitStringHash $digestText
  digest_source = $digestText
}

Set-BottomLayerKitUtf8NoBomContent $kitPath ($kit | ConvertTo-Json -Depth 12)

Write-Output 'bottom_layer_live_verification_kit=PASS'
Write-Output "status=$status"
Write-Output "kit_path=$kitPath"
Write-Output 'executes_live_io=false'
Write-Output "digest=$($kit.kit_digest)"

if ($status -ne 'verification-kit-ready') {
  exit 1
}
