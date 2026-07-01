param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveAttempt,
  [switch]$RequireLiveAttempt,
  [switch]$RequirePcapArtifactChecks,
  [switch]$RequirePcapTSharkChecks,
  [switch]$RequireUdpLoopbackSmoke,
  [switch]$RequireNpcapInterfaceDiscovery,
  [switch]$RequireNpcapNoLiveDryRuns,
  [int]$MinNpcapInterfaceCount = 1,
  [switch]$RequireRawSocketInterfaceDiscovery,
  [switch]$RequireRawSocketNoLiveDryRuns,
  [int]$MinRawSocketInterfaceCount = 0,
  [switch]$RequireEnvironmentSnapshot,
  [switch]$RequireLiveEvidenceFields,
  [switch]$AllowFailedCommands
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-CheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-EvidencePath([string]$Path) {
  if ($Path -eq '') {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $RootDir $Path
}

function Get-EvidenceFileBytes([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Get-EvidenceFileHash([string]$Path) {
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

function Require-String([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-CheckError "$Field is required"
  }
}

function Command-HasArg([object]$Command, [string]$Arg) {
  return @($Command.args | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Command-MustHaveArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (-not (Command-HasArg $Command $Arg)) {
    Add-CheckError "$prefix must include $Arg"
  }
}

function Command-MustNotHaveArg([object]$Command, [string]$Arg, [string]$Prefix) {
  if (Command-HasArg $Command $Arg) {
    Add-CheckError "$prefix must not include $Arg"
  }
}

function Get-LiveEvidenceTokensForCommand([object]$Command) {
  $name = "$($Command.name)"
  if ($name -eq 'npcap live capture smoke') {
    return @('live_capture_evidence=true')
  }
  if ($name -eq 'npcap capture pcap artifact') {
    return @('live_capture_evidence=true', 'artifact_evidence=true')
  }
  if ($name -eq 'npcap capture frame pool') {
    return @('live_capture_evidence=true', 'frame_pool_evidence=true', 'live_frame_pool_evidence=true')
  }
  if ($name -eq 'npcap send smoke') {
    return @('live_send_evidence=true')
  }
  if ($name -eq 'npcap send capture roundtrip smoke') {
    return @('live_send_evidence=true', 'live_capture_evidence=true', 'live_roundtrip_evidence=true')
  }
  if ($name -eq 'npcap roundtrip pcap artifact') {
    return @('live_roundtrip_evidence=true', 'artifact_evidence=true', 'live_roundtrip_pcap_evidence=true')
  }
  if ($name -eq 'raw socket manual smoke') {
    $tokens = @()
    $sendAllowed = Command-HasArg $Command '--allow-send'
    $captureAllowed = Command-HasArg $Command '--allow-capture'
    if ($sendAllowed) {
      $tokens += 'live_send_evidence=true'
    }
    if ($captureAllowed) {
      $tokens += 'live_capture_evidence=true'
    }
    if ($sendAllowed -and $captureAllowed) {
      $tokens += 'live_roundtrip_evidence=true'
    }
    return $tokens
  }
  if ($name -eq 'raw socket roundtrip pcap artifact') {
    return @(
      'live_send_evidence=true',
      'live_capture_evidence=true',
      'live_roundtrip_evidence=true',
      'artifact_evidence=true',
      'live_roundtrip_pcap_evidence=true'
    )
  }
  return @()
}

function Get-CommandStdoutText([object]$Command, [string]$Prefix) {
  $relativePath = "$($Command.stdout_path)"
  if ($relativePath -eq '') {
    Add-CheckError "$prefix.stdout_path is required for live evidence field checks"
    return ''
  }
  $resolvedPath = Resolve-EvidencePath $relativePath
  if (-not (Test-Path -LiteralPath $resolvedPath)) {
    Add-CheckError "$prefix.stdout_path does not exist for live evidence field checks: $relativePath"
    return ''
  }
  $content = Get-Content -Raw -LiteralPath $resolvedPath
  if ($null -eq $content) {
    return ''
  }
  return "$content"
}

function Require-LiveEvidenceTokens([object]$Command, [string]$Prefix) {
  $tokens = @(Get-LiveEvidenceTokensForCommand $Command)
  if ($tokens.Count -eq 0) {
    Add-CheckError "$prefix has no live evidence field policy for command name '$($Command.name)'"
    return
  }
  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in $tokens) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }
}

function Require-UdpLoopbackSmokeTokens([object]$Command, [string]$Prefix) {
  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in @(
      'loopback_smoke_passed=true',
      'timeout_is_benign=true',
      'local_loopback_evidence=true',
      'live_nic_evidence=false'
    )) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }
}

function Require-NpcapInterfaceDiscoveryTokens([object]$Command, [string]$Prefix) {
  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in @(
      'runtime_available=true',
      'listing_supported=true',
      'live_capture_evidence=false',
      'label=native.npcap.interface-list'
    )) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }

  $match = [regex]::Match($stdout, 'npcap-list-ifaces count=(?<count>[0-9]+)')
  if (-not $match.Success) {
    Add-CheckError "$prefix.stdout must contain npcap-list-ifaces count=N"
    return
  }

  $count = [int]$match.Groups['count'].Value
  if ($count -lt $MinNpcapInterfaceCount) {
    Add-CheckError "$prefix.stdout count $count is less than MinNpcapInterfaceCount $MinNpcapInterfaceCount"
  }
}

