param(
  [ValidateSet('npcap', 'raw-socket')]
  [string]$Adapter = 'npcap',

  [string]$ReadinessOutDir = '_build\lockwire-native-readiness',
  [string]$ReadinessSummaryPath = '',
  [string]$ManifestPath = '',
  [string]$InterfaceName = '',
  [string]$LiveOutDir = '_build\lockwire-live-preflight',
  [string]$PlanPath = '',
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

function Quote-PlanCommandArg([string]$Arg) {
  if ($Arg -match '[\s"<>&|{}]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-PlanCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-PlanCommandArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-PlanCommandArg $_ })
  return $parts -join ' '
}

function Get-PlanFileHash([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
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

function Resolve-PlanInputPath([string]$Path, [string]$BaseDir) {
  if ($Path -eq '') {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  if (Test-Path -LiteralPath $Path) {
    return (Resolve-Path -LiteralPath $Path).ProviderPath
  }
  $candidate = Join-Path $BaseDir $Path
  if (Test-Path -LiteralPath $candidate) {
    return (Resolve-Path -LiteralPath $candidate).ProviderPath
  }
  return $Path
}

function Get-JsonFile([string]$Path, [string]$Label) {
  if (-not (Test-Path -LiteralPath $Path)) {
    throw "$Label not found: $Path"
  }
  return Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json
}

function New-NpcapInterfaceRecord([string]$Line) {
  if ($Line -notmatch '^(?<index>\d+)\t(?<name>\\Device\\NPF[^\t]+)\t(?<description>.*)$') {
    return $null
  }
  $index = [int]$Matches['index']
  $name = $Matches['name']
  $description = $Matches['description']
  $looksPhysical = ($description -match '(Ethernet|Intel|Realtek|Wi-Fi|Wireless)') -and
    ($description -notmatch '(WAN Miniport|Loopback|Virtual|Bluetooth|Tunnel|Hyper-V)')
  return [ordered]@{
    index = $index
    name = $name
    description = $description
    likely_physical = $looksPhysical
  }
}

function New-RawSocketInterfaceRecord([string]$Line) {
  if ($Line -notmatch '^(?<index>\d+)\t(?<name>[^\t]+)\t(?<description>.*)$') {
    return $null
  }
  $index = [int]$Matches['index']
  $name = $Matches['name']
  $description = $Matches['description']
  $looksPhysical = ($name -match '^(eth|en|eno|ens|enp|wlan|wl)') -and
    ($name -notmatch '^(lo|docker|br-|veth|virbr|tun|tap)')
  return [ordered]@{
    index = $index
    name = $name
    description = $description
    likely_physical = $looksPhysical
  }
}

function Get-PlanInterfacePlaceholder {
  if ($Adapter -eq 'raw-socket') {
    return '<RAW_SOCKET_INTERFACE_NAME>'
  }
  return '<NPF_INTERFACE_NAME>'
}

function Get-PlanDiscoveryCommandName {
  if ($Adapter -eq 'raw-socket') {
    return 'raw socket interface discovery'
  }
  return 'npcap interface discovery'
}

function New-PlanInterfaceRecord([string]$Line) {
  if ($Adapter -eq 'raw-socket') {
    return New-RawSocketInterfaceRecord $Line
  }
  return New-NpcapInterfaceRecord $Line
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}

$resolvedReadinessOutDir = if (Test-Path -LiteralPath $ReadinessOutDir) {
  (Resolve-Path -LiteralPath $ReadinessOutDir).ProviderPath
} else {
  $ReadinessOutDir
}
$resolvedSummaryPath = if ($ReadinessSummaryPath -eq '') {
  Join-Path $ReadinessOutDir 'readiness-summary.json'
} else {
  $ReadinessSummaryPath
}
$resolvedSummaryPath = Resolve-PlanInputPath $resolvedSummaryPath $ReadinessOutDir
$summary = Get-JsonFile $resolvedSummaryPath 'readiness summary'

if ($summary.schema -ne 'lockwire.native-readiness-gate.v1') {
  throw "readiness summary schema must be lockwire.native-readiness-gate.v1: $resolvedSummaryPath"
}
if ($summary.status -ne 'passed') {
  throw "readiness summary status must be passed before planning live evidence: $($summary.status)"
}

$resolvedManifestPath = if ($ManifestPath -ne '') {
  $ManifestPath
} elseif ($summary.manifest_path) {
  [string]$summary.manifest_path
} else {
  Join-Path $ReadinessOutDir 'preflight-manifest.json'
}
$resolvedManifestPath = Resolve-PlanInputPath $resolvedManifestPath $ReadinessOutDir
$manifest = Get-JsonFile $resolvedManifestPath 'preflight manifest'
if ($manifest.schema -ne 'lockwire.native-live-preflight.v1') {
  throw "preflight manifest schema must be lockwire.native-live-preflight.v1: $resolvedManifestPath"
}
if ($manifest.run_status -ne 'passed') {
  throw "preflight manifest run_status must be passed before planning live evidence: $($manifest.run_status)"
}
if ($manifest.live_attempt_permitted) {
  throw 'readiness manifest must be no-live; refusing to plan from a live-attempt manifest'
}

$discoveryCommandName = Get-PlanDiscoveryCommandName
$discoveryCommand = @($manifest.commands | Where-Object { $_.name -eq $discoveryCommandName } | Select-Object -First 1)
if ($discoveryCommand.Count -eq 0) {
  throw "preflight manifest does not contain $discoveryCommandName"
}
$discoveryStdoutPath = Resolve-PlanInputPath ([string]$discoveryCommand[0].stdout_path) $ReadinessOutDir
if (-not (Test-Path -LiteralPath $discoveryStdoutPath)) {
  throw "$discoveryCommandName stdout not found: $discoveryStdoutPath"
}

$interfaces = @()
Get-Content -LiteralPath $discoveryStdoutPath | ForEach-Object {
  $record = New-PlanInterfaceRecord $_
  if ($null -ne $record) {
    $interfaces += $record
  }
}

$interfacePlaceholder = Get-PlanInterfacePlaceholder
$selectedInterface = if ($InterfaceName -ne '') { $InterfaceName } else { $interfacePlaceholder }
$selectedKnown = $false
foreach ($iface in $interfaces) {
  if ($iface['name'] -eq $InterfaceName) {
    $selectedKnown = $true
  }
}
$status = if ($InterfaceName -eq '') { 'needs-interface' } elseif ($selectedKnown) { 'ready' } else { 'ready-unlisted-interface' }

$planDir = if ($PlanPath -eq '') {
  Join-Path $LiveOutDir 'plans'
} else {
  Split-Path -Parent $PlanPath
}
if ($planDir -eq '') {
  $planDir = '.'
}
New-Item -ItemType Directory -Path $planDir -Force | Out-Null
$resolvedPlanPath = if ($PlanPath -eq '') {
  Join-Path $planDir 'live-evidence-plan.json'
} else {
  $PlanPath
}
$commandTextPath = Join-Path $planDir 'live-evidence-plan.commands.txt'
$liveManifestPath = Join-Path $LiveOutDir 'preflight-manifest.json'

$planSend = $Mode -eq 'send-capture' -or $Mode -eq 'send-only'
$planCapture = $Mode -eq 'send-capture' -or $Mode -eq 'capture-only'
$planRawSocketPcapArtifact = $Adapter -eq 'raw-socket' -and $Mode -eq 'send-capture'
$includePcapChecks = if ($Adapter -eq 'raw-socket') {
  $planRawSocketPcapArtifact -and (-not $SkipPcapArtifacts)
} else {
  $planCapture -and (-not $SkipPcapArtifacts)
}
$includeTSharkChecks = if ($Adapter -eq 'raw-socket') {
  $planRawSocketPcapArtifact -and (-not $SkipTShark)
} else {
  $planCapture -and (-not $SkipTShark)
}

$runnerArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\native-live-preflight.ps1',
  '-Adapter',
  $Adapter,
  '-InterfaceName',
  $selectedInterface,
  '-OutDir',
  $LiveOutDir,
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
if ($planSend) {
  $runnerArgs += '-AllowSend'
}
if ($planCapture) {
  $runnerArgs += '-AllowCapture'
}
if ($includePcapChecks) {
  $runnerArgs += '-CheckPcapArtifacts'
}
if ($includeTSharkChecks) {
  $runnerArgs += '-CheckPcapWithTShark'
}

$checkerArgs = @(
  '-ExecutionPolicy',
  'Bypass',
  '-File',
  'scripts\check-native-preflight-manifest.ps1',
  '-ManifestPath',
  $liveManifestPath,
  '-RootDir',
  (Get-Location).ProviderPath,
  '-RequireLiveAttempt',
  '-RequireEnvironmentSnapshot',
  '-RequireLiveEvidenceFields'
)
if ($includePcapChecks) {
  $checkerArgs += '-RequirePcapArtifactChecks'
}
if ($includeTSharkChecks) {
  $checkerArgs += '-RequirePcapTSharkChecks'
}

$runnerCommand = Format-PlanCommand 'powershell' $runnerArgs
$checkerCommand = Format-PlanCommand 'powershell' $checkerArgs
$commandLines = @(
  '# Generated by scripts/native-live-evidence-plan.ps1',
  '# Review the selected interface before running. The commands below may open a NIC.',
  '# This plan generator does not execute live I/O.',
  $runnerCommand,
  $checkerCommand
)
$commandLines | Set-Content -LiteralPath $commandTextPath -Encoding UTF8

$warnings = @()
if ($InterfaceName -eq '') {
  $warnings += "No -InterfaceName was supplied; generated commands contain $interfacePlaceholder placeholder."
}
if ($InterfaceName -ne '' -and (-not $selectedKnown)) {
  $warnings += 'Selected interface was not present in the readiness discovery output.'
}
if ($Mode -eq 'send-only') {
  $warnings += 'send-only mode cannot produce pcap artifact or TShark evidence.'
}
if ($Adapter -eq 'raw-socket' -and $Mode -eq 'capture-only' -and (-not $SkipPcapArtifacts -or -not $SkipTShark)) {
  $warnings += 'raw-socket capture-only mode has no standalone pcap artifact route; pcap/TShark checks are only planned for send-capture roundtrip.'
}

$plan = [ordered]@{
  schema = 'lockwire.native-live-evidence-plan.v1'
  generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
  status = $status
  adapter = $Adapter
  mode = $Mode
  interface_placeholder = $interfacePlaceholder
  executes_live_io = $false
  readiness_summary_path = $resolvedSummaryPath
  readiness_summary_sha256 = Get-PlanFileHash $resolvedSummaryPath
  readiness_manifest_path = $resolvedManifestPath
  readiness_manifest_sha256 = Get-PlanFileHash $resolvedManifestPath
  discovery_stdout_path = $discoveryStdoutPath
  discovery_stdout_sha256 = Get-PlanFileHash $discoveryStdoutPath
  candidate_interfaces = $interfaces
  selected_interface = $selectedInterface
  selected_interface_known = $selectedKnown
  live_out_dir = $LiveOutDir
  live_manifest_path = $liveManifestPath
  plan_path = $resolvedPlanPath
  command_text_path = $commandTextPath
  command_text_sha256 = Get-PlanFileHash $commandTextPath
  policy = [ordered]@{
    require_live_attempt = $true
    require_environment_snapshot = $true
    require_live_evidence_fields = $true
    require_pcap_artifact_checks = $includePcapChecks
    require_pcap_tshark_checks = $includeTSharkChecks
  }
  commands = @(
    [ordered]@{
      name = 'native live preflight'
      may_open_nic_when_run = $true
      command = $runnerCommand
      args = $runnerArgs
    },
    [ordered]@{
      name = 'native live manifest checker'
      may_open_nic_when_run = $false
      command = $checkerCommand
      args = $checkerArgs
    }
  )
  warnings = $warnings
}

$plan | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $resolvedPlanPath -Encoding UTF8

Write-Output "live_evidence_plan_status=$status"
Write-Output "live_evidence_plan_path=$resolvedPlanPath"
Write-Output "live_evidence_commands_path=$commandTextPath"
Write-Output "live_evidence_plan_executes_live_io=false"
Write-Output "candidate_interface_count=$($interfaces.Count)"
if ($InterfaceName -ne '') {
  Write-Output "selected_interface=$InterfaceName"
}
