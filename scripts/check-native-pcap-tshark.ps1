param(
  [Parameter(Mandatory = $true)]
  [string]$PcapPath,

  [string]$TSharkPath = '',
  [int]$MinPackets = 1,
  [string]$RequireEtherType = '',
  [switch]$AllowEmpty
)

# D77 thinned: this script keeps only external actions (locate tshark, invoke
# tshark -T fields, compute file/text SHA256). Schema/field/policy validation
# is delegated to the MoonBit oracle at lockwire/test/cmd/main via `moon run`.

$ErrorActionPreference = 'Stop'

function Resolve-TSharkPath([string]$ExplicitPath) {
  if ($ExplicitPath -ne '') {
    if (-not (Test-Path -LiteralPath $ExplicitPath)) {
      throw "tshark not found at explicit path: $ExplicitPath"
    }
    return (Resolve-Path -LiteralPath $ExplicitPath).ProviderPath
  }
  $command = Get-Command tshark -ErrorAction SilentlyContinue
  if ($null -ne $command) {
    return $command.Source
  }
  foreach ($candidate in @(
      'C:\Program Files\Wireshark\tshark.exe',
      'C:\Program Files (x86)\Wireshark\tshark.exe'
    )) {
    if (Test-Path -LiteralPath $candidate) {
      return $candidate
    }
  }
  throw 'tshark not found; install Wireshark or pass -TSharkPath'
}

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

function Get-TextSha256([string]$Text) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
    $hash = $sha.ComputeHash($bytes)
    return (($hash | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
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
$resolvedTSharkPath = Resolve-TSharkPath $TSharkPath

$versionOutput = & $resolvedTSharkPath -v 2>&1
$versionLine = if ($null -ne $versionOutput -and @($versionOutput).Count -gt 0) {
  "$(@($versionOutput)[0])"
} else {
  ''
}

$fieldArgs = @(
  '-r', $resolvedPcapPath,
  '-T', 'fields',
  '-E', 'separator=|',
  '-E', 'occurrence=f',
  '-e', 'frame.number',
  '-e', 'frame.len',
  '-e', 'eth.type'
)
$fieldOutput = & $resolvedTSharkPath @fieldArgs 2>&1
if ($LASTEXITCODE -ne 0) {
  throw "tshark fields command failed with exit code $LASTEXITCODE"
}
$fieldText = if ($null -eq $fieldOutput) { '' } else { ($fieldOutput | ForEach-Object { "$_" }) -join "`n" }

# Write tshark fields text to a temp file for the oracle to read.
$fieldsFile = [System.IO.Path]::GetTempFileName()
[System.IO.File]::WriteAllText($fieldsFile, $fieldText)

$pcapSha256 = Get-FileSha256 $resolvedPcapPath
$fieldSha256 = Get-TextSha256 $fieldText

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'tshark-fields',
  '--fields-file', $fieldsFile,
  '--min-packets', "$MinPackets")
if ($RequireEtherType -ne '') {
  $oracleArgs += @('--ether-type', $RequireEtherType)
}
if ($AllowEmpty) {
  $oracleArgs += '--allow-empty'
}
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE
Remove-Item -LiteralPath $fieldsFile -ErrorAction SilentlyContinue

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

$summary = "native-pcap-tshark-check path=$resolvedPcapPath tshark=$resolvedTSharkPath version=`"$versionLine`" pcap_sha256=$pcapSha256 fields_sha256=$fieldSha256"
if ($RequireEtherType -ne '') {
  $summary = "$summary required_ether_type=$RequireEtherType"
}
Write-Output $summary
if ($oracleExitCode -ne 0) {
  throw "tshark oracle check failed (exit $oracleExitCode)"
}
Write-Output "tshark_check=PASS path=$PcapPath"