function Require-RawSocketInterfaceDiscoveryTokens([object]$Command, [string]$Prefix) {
  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in @(
      'surface_implemented=',
      'listing_supported=',
      'live_capture_evidence=false',
      'label=native.raw-socket.interface-list'
    )) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }

  $match = [regex]::Match($stdout, 'raw-socket-list-ifaces count=(?<count>[0-9]+)')
  if (-not $match.Success) {
    Add-CheckError "$prefix.stdout must contain raw-socket-list-ifaces count=N"
    return
  }

  $count = [int]$match.Groups['count'].Value
  if ($count -lt $MinRawSocketInterfaceCount) {
    Add-CheckError "$prefix.stdout count $count is less than MinRawSocketInterfaceCount $MinRawSocketInterfaceCount"
  }
}

function Require-NpcapNoLiveDryRunTokens([object]$Command, [string]$Prefix) {
  $name = "$($Command.name)"
  $tokens = @()
  if ($name -eq 'npcap send dry-run without interface or allow flag') {
    $tokens = @(
      'iface=<missing>',
      'allow_send=false',
      'attempted_open=false',
      'opened=false',
      'send_attempted=false',
      'live_send_evidence=false',
      'label=native.npcap.manual-send-smoke'
    )
  } elseif ($name -eq 'npcap roundtrip dry-run without interface or allow flags') {
    $tokens = @(
      'iface=<missing>',
      'allow_send=false',
      'allow_capture=false',
      'attempted_open=false',
      'opened=false',
      'filter_attempted=false',
      'filter_configured=false',
      'send_attempted=false',
      'capture_attempted=false',
      'matched=false',
      'live_send_evidence=false',
      'live_capture_evidence=false',
      'live_roundtrip_evidence=false',
      'label=native.npcap.send-capture-roundtrip'
    )
  } elseif ($name -eq 'npcap capture artifact dry-run without interface or allow flag') {
    $tokens = @(
      'iface=<missing>',
      'allow_capture=false',
      'attempted_open=false',
      'opened=false',
      'filter_attempted=false',
      'filter_configured=false',
      'capture_attempted=false',
      'pcap_write_attempted=false',
      'artifact_evidence=false',
      'live_capture_evidence=false',
      'label=native.npcap.capture-pcap-artifact'
    )
  } else {
    Add-CheckError "$prefix has no npcap no-live dry-run policy for command name '$($Command.name)'"
    return
  }

  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in $tokens) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }
}

function Require-RawSocketNoLiveDryRunTokens([object]$Command, [string]$Prefix) {
  if ("$($Command.name)" -ne 'raw socket dry-run without interface or allow flags') {
    Add-CheckError "$prefix has no raw socket no-live dry-run policy for command name '$($Command.name)'"
    return
  }

  $stdout = Get-CommandStdoutText $Command $Prefix
  foreach ($token in @(
      'iface=<missing>',
      'allow_send=false',
      'allow_capture=false',
      'attempted_open=false',
      'opened=false',
      'send_attempted=false',
      'capture_attempted=false',
      'matched=false',
      'live_send_evidence=false',
      'live_capture_evidence=false',
      'live_roundtrip_evidence=false',
      'label=native.raw-socket.manual-smoke'
    )) {
    if (-not $stdout.Contains($token)) {
      Add-CheckError "$prefix.stdout must contain $token"
    }
  }
}

