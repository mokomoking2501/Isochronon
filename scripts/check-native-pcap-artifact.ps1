param(
  [Parameter(Mandatory = $true)]
  [string]$PcapPath,

  [int]$MinPackets = 1,
  [int]$ExpectedLinkType = 1,
  [string]$RequireEtherType = '',
  [switch]$AllowEmpty
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-CheckError([string]$Message) {
  $script:Errors += $Message
}

function Format-Hex16([int]$Value) {
  return ('0x{0:x4}' -f $Value)
}

function Parse-EtherType([string]$Text) {
  $trimmed = $Text.Trim()
  if ($trimmed -eq '') {
    return -1
  }
  if ($trimmed.StartsWith('0x') -or $trimmed.StartsWith('0X')) {
    return [Convert]::ToInt32($trimmed.Substring(2), 16)
  }
  if ($trimmed -match '^[0-9a-fA-F]{1,4}$' -and $trimmed -match '[a-fA-F]') {
    return [Convert]::ToInt32($trimmed, 16)
  }
  return [Convert]::ToInt32($trimmed, 10)
}

function Read-U16([byte[]]$Bytes, [int]$Offset, [bool]$LittleEndian) {
  if ($LittleEndian) {
    return [uint16]([int]$Bytes[$Offset] -bor ([int]$Bytes[$Offset + 1] -shl 8))
  }
  return [uint16](([int]$Bytes[$Offset] -shl 8) -bor [int]$Bytes[$Offset + 1])
}

function Read-U32([byte[]]$Bytes, [int]$Offset, [bool]$LittleEndian) {
  if ($LittleEndian) {
    return [uint32](
      [uint32]$Bytes[$Offset] -bor
      ([uint32]$Bytes[$Offset + 1] -shl 8) -bor
      ([uint32]$Bytes[$Offset + 2] -shl 16) -bor
      ([uint32]$Bytes[$Offset + 3] -shl 24)
    )
  }
  return [uint32](
    ([uint32]$Bytes[$Offset] -shl 24) -bor
    ([uint32]$Bytes[$Offset + 1] -shl 16) -bor
    ([uint32]$Bytes[$Offset + 2] -shl 8) -bor
    [uint32]$Bytes[$Offset + 3]
  )
}

function Get-Sha256Hex([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $hash = $sha.ComputeHash($Bytes)
    return (($hash | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

if ($MinPackets -lt 0) {
  Add-CheckError 'MinPackets must be >= 0'
}
if ($ExpectedLinkType -lt -1) {
  Add-CheckError 'ExpectedLinkType must be >= -1'
}

if (-not (Test-Path -LiteralPath $PcapPath)) {
  throw "Pcap artifact not found: $PcapPath"
}

$resolvedPath = (Resolve-Path -LiteralPath $PcapPath).ProviderPath
$bytes = [System.IO.File]::ReadAllBytes($resolvedPath)
$fileBytes = [int64]$bytes.Length

if ($fileBytes -lt 24) {
  Add-CheckError "pcap file is shorter than global header: $fileBytes bytes"
}

$littleEndian = $true
$timestampUnit = 'microsecond'
$magicName = 'unknown'

if ($fileBytes -ge 4) {
  $m0 = $bytes[0]
  $m1 = $bytes[1]
  $m2 = $bytes[2]
  $m3 = $bytes[3]
  if ($m0 -eq 0xd4 -and $m1 -eq 0xc3 -and $m2 -eq 0xb2 -and $m3 -eq 0xa1) {
    $littleEndian = $true
    $timestampUnit = 'microsecond'
    $magicName = 'classic-pcap-le'
  } elseif ($m0 -eq 0xa1 -and $m1 -eq 0xb2 -and $m2 -eq 0xc3 -and $m3 -eq 0xd4) {
    $littleEndian = $false
    $timestampUnit = 'microsecond'
    $magicName = 'classic-pcap-be'
  } elseif ($m0 -eq 0x4d -and $m1 -eq 0x3c -and $m2 -eq 0xb2 -and $m3 -eq 0xa1) {
    $littleEndian = $true
    $timestampUnit = 'nanosecond'
    $magicName = 'classic-pcap-ns-le'
  } elseif ($m0 -eq 0xa1 -and $m1 -eq 0xb2 -and $m2 -eq 0x3c -and $m3 -eq 0x4d) {
    $littleEndian = $false
    $timestampUnit = 'nanosecond'
    $magicName = 'classic-pcap-ns-be'
  } else {
    Add-CheckError ('unsupported pcap magic: {0:x2} {1:x2} {2:x2} {3:x2}' -f $m0, $m1, $m2, $m3)
  }
}

$versionMajor = 0
$versionMinor = 0
$snaplen = 0
$linktype = 0
$requiredEtherType = Parse-EtherType $RequireEtherType

if ($requiredEtherType -gt 0xffff) {
  Add-CheckError "RequireEtherType is out of range: $requiredEtherType"
}

if ($script:Errors.Count -eq 0) {
  $versionMajor = Read-U16 $bytes 4 $littleEndian
  $versionMinor = Read-U16 $bytes 6 $littleEndian
  $snaplen = [uint32](Read-U32 $bytes 16 $littleEndian)
  $linktype = [uint32](Read-U32 $bytes 20 $littleEndian)

  if ($versionMajor -ne 2 -or $versionMinor -ne 4) {
    Add-CheckError "pcap version must be 2.4, got $versionMajor.$versionMinor"
  }
  if ($snaplen -eq 0) {
    Add-CheckError 'snaplen must be > 0'
  }
  if ($ExpectedLinkType -ge 0 -and [int]$linktype -ne $ExpectedLinkType) {
    Add-CheckError "linktype must be $ExpectedLinkType, got $linktype"
  }
}

$offset = 24
$packetCount = 0
$capturedBytes = [int64]0
$etherTypeMatches = 0

while ($script:Errors.Count -eq 0 -and $offset -lt $fileBytes) {
  if (($offset + 16) -gt $fileBytes) {
    Add-CheckError "partial packet header at byte offset $offset"
    break
  }

  $includedLength = [uint32](Read-U32 $bytes ($offset + 8) $littleEndian)
  $originalLength = [uint32](Read-U32 $bytes ($offset + 12) $littleEndian)
  $packetOffset = $offset + 16
  $nextOffset64 = [int64]$packetOffset + [int64]$includedLength

  if ($includedLength -gt $originalLength) {
    Add-CheckError "packet[$packetCount] included length exceeds original length"
    break
  }
  if ($snaplen -gt 0 -and $includedLength -gt $snaplen) {
    Add-CheckError "packet[$packetCount] included length exceeds snaplen"
    break
  }
  if ($nextOffset64 -gt $fileBytes) {
    Add-CheckError "packet[$packetCount] payload is truncated"
    break
  }

  if ($requiredEtherType -ge 0 -and $includedLength -ge 14) {
    $etherType = (([int]$bytes[$packetOffset + 12] -shl 8) -bor [int]$bytes[$packetOffset + 13])
    if ($etherType -eq $requiredEtherType) {
      $etherTypeMatches += 1
    }
  }

  $packetCount += 1
  $capturedBytes += [int64]$includedLength
  $offset = [int]$nextOffset64
}

if ($script:Errors.Count -eq 0) {
  if (-not $AllowEmpty -and $packetCount -lt $MinPackets) {
    Add-CheckError "packet count must be >= $MinPackets, got $packetCount"
  }
  if ($requiredEtherType -ge 0 -and $etherTypeMatches -eq 0) {
    Add-CheckError "no packet matched required EtherType $(Format-Hex16 $requiredEtherType)"
  }
}

if ($script:Errors.Count -ne 0) {
  foreach ($errorText in $script:Errors) {
    Write-Output "ERROR: $errorText"
  }
  throw "native pcap artifact check failed with $($script:Errors.Count) error(s)"
}

$sha256 = Get-Sha256Hex $bytes
$summary = "native-pcap-artifact-check path=$resolvedPath magic=$magicName timestamp_unit=$timestampUnit packets=$packetCount linktype=$linktype snaplen=$snaplen packet_bytes=$capturedBytes file_bytes=$fileBytes sha256=$sha256"
if ($requiredEtherType -ge 0) {
  $summary = "$summary required_ether_type=$(Format-Hex16 $requiredEtherType) ether_type_matches=$etherTypeMatches"
}
Write-Output $summary
Write-Output "pcap_check=PASS path=$PcapPath"
