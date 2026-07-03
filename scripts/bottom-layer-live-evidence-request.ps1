param(
  [string]$OutDir = '_build\bottom-layer-live-evidence-request',
  [string]$KitPath = '',
  [string]$WindowsInterfaceName = '<NPF_INTERFACE_NAME>',
  [string]$LinuxInterfaceName = '<RAW_SOCKET_INTERFACE_NAME>',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>',
  [string]$EvidenceRoot = '_build\bottom-layer-live-evidence-intake'
)

$ErrorActionPreference = 'Stop'

function Resolve-LiveRequestPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveRequestSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveRequestStringHash([string]$Text) {
  return Get-LiveRequestSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveRequestFileHash([string]$Path) {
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

function Get-LiveRequestFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Quote-LiveRequestArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-LiveRequestCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-LiveRequestArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-LiveRequestArg $_ })
  return $parts -join ' '
}

function Set-LiveRequestUtf8NoBomContent([string]$Path, [string]$Text) {
  $encoding = [System.Text.UTF8Encoding]::new($false)
  [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function New-LiveRequestArtifact([string]$Label, [string]$Path) {
  $present = -not [string]::IsNullOrWhiteSpace($Path) -and (Test-Path -LiteralPath $Path)
  $resolvedPath = if ($present) { (Resolve-Path -LiteralPath $Path).ProviderPath } else { $Path }
  return [ordered]@{
    label = $Label
    path = $resolvedPath
    present = $present
    bytes = Get-LiveRequestFileBytes $Path
    sha256 = Get-LiveRequestFileHash $Path
  }
}

function Read-LiveRequestJsonOrNull([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function New-LiveRequestCommandRecord(
  [string]$Name,
  [string]$Target,
  [string]$Phase,
  [string]$Executable,
  [string[]]$ProcessArgs,
  [bool]$MayOpenDevice,
  [bool]$MustBeRunByOperator
) {
  return [ordered]@{
    name = $Name
    target = $Target
    phase = $Phase
    executable = $Executable
    args = $ProcessArgs
    command_text = Format-LiveRequestCommand $Executable $ProcessArgs
    may_open_device_when_run = $MayOpenDevice
    must_be_run_by_operator = $MustBeRunByOperator
  }
}

if ([string]::IsNullOrWhiteSpace($BoardId)) {
  throw '-BoardId is required'
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = Resolve-LiveRequestPath $OutDir $repoRoot
$resolvedEvidenceRoot = Resolve-LiveRequestPath $EvidenceRoot $repoRoot
$resolvedKitPath = Resolve-LiveRequestPath $KitPath $repoRoot
$requestPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-request.json'
$commandsTextPath = Join-Path $resolvedOutDir 'bottom-layer-live-evidence-request.commands.txt'

New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null

$windowsOutDir = Join-Path $resolvedEvidenceRoot 'windows-npcap'
$linuxOutDir = Join-Path $resolvedEvidenceRoot 'linux-raw'
$threadxOutDir = Join-Path $resolvedEvidenceRoot 'stm32-threadx'
$completionOutDir = Join-Path $resolvedEvidenceRoot 'completion'
$windowsBundlePath = Join-Path $windowsOutDir 'bundle-summary.json'
$linuxBundlePath = Join-Path $linuxOutDir 'bundle-summary.json'
$windowsGuardedPath = Join-Path (Join-Path $windowsOutDir 'guarded-run') 'guarded-live-run-summary.json'
$linuxGuardedPath = Join-Path (Join-Path $linuxOutDir 'guarded-run') 'guarded-live-run-summary.json'
$threadxSummaryPath = Join-Path $threadxOutDir 'board.evidence-summary.json'
$completionSummaryPath = Join-Path $completionOutDir 'bottom-layer-live-evidence-completion.json'

$commands = @()
$commands += New-LiveRequestCommandRecord -Name 'windows npcap live evidence bundle' -Target 'windows-npcap' -Phase 'prepare-live-bundle' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-live-evidence-bundle.ps1',
  '-Adapter',
  'npcap',
  '-OutDir',
  $windowsOutDir,
  '-InterfaceName',
  $WindowsInterfaceName,
  '-RequireReady'
) -MayOpenDevice $false -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'windows npcap guarded live run' -Target 'windows-npcap' -Phase 'execute-live' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\run-native-live-evidence-bundle.ps1',
  '-BundleSummaryPath',
  $windowsBundlePath,
  '-AllowLiveExecution',
  '-ConfirmInterfaceName',
  $WindowsInterfaceName
) -MayOpenDevice $true -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'windows npcap guarded live evidence checker' -Target 'windows-npcap' -Phase 'check-live' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-guarded-run.ps1',
  '-GuardedRunSummaryPath',
  $windowsGuardedPath,
  '-RequireLiveExecution',
  '-RequireReadyBundle',
  '-RequireExecutedLiveCommands',
  '-RequirePcapArtifactChecks',
  '-RequirePcapTSharkChecks'
) -MayOpenDevice $false -MustBeRunByOperator $true

$commands += New-LiveRequestCommandRecord -Name 'linux raw live evidence bundle' -Target 'linux-raw' -Phase 'prepare-live-bundle' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-live-evidence-bundle.ps1',
  '-Adapter',
  'raw-socket',
  '-OutDir',
  $linuxOutDir,
  '-InterfaceName',
  $LinuxInterfaceName,
  '-RequireReady',
  '-MinRawSocketInterfaceCount',
  '1'
) -MayOpenDevice $false -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'linux raw guarded live run' -Target 'linux-raw' -Phase 'execute-live' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\run-native-live-evidence-bundle.ps1',
  '-BundleSummaryPath',
  $linuxBundlePath,
  '-AllowLiveExecution',
  '-ConfirmInterfaceName',
  $LinuxInterfaceName
) -MayOpenDevice $true -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'linux raw guarded live evidence checker' -Target 'linux-raw' -Phase 'check-live' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-live-evidence-guarded-run.ps1',
  '-GuardedRunSummaryPath',
  $linuxGuardedPath,
  '-RequireLiveExecution',
  '-RequireReadyBundle',
  '-RequireExecutedLiveCommands',
  '-RequirePcapArtifactChecks',
  '-RequirePcapTSharkChecks'
) -MayOpenDevice $false -MustBeRunByOperator $true