if ($RootDir -eq '') {
  $RootDir = (Get-Location).ProviderPath
}

if ($MinNpcapInterfaceCount -lt 0) {
  Add-CheckError '-MinNpcapInterfaceCount must be 0 or greater'
}
if ($MinRawSocketInterfaceCount -lt 0) {
  Add-CheckError '-MinRawSocketInterfaceCount must be 0 or greater'
}

if (-not (Test-Path -LiteralPath $ManifestPath)) {
  throw "Manifest not found: $ManifestPath"
}

$manifest = Get-Content -Raw -LiteralPath $ManifestPath | ConvertFrom-Json
$commands = @($manifest.commands)

if ($manifest.schema -ne 'lockwire.native-live-preflight.v1') {
  Add-CheckError "schema must be lockwire.native-live-preflight.v1"
}
if ($manifest.run_status -notin @('passed', 'failed')) {
  Add-CheckError "run_status must be passed or failed"
}
if ($RequireNoLiveAttempt -and $RequireLiveAttempt) {
  Add-CheckError '-RequireNoLiveAttempt and -RequireLiveAttempt are mutually exclusive'
}
if (-not $AllowFailedCommands -and $manifest.run_status -eq 'failed') {
  Add-CheckError 'run_status is failed'
}

if ([int]$manifest.command_count -ne $commands.Count) {
  Add-CheckError "command_count does not match commands length"
}

$executedCount = @($commands | Where-Object { $_.executed }).Count
$passedCount = @($commands | Where-Object { $_.status -eq 'passed' }).Count
$failedCount = @($commands | Where-Object { $_.status -eq 'failed' }).Count
$mayOpenCount = @($commands | Where-Object { $_.may_open_nic }).Count

if ([int]$manifest.executed_command_count -ne $executedCount) {
  Add-CheckError "executed_command_count does not match commands"
}
if ([int]$manifest.passed_command_count -ne $passedCount) {
  Add-CheckError "passed_command_count does not match commands"
}
if ([int]$manifest.failed_command_count -ne $failedCount) {
  Add-CheckError "failed_command_count does not match commands"
}
if ([int]$manifest.may_open_nic_command_count -ne $mayOpenCount) {
  Add-CheckError "may_open_nic_command_count does not match commands"
}
if (-not $AllowFailedCommands -and $failedCount -ne 0) {
  Add-CheckError "failed command count is $failedCount"
}

if ($RequireNoLiveAttempt) {
  if ($manifest.live_attempt_permitted) {
    Add-CheckError 'live_attempt_permitted must be false'
  }
  if ($mayOpenCount -ne 0) {
    Add-CheckError "may_open_nic command count must be 0"
  }
}
if ($RequireLiveAttempt) {
  if (-not $manifest.live_attempt_permitted) {
    Add-CheckError 'live_attempt_permitted must be true'
  }
  if ($mayOpenCount -eq 0) {
    Add-CheckError 'at least one may_open_nic command is required'
  }
}
if ($RequireLiveEvidenceFields -and $mayOpenCount -eq 0) {
  Add-CheckError 'at least one may_open_nic command is required for live evidence field checks'
}

$pcapCheckCommands = @(
  $commands | Where-Object {
    "$($_.command)" -like '*check-native-pcap-artifact.ps1*'
  }
)

$pcapTSharkCheckCommands = @(
  $commands | Where-Object {
    "$($_.command)" -like '*check-native-pcap-tshark.ps1*'
  }
)

$udpLoopbackSmokeCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'udp loopback smoke'
  }
)

$npcapInterfaceDiscoveryCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'npcap interface discovery'
  }
)

$npcapSendDryRunCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'npcap send dry-run without interface or allow flag'
  }
)

$npcapRoundtripDryRunCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'npcap roundtrip dry-run without interface or allow flags'
  }
)

$npcapCaptureArtifactDryRunCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'npcap capture artifact dry-run without interface or allow flag'
  }
)

