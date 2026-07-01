param(
  [ValidateSet('native', 'wasm-gc', 'wasm')]
  [string]$Target = 'native',

  [ValidateSet('auto', 'npcap', 'raw-socket', 'both')]
  [string]$Adapter = 'auto',

  [string]$InterfaceName = '',
  [string]$OutDir = '_build\lockwire-live-preflight',
  [int]$TimeoutMs = 100,
  [int]$Attempts = 3,
  [string]$Filter = 'ether proto 0x88b5',
  [string]$Ethertype = '0x88b5',
  [string]$PayloadHex = 'de ad be ef',
  [switch]$AllowSend,
  [switch]$AllowCapture,
  [switch]$CheckPcapArtifacts,
  [switch]$CheckPcapWithTShark,
  [switch]$PlanOnly,
  [string]$ManifestPath = ''
)

$ErrorActionPreference = 'Stop'

$script:CommandIndex = 0
$script:CommandRecords = @()
$script:RunStatus = 'running'
$script:RunError = ''
$script:LogDir = ''
$script:ResolvedManifestPath = ''

function Quote-CommandArg([string]$Arg) {
  if ($Arg -match '[\s"]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function ConvertTo-SafeFileName([string]$Name) {
  $safe = $Name.ToLowerInvariant() -replace '[^a-z0-9]+', '-'
  $safe = $safe.Trim('-')
  if ($safe -eq '') {
    return 'command'
  }
  return $safe
}

function Get-PreflightFileHash([string]$Path) {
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

function Get-PreflightFileBytes([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Get-PreflightTextHash([string]$Text) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
    $hash = $sha.ComputeHash($bytes)
    return (($hash | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Format-ProcessCommand([string]$Executable, [string[]]$ProcessArgs) {
  $parts = @((Quote-CommandArg $Executable)) + ($ProcessArgs | ForEach-Object { Quote-CommandArg $_ })
  return $parts -join ' '
}

function Split-NonEmptyLines([string]$Text) {
  if ($Text -eq '') {
    return @()
  }
  return @($Text -split "`r?`n" | Where-Object { $_ -ne '' })
}

function Invoke-SnapshotTextCommand([string]$Name, [string]$Executable, [string[]]$ProcessArgs) {
  $stdoutPath = Join-Path ([System.IO.Path]::GetTempPath()) ("lockwire-preflight-snapshot-{0}.out" -f [System.Guid]::NewGuid().ToString('N'))
  $stderrPath = Join-Path ([System.IO.Path]::GetTempPath()) ("lockwire-preflight-snapshot-{0}.err" -f [System.Guid]::NewGuid().ToString('N'))
  $commandText = Format-ProcessCommand $Executable $ProcessArgs
  $exitCode = $null
  $errorText = ''

  try {
    & $Executable @ProcessArgs 1> $stdoutPath 2> $stderrPath
    $exitCode = $LASTEXITCODE
  } catch {
    $exitCode = -1
    $errorText = $_.Exception.Message
  }

  $stdout = if (Test-Path -LiteralPath $stdoutPath) {
    Get-Content -Raw -LiteralPath $stdoutPath
  } else {
    ''
  }
  $stderr = if (Test-Path -LiteralPath $stderrPath) {
    Get-Content -Raw -LiteralPath $stderrPath
  } else {
    ''
  }

  Remove-Item -LiteralPath $stdoutPath -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $stderrPath -Force -ErrorAction SilentlyContinue
  $stdoutText = if ($null -eq $stdout) { '' } else { "$stdout" }
  $stderrText = if ($null -eq $stderr) { '' } else { "$stderr" }

  return [ordered]@{
    name = $Name
    command = $commandText
    exit_code = $exitCode
    stdout = $stdoutText.Trim()
    stderr = $stderrText.Trim()
    error = $errorText
  }
}

function New-PreflightEnvironmentSnapshot {
  $hostOs = [Environment]::OSVersion.VersionString
  $processArch = ''
  try {
    $hostOs = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
    $processArch = [string][System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture
  } catch {
    $processArch = ''
  }

  $gitCommit = Invoke-SnapshotTextCommand 'git commit' 'git' @('rev-parse', '--short', 'HEAD')
  $gitStatus = Invoke-SnapshotTextCommand 'git status short' 'git' @('status', '--short')
  $moonVersion = Invoke-SnapshotTextCommand 'moon version' 'moon' @('--version')
  $snapshotErrors = @()

  foreach ($snapshotCommand in @($gitCommit, $gitStatus, $moonVersion)) {
    if ([int]$snapshotCommand['exit_code'] -ne 0) {
      $snapshotErrors += "$($snapshotCommand['name']) failed: $($snapshotCommand['stderr']) $($snapshotCommand['error'])".Trim()
    }
  }

  $gitStatusText = "$($gitStatus['stdout'])"
  $gitStatusLines = @(Split-NonEmptyLines $gitStatusText)
  $moonVersionLines = @(Split-NonEmptyLines "$($moonVersion['stdout'])")
  $gitCommitLines = @(Split-NonEmptyLines "$($gitCommit['stdout'])")

  return [ordered]@{
    snapshot_schema = 'lockwire.native-live-preflight.environment.v1'
    workspace_root = (Get-Location).ProviderPath
    host_os = $hostOs
    process_arch = $processArch
    powershell_version = "$($PSVersionTable.PSVersion)"
    git_commit = if ($gitCommitLines.Count -gt 0) { $gitCommitLines[0] } else { '' }
    git_dirty = ($gitStatusLines.Count -ne 0)
    git_status_line_count = $gitStatusLines.Count
    git_status_sha256 = Get-PreflightTextHash $gitStatusText
    git_status_short = $gitStatusLines
    moon_version = if ($moonVersionLines.Count -gt 0) { $moonVersionLines[0] } else { '' }
    snapshot_errors = $snapshotErrors
    tool_commands = @($gitCommit, $gitStatus, $moonVersion)
  }
}

function Uses-Npcap {
  return $Adapter -eq 'auto' -or $Adapter -eq 'both' -or $Adapter -eq 'npcap'
}

function Uses-RawSocket {
  return $Adapter -eq 'auto' -or $Adapter -eq 'both' -or $Adapter -eq 'raw-socket'
}

function Uses-LocalUdpLoopback {
  return $Target -eq 'native'
}

function FilterArgs {
  if ($Filter -eq '') {
    return @()
  }
  return @('--filter', $Filter)
}

function FrameArgs {
  return @('--ethertype', $Ethertype, '--payload-hex', $PayloadHex)
}

function Invoke-LoggedCommand(
  [string]$Name,
  [string]$Executable,
  [string[]]$ProcessArgs,
  [bool]$MayOpenNic
) {
  $script:CommandIndex += 1
  $commandText = Format-ProcessCommand $Executable $ProcessArgs
  $record = [ordered]@{
    index = $script:CommandIndex
    name = $Name
    may_open_nic = $MayOpenNic
    command = $commandText
    args = $ProcessArgs
    executed = (-not $PlanOnly)
    exit_code = $null
    status = 'planned'
    stdout_path = $null
    stdout_bytes = 0
    stdout_sha256 = $null
    stderr_path = $null
    stderr_bytes = 0
    stderr_sha256 = $null
  }
  $script:CommandRecords += $record

  Write-Output "## $Name may_open_nic=$($MayOpenNic.ToString().ToLowerInvariant())"
  Write-Output $commandText
  if ($PlanOnly) {
    return
  }

  $safeName = ConvertTo-SafeFileName $Name
  $stdoutPath = Join-Path $script:LogDir ("{0:D2}-{1}.stdout.txt" -f $script:CommandIndex, $safeName)
  $stderrPath = Join-Path $script:LogDir ("{0:D2}-{1}.stderr.txt" -f $script:CommandIndex, $safeName)
  $record['stdout_path'] = $stdoutPath
  $record['stderr_path'] = $stderrPath
  $record['status'] = 'running'

  & $Executable @ProcessArgs 1> $stdoutPath 2> $stderrPath
  $code = $LASTEXITCODE
  $record['exit_code'] = $code
  $record['stdout_bytes'] = Get-PreflightFileBytes $stdoutPath
  $record['stderr_bytes'] = Get-PreflightFileBytes $stderrPath
  $record['stdout_sha256'] = Get-PreflightFileHash $stdoutPath
  $record['stderr_sha256'] = Get-PreflightFileHash $stderrPath

  if (Test-Path -LiteralPath $stdoutPath) {
    Get-Content -LiteralPath $stdoutPath | ForEach-Object { Write-Output $_ }
  }
  if (Test-Path -LiteralPath $stderrPath) {
    Get-Content -LiteralPath $stderrPath | ForEach-Object { Write-Output $_ }
  }

  if ($code -ne 0) {
    $record['status'] = 'failed'
    throw "Lockwire preflight command failed with exit code ${code}: $commandText"
  }
  $record['status'] = 'passed'
}

function Invoke-LockwireCommand(
  [string]$Name,
  [string[]]$CommandArgs,
  [bool]$MayOpenNic
) {
  $moonArgs = @('run', '--target', $Target, 'lockwire\cmd\main', '--') + $CommandArgs
  Invoke-LoggedCommand $Name 'moon' $moonArgs $MayOpenNic
}

function Invoke-PcapArtifactCheck([string]$Name, [string]$PcapPath) {
  if (-not $CheckPcapArtifacts) {
    return
  }
  $checkerArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-native-pcap-artifact.ps1',
    '-PcapPath',
    $PcapPath,
    '-RequireEtherType',
    $Ethertype
  )
  Invoke-LoggedCommand $Name 'powershell' $checkerArgs $false
}

function Invoke-PcapTSharkCheck([string]$Name, [string]$PcapPath) {
  if (-not $CheckPcapWithTShark) {
    return
  }
  $checkerArgs = @(
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    'scripts\check-native-pcap-tshark.ps1',
    '-PcapPath',
    $PcapPath,
    '-RequireEtherType',
    $Ethertype
  )
  Invoke-LoggedCommand $Name 'powershell' $checkerArgs $false
}

if ($TimeoutMs -lt 0) {
  throw '-TimeoutMs must be non-negative'
}
if ($Attempts -lt 1) {
  throw '-Attempts must be at least 1'
}

$hasInterface = $InterfaceName -ne ''
$roundtripPcap = Join-Path $OutDir 'lockwire-roundtrip.pcap'
$capturePcap = Join-Path $OutDir 'lockwire-capture.pcap'
$rawRoundtripPcap = Join-Path $OutDir 'lockwire-raw-socket-roundtrip.pcap'
$script:ResolvedManifestPath = if ($ManifestPath -eq '') {
  Join-Path $OutDir 'preflight-manifest.json'
} else {
  $ManifestPath
}
$script:LogDir = Join-Path $OutDir 'logs'

function Write-PreflightManifest {
  if ($PlanOnly) {
    return
  }

  $parent = Split-Path -Parent $script:ResolvedManifestPath
  if ($parent -ne '') {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
  }

  $passedCount = ($script:CommandRecords | Where-Object { $_['status'] -eq 'passed' }).Count
  $failedCount = ($script:CommandRecords | Where-Object { $_['status'] -eq 'failed' }).Count
  $mayOpenCount = ($script:CommandRecords | Where-Object { $_['may_open_nic'] }).Count
  $executedCount = ($script:CommandRecords | Where-Object { $_['executed'] }).Count
  $manifest = [ordered]@{
    schema = 'lockwire.native-live-preflight.v1'
    generated_at_utc = (Get-Date).ToUniversalTime().ToString('o')
    run_status = $script:RunStatus
    run_error = $script:RunError
    target = $Target
    adapter = $Adapter
    plan_only = $PlanOnly.IsPresent
    interface_present = $hasInterface
    interface_name = $InterfaceName
    allow_send = $AllowSend.IsPresent
    allow_capture = $AllowCapture.IsPresent
    pcap_artifact_check_requested = $CheckPcapArtifacts.IsPresent
    pcap_artifact_checker = 'scripts\check-native-pcap-artifact.ps1'
    pcap_tshark_check_requested = $CheckPcapWithTShark.IsPresent
    pcap_tshark_checker = 'scripts\check-native-pcap-tshark.ps1'
    udp_loopback_smoke_included = (Uses-LocalUdpLoopback)
    live_attempt_permitted = ($hasInterface -and ($AllowSend.IsPresent -or $AllowCapture.IsPresent))
    timeout_ms = $TimeoutMs
    attempts = $Attempts
    filter = $Filter
    ethertype = $Ethertype
    payload_hex = $PayloadHex
    out_dir = $OutDir
    manifest_path = $script:ResolvedManifestPath
    log_dir = $script:LogDir
    capture_pcap_path = $capturePcap
    roundtrip_pcap_path = $roundtripPcap
    raw_socket_roundtrip_pcap_path = $rawRoundtripPcap
    environment = New-PreflightEnvironmentSnapshot
    command_count = $script:CommandRecords.Count
    executed_command_count = $executedCount
    passed_command_count = $passedCount
    failed_command_count = $failedCount
    may_open_nic_command_count = $mayOpenCount
    commands = $script:CommandRecords
  }

  $manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $script:ResolvedManifestPath -Encoding UTF8
  Write-Output "manifest_path=$script:ResolvedManifestPath"
}

try {
  Write-Output "lockwire native live preflight target=$Target adapter=$Adapter plan_only=$($PlanOnly.IsPresent.ToString().ToLowerInvariant())"
  Write-Output "interface_present=$($hasInterface.ToString().ToLowerInvariant()) allow_send=$($AllowSend.IsPresent.ToString().ToLowerInvariant()) allow_capture=$($AllowCapture.IsPresent.ToString().ToLowerInvariant())"

  if (-not $PlanOnly) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
    New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null
  }

  if (Uses-LocalUdpLoopback) {
    Invoke-LockwireCommand 'udp loopback smoke' @('udp-loopback-smoke', '--timeout-ms', "$TimeoutMs") $false
  }

  if (Uses-Npcap) {
    Invoke-LockwireCommand 'npcap interface discovery' @('npcap-list-ifaces') $false
    Invoke-LockwireCommand 'npcap send dry-run without interface or allow flag' (@('npcap-send-smoke', '--timeout-ms', "$TimeoutMs") + (FrameArgs)) $false
    Invoke-LockwireCommand 'npcap roundtrip dry-run without interface or allow flags' (@('npcap-roundtrip-smoke', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FilterArgs) + (FrameArgs)) $false
    Invoke-LockwireCommand 'npcap capture artifact dry-run without interface or allow flag' (@('npcap-capture-pcap', '--out', $capturePcap, '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $false
  }

  if (Uses-RawSocket) {
    Invoke-LockwireCommand 'raw socket interface discovery' @('raw-socket-list-ifaces') $false
    Invoke-LockwireCommand 'raw socket dry-run without interface or allow flags' (@('raw-socket-smoke', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FrameArgs)) $false
  }

  if (-not $hasInterface) {
    Write-Output 'no interface supplied; live/manual open commands were skipped'
  } elseif (-not $AllowSend -and -not $AllowCapture) {
    Write-Output 'interface supplied without -AllowSend or -AllowCapture; live/manual open commands were skipped'
  } else {
    if (Uses-Npcap) {
      if ($AllowCapture) {
        Invoke-LockwireCommand 'npcap live capture smoke' (@('npcap-live-smoke', '--iface', $InterfaceName, '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
        Invoke-LockwireCommand 'npcap capture pcap artifact' (@('npcap-capture-pcap', '--iface', $InterfaceName, '--out', $capturePcap, '--allow-capture', '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
        Invoke-PcapArtifactCheck 'check npcap capture pcap artifact' $capturePcap
        Invoke-PcapTSharkCheck 'tshark check npcap capture pcap artifact' $capturePcap
        Invoke-LockwireCommand 'npcap capture frame pool' (@('npcap-capture-frame-pool', '--iface', $InterfaceName, '--allow-capture', '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
      }
      if ($AllowSend) {
        Invoke-LockwireCommand 'npcap send smoke' (@('npcap-send-smoke', '--iface', $InterfaceName, '--allow-send', '--timeout-ms', "$TimeoutMs") + (FrameArgs)) $true
      }
      if ($AllowSend -and $AllowCapture) {
        Invoke-LockwireCommand 'npcap send capture roundtrip smoke' (@('npcap-roundtrip-smoke', '--iface', $InterfaceName, '--allow-send', '--allow-capture', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FilterArgs) + (FrameArgs)) $true
        Invoke-LockwireCommand 'npcap roundtrip pcap artifact' (@('npcap-roundtrip-pcap', '--iface', $InterfaceName, '--out', $roundtripPcap, '--allow-send', '--allow-capture', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FilterArgs) + (FrameArgs)) $true
        Invoke-PcapArtifactCheck 'check npcap roundtrip pcap artifact' $roundtripPcap
        Invoke-PcapTSharkCheck 'tshark check npcap roundtrip pcap artifact' $roundtripPcap
      }
    }

    if (Uses-RawSocket) {
      $rawArgs = @('raw-socket-smoke', '--iface', $InterfaceName, '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FrameArgs)
      if ($AllowSend) {
        $rawArgs += '--allow-send'
      }
      if ($AllowCapture) {
        $rawArgs += '--allow-capture'
      }
      Invoke-LockwireCommand 'raw socket manual smoke' $rawArgs $true
      if ($AllowSend -and $AllowCapture) {
        $rawPcapArgs = @('raw-socket-roundtrip-pcap', '--iface', $InterfaceName, '--out', $rawRoundtripPcap, '--allow-send', '--allow-capture', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FrameArgs)
        Invoke-LockwireCommand 'raw socket roundtrip pcap artifact' $rawPcapArgs $true
        Invoke-PcapArtifactCheck 'check raw socket roundtrip pcap artifact' $rawRoundtripPcap
        Invoke-PcapTSharkCheck 'tshark check raw socket roundtrip pcap artifact' $rawRoundtripPcap
      }
    }
  }

  $script:RunStatus = 'passed'
} catch {
  $script:RunStatus = 'failed'
  $script:RunError = $_.Exception.Message
  throw
} finally {
  Write-PreflightManifest
}