$commands += New-LiveRequestCommandRecord -Name 'stm32 threadx blocked evidence template' -Target 'stm32-threadx' -Phase 'prepare-board-template' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\threadx-board-evidence-summary-template.ps1',
  '-OutDir',
  $threadxOutDir,
  '-BoardId',
  $BoardId,
  '-Check'
) -MayOpenDevice $false -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'stm32 threadx complete board evidence checker' -Target 'stm32-threadx' -Phase 'check-board-evidence' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-threadx-board-evidence-summary.ps1',
  '-SummaryPath',
  $threadxSummaryPath,
  '-RequireCompleteEvidence'
) -MayOpenDevice $false -MustBeRunByOperator $true

$commands += New-LiveRequestCommandRecord -Name 'bottom layer live evidence completion' -Target 'all' -Phase 'summarize-completion' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\bottom-layer-live-evidence-completion.ps1',
  '-OutDir',
  $completionOutDir,
  '-KitPath',
  $resolvedKitPath,
  '-WindowsGuardedRunSummaryPath',
  $windowsGuardedPath,
  '-LinuxGuardedRunSummaryPath',
  $linuxGuardedPath,
  '-ThreadXBoardEvidenceSummaryPath',
  $threadxSummaryPath
) -MayOpenDevice $false -MustBeRunByOperator $true
$commands += New-LiveRequestCommandRecord -Name 'bottom layer live evidence completion checker' -Target 'all' -Phase 'check-completion' -Executable 'powershell' -ProcessArgs @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-bottom-layer-live-evidence-completion.ps1',
  '-SummaryPath',
  $completionSummaryPath,
  '-RequireNoLiveExecution',
  '-RequireComplete',
  '-RequireVerificationKit',
  '-RequireAllTargets'
) -MayOpenDevice $false -MustBeRunByOperator $true