$npcapNoLiveDryRunCommands = @(
  $npcapSendDryRunCommands +
  $npcapRoundtripDryRunCommands +
  $npcapCaptureArtifactDryRunCommands
)

$rawSocketInterfaceDiscoveryCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'raw socket interface discovery'
  }
)

$rawSocketNoLiveDryRunCommands = @(
  $commands | Where-Object {
    "$($_.name)" -eq 'raw socket dry-run without interface or allow flags'
  }
)

if ($RequirePcapArtifactChecks) {
  if (-not $manifest.pcap_artifact_check_requested) {
    Add-CheckError 'pcap_artifact_check_requested must be true'
  }
  if ("$($manifest.pcap_artifact_checker)" -eq '') {
    Add-CheckError 'pcap_artifact_checker is required'
  }
  if ($pcapCheckCommands.Count -eq 0) {
    Add-CheckError 'at least one pcap artifact checker command is required'
  }
}

if ($RequirePcapTSharkChecks) {
  if (-not $manifest.pcap_tshark_check_requested) {
    Add-CheckError 'pcap_tshark_check_requested must be true'
  }
  if ("$($manifest.pcap_tshark_checker)" -eq '') {
    Add-CheckError 'pcap_tshark_checker is required'
  }
  if ($pcapTSharkCheckCommands.Count -eq 0) {
    Add-CheckError 'at least one pcap tshark checker command is required'
  }
}

if ($RequireUdpLoopbackSmoke) {
  if ("$($manifest.target)" -ne 'native') {
    Add-CheckError 'target must be native when -RequireUdpLoopbackSmoke is used'
  }
  if (-not $manifest.udp_loopback_smoke_included) {
    Add-CheckError 'udp_loopback_smoke_included must be true'
  }
  if ($udpLoopbackSmokeCommands.Count -eq 0) {
    Add-CheckError 'at least one udp loopback smoke command is required'
  }
}

if ($RequireNpcapInterfaceDiscovery) {
  if ("$($manifest.target)" -ne 'native') {
    Add-CheckError 'target must be native when -RequireNpcapInterfaceDiscovery is used'
  }
  if ($npcapInterfaceDiscoveryCommands.Count -eq 0) {
    Add-CheckError 'at least one npcap interface discovery command is required'
  }
}

if ($RequireNpcapNoLiveDryRuns) {
  if ($npcapSendDryRunCommands.Count -eq 0) {
    Add-CheckError 'at least one npcap send no-live dry-run command is required'
  }
  if ($npcapRoundtripDryRunCommands.Count -eq 0) {
    Add-CheckError 'at least one npcap roundtrip no-live dry-run command is required'
  }
  if ($npcapCaptureArtifactDryRunCommands.Count -eq 0) {
    Add-CheckError 'at least one npcap capture artifact no-live dry-run command is required'
  }
}

if ($RequireRawSocketInterfaceDiscovery) {
  if ("$($manifest.target)" -ne 'native') {
    Add-CheckError 'target must be native when -RequireRawSocketInterfaceDiscovery is used'
  }
  if ($rawSocketInterfaceDiscoveryCommands.Count -eq 0) {
    Add-CheckError 'at least one raw socket interface discovery command is required'
  }
}

if ($RequireRawSocketNoLiveDryRuns) {
  if ($rawSocketNoLiveDryRunCommands.Count -eq 0) {
    Add-CheckError 'at least one raw socket no-live dry-run command is required'
  }
}

