param(
  [Parameter(Mandatory = $true)]
  [string]$PcapPath,

  [int]$MinPackets = 1,
  [int]$ExpectedLinkType = 1,
  [string]$RequireEtherType = '',
  [switch]$AllowEmpty
)

# D77 thinned: this script keeps only external actions (read the pcap file,
# compute its SHA256). Pcap header/frame/ether-type policy validation is
# delegated to the MoonBit oracle at lockwire/test/cmd/main via `moon run`.
# ExpectedLinkType is accepted for CLI compatibility but the oracle owns the
# link-type policy (default linktype==1 Ethernet).

$ErrorActionPreference = 'Stop'

function Get-FileSha256([string]$Path) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead((Resolve-Path -LiteralPath $Path).ProviderPath)
  try {
    $hash = $sha.ComputeHash($stream)
    return (($hash | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

if ($MinPackets -lt 0) {
  throw 'MinPackets must be >= 0'
}
if (-not (Test-Path -LiteralPath $PcapPath)) {
  throw "Pcap artifact not found: $PcapPath"
}

$resolvedPcapPath = (Resolve-Path -LiteralPath $PcapPath).ProviderPath
$pcapSha256 = Get-FileSha256 $resolvedPcapPath

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'pcap-artifact',
  '--pcap-path', $resolvedPcapPath,
  '--min-packets', "$MinPackets")
if ($RequireEtherType -ne '') {
  $oracleArgs += @('--ether-type', $RequireEtherType)
}
if ($AllowEmpty) {
  $oracleArgs += '--allow-empty'
}
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

$summary = "native-pcap-artifact-check path=$resolvedPcapPath pcap_sha256=$pcapSha256"
if ($RequireEtherType -ne '') {
  $summary = "$summary required_ether_type=$RequireEtherType"
}
Write-Output $summary
if ($oracleExitCode -ne 0) {
  throw "pcap artifact oracle check failed (exit $oracleExitCode)"
}
Write-Output "pcap_artifact_check=PASS path=$PcapPath"