$commandsText = @(
  '# Generated by scripts/bottom-layer-live-evidence-request.ps1',
  '# Run these commands on the appropriate hosts/board lab after replacing placeholder interface and board ids.',
  '# Commands marked may_open_device_when_run=true can open NIC/raw-socket devices only when the operator executes them.'
) + (@($commands) | ForEach-Object { $_.command_text })
Set-LiveRequestUtf8NoBomContent $commandsTextPath (($commandsText -join [Environment]::NewLine) + [Environment]::NewLine)

$kitJson = Read-LiveRequestJsonOrNull $resolvedKitPath
$targets = @(
  [ordered]@{
    target = 'windows-npcap'
    required_artifact = $windowsGuardedPath
    operator_inputs = @('Windows host with Npcap', 'selected NPF interface', 'Wireshark/TShark available')
    command_count = @($commands | Where-Object { "$($_.target)" -eq 'windows-npcap' }).Count
  },
  [ordered]@{
    target = 'linux-raw'
    required_artifact = $linuxGuardedPath
    operator_inputs = @('Linux host', 'raw socket capability', 'selected raw socket interface', 'Wireshark/TShark available')
    command_count = @($commands | Where-Object { "$($_.target)" -eq 'linux-raw' }).Count
  },
  [ordered]@{
    target = 'stm32-threadx'
    required_artifact = $threadxSummaryPath
    operator_inputs = @('STM32 board id', 'ThreadX BSP build', 'board flash/run', 'MAC/CAN/UART evidence artifacts')
    command_count = @($commands | Where-Object { "$($_.target)" -eq 'stm32-threadx' }).Count
  }
)

$commandsTextSha = Get-LiveRequestFileHash $commandsTextPath
$targetDigestText = (@($targets | ForEach-Object { "$($_.target)|$($_.required_artifact)|$($_.command_count)" }) -join "`n")
$commandDigestText = (@($commands | ForEach-Object { "$($_.target)|$($_.phase)|$($_.name)|$($_.may_open_device_when_run)|$($_.command_text)" }) -join "`n")
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-request.v1',
  "kit_sha256=$(Get-LiveRequestFileHash $resolvedKitPath)",
  "kit_digest=$(if ($null -ne $kitJson) { "$($kitJson.kit_digest)" } else { '' })",
  "windows_interface=$WindowsInterfaceName",
  "linux_interface=$LinuxInterfaceName",
  "board_id=$BoardId",
  "targets=$targetDigestText",
  "commands=$commandDigestText",
  "commands_text_sha256=$commandsTextSha"
) -join "`n"

$request = [ordered]@{
  schema = 'isochronon.bottom-layer-live-evidence-request.v1'
  status = 'request-ready'
  workspace_root = $repoRoot
  out_dir = $resolvedOutDir
  executes_live_io = $false
  may_open_device_now = $false
  live_execution_delegated_to_operator = $true
  verification_kit = [ordered]@{
    path = $resolvedKitPath
    present = -not [string]::IsNullOrWhiteSpace($resolvedKitPath) -and (Test-Path -LiteralPath $resolvedKitPath)
    sha256 = Get-LiveRequestFileHash $resolvedKitPath
    digest = if ($null -ne $kitJson) { "$($kitJson.kit_digest)" } else { '' }
  }
  evidence_root = $resolvedEvidenceRoot
  windows_interface_name = $WindowsInterfaceName
  linux_interface_name = $LinuxInterfaceName
  board_id = $BoardId
  targets = $targets
  commands = @($commands)
  commands_text_path = $commandsTextPath
  commands_text_sha256 = $commandsTextSha
  completion_summary_path = $completionSummaryPath
  artifacts = @(
    (New-LiveRequestArtifact 'request commands text' $commandsTextPath),
    (New-LiveRequestArtifact 'bottom-layer verification kit' $resolvedKitPath)
  )
  request_digest = Get-LiveRequestStringHash $digestText
  digest_source = $digestText
}

Set-LiveRequestUtf8NoBomContent $requestPath ($request | ConvertTo-Json -Depth 12)

Write-Output 'bottom_layer_live_evidence_request=PASS'
Write-Output "status=$($request.status)"
Write-Output "request_path=$requestPath"
Write-Output 'executes_live_io=false'
Write-Output "digest=$($request.request_digest)"
