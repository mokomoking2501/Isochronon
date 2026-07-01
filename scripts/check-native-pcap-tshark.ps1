param(
  [Parameter(Mandatory = $true)]
  [string]$PcapPath,

  [string]$TSharkPath = '',
  [int]$MinPackets = 1,
  [string]$RequireEtherType = '',
  [switch]$AllowEmpty
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-CheckError([string]$Message) {
  $script:Errors += $Message
}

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

function Parse-EtherTypeText([string]$Text) {
  $trimmed = $Text.Trim().ToLowerInvariant()
  if ($trimmed -eq '') {
    return ''
  }
  if ($trimmed.StartsWith('0x')) {
    return '0x' + $trimmed.Substring(2).PadLeft(4, '0')
  }
  if ($trimmed -match '^[0-9a-f]{1,4}$') {
    return '0x' + $trimmed.PadLeft(4, '0')
  }
  $value = [Convert]::ToInt32($trimmed, 10)
  if ($value -lt 0 -or $value -gt 0xffff) {
    throw "EtherType out of range: $Text"
  }
  return ('0x{0:x4}' -f $value)
}

if ($MinPackets -lt 0) {
  Add-CheckError 'MinPackets must be >= 0'
}

if (-not (Test-Path -LiteralPath $PcapPath)) {
  throw "Pcap artifact not found: $PcapPath"
}

$resolvedPcapPath = (Resolve-Path -LiteralPath $PcapPath).ProviderPath
$resolvedTSharkPath = Resolve-TSharkPath $TSharkPath
$requiredEtherType = Parse-EtherTypeText $RequireEtherType

$versionOutput = & $resolvedTSharkPath -v 2>&1
$versionLine = if ($null -ne $versionOutput -and @($versionOutput).Count -gt 0) {
  "$(@($versionOutput)[0])"
} else {
  ''
}

$fieldArgs = @(
  '-r',
  $resolvedPcapPath,
  '-T',
  'fields',
  '-E',
  'separator=|',
  '-E',
  'occurrence=f',
  '-e',
  'frame.number',
  '-e',
  'frame.len',
  '-e',
  'eth.type'
)

$fieldOutput = & $resolvedTSharkPath @fieldArgs 2>&1
$fieldExitCode = $LASTEXITCODE
$fieldText = if ($null -eq $fieldOutput) {
  ''
} else {
  ($fieldOutput | ForEach-Object { "$_" }) -join "`n"
}

if ($fieldExitCode -ne 0) {
  Add-CheckError "tshark fields command failed with exit code $fieldExitCode"
}

$lines = @($fieldText -split "`r?`n" | Where-Object { $_ -ne '' })
$frameCount = 0
$etherTypeMatches = 0
$totalFrameBytes = [int64]0

if ($script:Errors.Count -eq 0) {
  foreach ($line in $lines) {
    $columns = @($line.Split([char]'|'))
    if ($columns.Count -lt 2) {
      Add-CheckError "unexpected tshark field line: $line"
      continue
    }
    $frameCount += 1
    $frameLen = 0
    if (-not [int]::TryParse($columns[1], [ref]$frameLen)) {
      Add-CheckError "invalid frame.len in tshark field line: $line"
      continue
    }
    $totalFrameBytes += $frameLen
    if ($requiredEtherType -ne '' -and $columns.Count -ge 3) {
      $observedEtherType = Parse-EtherTypeText $columns[2]
      if ($observedEtherType -eq $requiredEtherType) {
        $etherTypeMatches += 1
      }
    }
  }
}

if ($script:Errors.Count -eq 0) {
  if (-not $AllowEmpty -and $frameCount -lt $MinPackets) {
    Add-CheckError "frame count must be >= $MinPackets, got $frameCount"
  }
  if ($requiredEtherType -ne '' -and $etherTypeMatches -eq 0) {
    Add-CheckError "no tshark frame matched required EtherType $requiredEtherType"
  }
}

if ($script:Errors.Count -ne 0) {
  foreach ($errorText in $script:Errors) {
    Write-Output "ERROR: $errorText"
  }
  throw "native pcap tshark check failed with $($script:Errors.Count) error(s)"
}

$pcapSha256 = Get-FileSha256 $resolvedPcapPath
$fieldSha256 = Get-TextSha256 $fieldText
$summary = "native-pcap-tshark-check path=$resolvedPcapPath tshark=$resolvedTSharkPath version=`"$versionLine`" frames=$frameCount frame_bytes=$totalFrameBytes pcap_sha256=$pcapSha256 fields_sha256=$fieldSha256"
if ($requiredEtherType -ne '') {
  $summary = "$summary required_ether_type=$requiredEtherType ether_type_matches=$etherTypeMatches"
}

Write-Output $summary
Write-Output "tshark_check=PASS path=$PcapPath"