if ($RequireEnvironmentSnapshot) {
  $environment = $manifest.environment
  if ($null -eq $environment) {
    Add-CheckError 'environment snapshot is required'
  } else {
    if ($environment.snapshot_schema -ne 'lockwire.native-live-preflight.environment.v1') {
      Add-CheckError 'environment.snapshot_schema must be lockwire.native-live-preflight.environment.v1'
    }
    Require-String $environment.workspace_root 'environment.workspace_root'
    Require-String $environment.host_os 'environment.host_os'
    Require-String $environment.powershell_version 'environment.powershell_version'
    Require-String $environment.git_commit 'environment.git_commit'
    Require-String $environment.git_status_sha256 'environment.git_status_sha256'
    Require-String $environment.moon_version 'environment.moon_version'

    if ($null -eq $environment.git_dirty) {
      Add-CheckError 'environment.git_dirty is required'
    }
    if ($null -eq $environment.git_status_line_count) {
      Add-CheckError 'environment.git_status_line_count is required'
    }

    $gitStatusLines = @($environment.git_status_short)
    if ($null -ne $environment.git_status_line_count -and [int]$environment.git_status_line_count -ne $gitStatusLines.Count) {
      Add-CheckError 'environment.git_status_line_count does not match git_status_short'
    }
    if ($null -ne $environment.git_dirty -and [bool]$environment.git_dirty -ne ($gitStatusLines.Count -ne 0)) {
      Add-CheckError 'environment.git_dirty does not match git_status_short'
    }

    $snapshotErrors = @($environment.snapshot_errors)
    if ($snapshotErrors.Count -ne 0) {
      Add-CheckError "environment.snapshot_errors must be empty"
    }

    $toolCommands = @($environment.tool_commands)
    if ($toolCommands.Count -lt 3) {
      Add-CheckError 'environment.tool_commands must include git commit, git status, and moon version'
    }
    for ($i = 0; $i -lt $toolCommands.Count; $i += 1) {
      $toolCommand = $toolCommands[$i]
      $prefix = "environment.tool_commands[$i]"
      Require-String $toolCommand.name "$prefix.name"
      Require-String $toolCommand.command "$prefix.command"
      if ($null -eq $toolCommand.exit_code) {
        Add-CheckError "$prefix.exit_code is required"
      } elseif ([int]$toolCommand.exit_code -ne 0) {
        Add-CheckError "$prefix.exit_code must be 0"
      }
    }
  }
}

for ($i = 0; $i -lt $udpLoopbackSmokeCommands.Count; $i += 1) {
  $command = $udpLoopbackSmokeCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "udp loopback smoke command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq 'udp-loopback-smoke' }).Count -eq 0) {
    Add-CheckError "udp loopback smoke command[$i] must include udp-loopback-smoke"
  }
}

for ($i = 0; $i -lt $npcapInterfaceDiscoveryCommands.Count; $i += 1) {
  $command = $npcapInterfaceDiscoveryCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "npcap interface discovery command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq 'npcap-list-ifaces' }).Count -eq 0) {
    Add-CheckError "npcap interface discovery command[$i] must include npcap-list-ifaces"
  }
  if ($RequireNpcapInterfaceDiscovery) {
    if (-not $command.executed) {
      Add-CheckError "npcap interface discovery command[$i] must be executed"
    }
    if ("$($command.status)" -ne 'passed') {
      Add-CheckError "npcap interface discovery command[$i] must pass"
    }
  }
}

for ($i = 0; $i -lt $npcapNoLiveDryRunCommands.Count; $i += 1) {
  $command = $npcapNoLiveDryRunCommands[$i]
  $name = "$($command.name)"
  if ($command.may_open_nic) {
    Add-CheckError "npcap no-live dry-run command[$i] must not be marked may_open_nic"
  }
  if ($RequireNpcapNoLiveDryRuns) {
    if (-not $command.executed) {
      Add-CheckError "npcap no-live dry-run command[$i] must be executed"
    }
    if ("$($command.status)" -ne 'passed') {
      Add-CheckError "npcap no-live dry-run command[$i] must pass"
    }
  }
  if ($name -eq 'npcap send dry-run without interface or allow flag') {
    Command-MustHaveArg $command 'npcap-send-smoke' "npcap send dry-run command[$i]"
    Command-MustNotHaveArg $command '--iface' "npcap send dry-run command[$i]"
    Command-MustNotHaveArg $command '--allow-send' "npcap send dry-run command[$i]"
  } elseif ($name -eq 'npcap roundtrip dry-run without interface or allow flags') {
    Command-MustHaveArg $command 'npcap-roundtrip-smoke' "npcap roundtrip dry-run command[$i]"
    Command-MustNotHaveArg $command '--iface' "npcap roundtrip dry-run command[$i]"
    Command-MustNotHaveArg $command '--allow-send' "npcap roundtrip dry-run command[$i]"
    Command-MustNotHaveArg $command '--allow-capture' "npcap roundtrip dry-run command[$i]"
  } elseif ($name -eq 'npcap capture artifact dry-run without interface or allow flag') {
    Command-MustHaveArg $command 'npcap-capture-pcap' "npcap capture artifact dry-run command[$i]"
    Command-MustNotHaveArg $command '--iface' "npcap capture artifact dry-run command[$i]"
    Command-MustNotHaveArg $command '--allow-capture' "npcap capture artifact dry-run command[$i]"
  }
}

