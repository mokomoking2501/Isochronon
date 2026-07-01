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
  [switch]$PlanOnly
)

$ErrorActionPreference = 'Stop'

function Quote-CommandArg([string]$Arg) {
  if ($Arg -match '[\s"]') {
    return '"' + ($Arg -replace '"', '\"') + '"'
  }
  return $Arg
}

function Format-MoonCommand([string[]]$MoonArgs) {
  return 'moon ' + (($MoonArgs | ForEach-Object { Quote-CommandArg $_ }) -join ' ')
}

function Uses-Npcap {
  return $Adapter -eq 'auto' -or $Adapter -eq 'both' -or $Adapter -eq 'npcap'
}

function Uses-RawSocket {
  return $Adapter -eq 'auto' -or $Adapter -eq 'both' -or $Adapter -eq 'raw-socket'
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

function Invoke-LockwireCommand(
  [string]$Name,
  [string[]]$CommandArgs,
  [bool]$MayOpenNic
) {
  $moonArgs = @('run', '--target', $Target, 'lockwire\cmd\main', '--') + $CommandArgs
  Write-Output "## $Name may_open_nic=$($MayOpenNic.ToString().ToLowerInvariant())"
  Write-Output (Format-MoonCommand $moonArgs)
  if ($PlanOnly) {
    return
  }
  & moon @moonArgs
  $code = $LASTEXITCODE
  if ($code -ne 0) {
    throw "Lockwire preflight command failed with exit code ${code}: $(Format-MoonCommand $moonArgs)"
  }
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

Write-Output "lockwire native live preflight target=$Target adapter=$Adapter plan_only=$($PlanOnly.IsPresent.ToString().ToLowerInvariant())"
Write-Output "interface_present=$($hasInterface.ToString().ToLowerInvariant()) allow_send=$($AllowSend.IsPresent.ToString().ToLowerInvariant()) allow_capture=$($AllowCapture.IsPresent.ToString().ToLowerInvariant())"

if (-not $PlanOnly) {
  New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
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
  return
}

if (-not $AllowSend -and -not $AllowCapture) {
  Write-Output 'interface supplied without -AllowSend or -AllowCapture; live/manual open commands were skipped'
  return
}

if (Uses-Npcap) {
  if ($AllowCapture) {
    Invoke-LockwireCommand 'npcap live capture smoke' (@('npcap-live-smoke', '--iface', $InterfaceName, '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
    Invoke-LockwireCommand 'npcap capture pcap artifact' (@('npcap-capture-pcap', '--iface', $InterfaceName, '--out', $capturePcap, '--allow-capture', '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
    Invoke-LockwireCommand 'npcap capture frame pool' (@('npcap-capture-frame-pool', '--iface', $InterfaceName, '--allow-capture', '--timeout-ms', "$TimeoutMs") + (FilterArgs)) $true
  }
  if ($AllowSend) {
    Invoke-LockwireCommand 'npcap send smoke' (@('npcap-send-smoke', '--iface', $InterfaceName, '--allow-send', '--timeout-ms', "$TimeoutMs") + (FrameArgs)) $true
  }
  if ($AllowSend -and $AllowCapture) {
    Invoke-LockwireCommand 'npcap send capture roundtrip smoke' (@('npcap-roundtrip-smoke', '--iface', $InterfaceName, '--allow-send', '--allow-capture', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FilterArgs) + (FrameArgs)) $true
    Invoke-LockwireCommand 'npcap roundtrip pcap artifact' (@('npcap-roundtrip-pcap', '--iface', $InterfaceName, '--out', $roundtripPcap, '--allow-send', '--allow-capture', '--timeout-ms', "$TimeoutMs", '--attempts', "$Attempts") + (FilterArgs) + (FrameArgs)) $true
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
}