for ($i = 0; $i -lt $rawSocketInterfaceDiscoveryCommands.Count; $i += 1) {
  $command = $rawSocketInterfaceDiscoveryCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "raw socket interface discovery command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq 'raw-socket-list-ifaces' }).Count -eq 0) {
    Add-CheckError "raw socket interface discovery command[$i] must include raw-socket-list-ifaces"
  }
  if ($RequireRawSocketInterfaceDiscovery) {
    if (-not $command.executed) {
      Add-CheckError "raw socket interface discovery command[$i] must be executed"
    }
    if ("$($command.status)" -ne 'passed') {
      Add-CheckError "raw socket interface discovery command[$i] must pass"
    }
  }
}

for ($i = 0; $i -lt $rawSocketNoLiveDryRunCommands.Count; $i += 1) {
  $command = $rawSocketNoLiveDryRunCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "raw socket no-live dry-run command[$i] must not be marked may_open_nic"
  }
  if ($RequireRawSocketNoLiveDryRuns) {
    if (-not $command.executed) {
      Add-CheckError "raw socket no-live dry-run command[$i] must be executed"
    }
    if ("$($command.status)" -ne 'passed') {
      Add-CheckError "raw socket no-live dry-run command[$i] must pass"
    }
  }
  Command-MustHaveArg $command 'raw-socket-smoke' "raw socket no-live dry-run command[$i]"
  Command-MustNotHaveArg $command '--iface' "raw socket no-live dry-run command[$i]"
  Command-MustNotHaveArg $command '--allow-send' "raw socket no-live dry-run command[$i]"
  Command-MustNotHaveArg $command '--allow-capture' "raw socket no-live dry-run command[$i]"
}

for ($i = 0; $i -lt $pcapCheckCommands.Count; $i += 1) {
  $command = $pcapCheckCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "pcap checker command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq '-PcapPath' }).Count -eq 0) {
    Add-CheckError "pcap checker command[$i] must include -PcapPath"
  }
  if (@($command.args | Where-Object { "$_" -eq '-RequireEtherType' }).Count -eq 0) {
    Add-CheckError "pcap checker command[$i] must include -RequireEtherType"
  }
}

for ($i = 0; $i -lt $pcapTSharkCheckCommands.Count; $i += 1) {
  $command = $pcapTSharkCheckCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "pcap tshark checker command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq '-PcapPath' }).Count -eq 0) {
    Add-CheckError "pcap tshark checker command[$i] must include -PcapPath"
  }
  if (@($command.args | Where-Object { "$_" -eq '-RequireEtherType' }).Count -eq 0) {
    Add-CheckError "pcap tshark checker command[$i] must include -RequireEtherType"
  }
}

for ($i = 0; $i -lt $commands.Count; $i += 1) {
  $command = $commands[$i]
  $prefix = "commands[$i]"

  if ([int]$command.index -ne ($i + 1)) {
    Add-CheckError "$prefix.index must be $($i + 1)"
  }
  Require-String $command.name "$prefix.name"
  Require-String $command.command "$prefix.command"
  if (@($command.args).Count -eq 0) {
    Add-CheckError "$prefix.args must not be empty"
  }
  if ($command.status -notin @('planned', 'running', 'passed', 'failed')) {
    Add-CheckError "$prefix.status is invalid"
  }
  if ($command.status -eq 'running') {
    Add-CheckError "$prefix.status must not remain running in a final manifest"
  }
  if ($command.executed) {
    if ($null -eq $command.exit_code) {
      Add-CheckError "$prefix.exit_code is required for executed command"
    }
    if ($command.status -eq 'passed' -and [int]$command.exit_code -ne 0) {
      Add-CheckError "$prefix passed with non-zero exit_code"
    }
    if ($command.status -eq 'failed' -and [int]$command.exit_code -eq 0) {
      Add-CheckError "$prefix failed with zero exit_code"
    }

    foreach ($streamName in @('stdout', 'stderr')) {
      $pathField = "${streamName}_path"
      $bytesField = "${streamName}_bytes"
      $hashField = "${streamName}_sha256"
      $relativePath = "$($command.$pathField)"
      if ($relativePath -eq '') {
        Add-CheckError "$prefix.$pathField is required"
        continue
      }
      $resolvedPath = Resolve-EvidencePath $relativePath
      if (-not (Test-Path -LiteralPath $resolvedPath)) {
        Add-CheckError "$prefix.$pathField does not exist: $relativePath"
        continue
      }
      $actualBytes = Get-EvidenceFileBytes $resolvedPath
      if ([int64]$command.$bytesField -ne $actualBytes) {
        Add-CheckError "$prefix.$bytesField mismatch"
      }
      $actualHash = Get-EvidenceFileHash $resolvedPath
      if ("$($command.$hashField)" -ne $actualHash) {
        Add-CheckError "$prefix.$hashField mismatch"
      }
    }
    if ($RequireLiveEvidenceFields -and $command.may_open_nic) {
      Require-LiveEvidenceTokens $command $prefix
    }
    if ($RequireUdpLoopbackSmoke -and "$($command.name)" -eq 'udp loopback smoke') {
      Require-UdpLoopbackSmokeTokens $command $prefix
    }
    if ($RequireNpcapInterfaceDiscovery -and "$($command.name)" -eq 'npcap interface discovery') {
      Require-NpcapInterfaceDiscoveryTokens $command $prefix
    }
    if ($RequireNpcapNoLiveDryRuns -and (@($npcapNoLiveDryRunCommands | Where-Object { $_.index -eq $command.index }).Count -ne 0)) {
      Require-NpcapNoLiveDryRunTokens $command $prefix
    }
    if ($RequireRawSocketInterfaceDiscovery -and "$($command.name)" -eq 'raw socket interface discovery') {
      Require-RawSocketInterfaceDiscoveryTokens $command $prefix
    }
    if ($RequireRawSocketNoLiveDryRuns -and (@($rawSocketNoLiveDryRunCommands | Where-Object { $_.index -eq $command.index }).Count -ne 0)) {
      Require-RawSocketNoLiveDryRunTokens $command $prefix
    }
  } elseif ($command.status -ne 'planned') {
    Add-CheckError "$prefix not executed command must remain planned"
  }
}

if ($script:Errors.Count -ne 0) {
  foreach ($errorText in $script:Errors) {
    Write-Output "ERROR: $errorText"
  }
  throw "native preflight manifest check failed with $($script:Errors.Count) error(s)"
}

$environmentState = if ($null -ne $manifest.environment) { 'present' } else { 'absent' }
$liveEvidencePolicy = if ($RequireLiveEvidenceFields) { 'required' } else { 'not-required' }
$tsharkPolicy = if ($RequirePcapTSharkChecks) { 'required' } else { 'not-required' }
$udpLoopbackPolicy = if ($RequireUdpLoopbackSmoke) { 'required' } else { 'not-required' }
$npcapDiscoveryPolicy = if ($RequireNpcapInterfaceDiscovery) { 'required' } else { 'not-required' }
$npcapNoLivePolicy = if ($RequireNpcapNoLiveDryRuns) { 'required' } else { 'not-required' }
$rawSocketDiscoveryPolicy = if ($RequireRawSocketInterfaceDiscovery) { 'required' } else { 'not-required' }
$rawSocketNoLivePolicy = if ($RequireRawSocketNoLiveDryRuns) { 'required' } else { 'not-required' }
Write-Output "native-preflight-manifest-check schema=$($manifest.schema) status=$($manifest.run_status) commands=$($commands.Count) executed=$executedCount may_open_nic=$mayOpenCount live_attempt_permitted=$($manifest.live_attempt_permitted) environment=$environmentState live_evidence_policy=$liveEvidencePolicy pcap_tshark_policy=$tsharkPolicy udp_loopback_policy=$udpLoopbackPolicy npcap_discovery_policy=$npcapDiscoveryPolicy npcap_no_live_policy=$npcapNoLivePolicy raw_socket_discovery_policy=$rawSocketDiscoveryPolicy raw_socket_no_live_policy=$rawSocketNoLivePolicy"
Write-Output "manifest_check=PASS path=$ManifestPath"
