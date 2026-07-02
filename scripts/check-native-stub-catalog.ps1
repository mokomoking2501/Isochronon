param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'

$pkgPath = Join-Path $RepoRoot 'lockwire\driver\native\moon.pkg'
$catalogPath = Join-Path $RepoRoot 'lockwire\driver\native\stub_catalog.mbt'

function Fail($Message) {
  Write-Error $Message
  exit 1
}

function UniqueCount($Items) {
  @($Items | Select-Object -Unique).Count
}

function ExtractQuotedFiles($body) {
  @(
    [regex]::Matches($body, '"(?<file>[^"]+)"') |
      ForEach-Object { $_.Groups['file'].Value }
  )
}

function ExtractBlockFiles($text, $key) {
  @(
    [regex]::Matches(
      $text,
      "$key\s*:\s*\[(?<body>.*?)\]",
      [System.Text.RegularExpressions.RegexOptions]::Singleline
    ) |
      ForEach-Object { ExtractQuotedFiles $_.Groups['body'].Value }
  )
}

function EnsureSubsetOf($Label, $Subset, $Superset) {
  $cleanSubset = @($Subset | Where-Object { $_ -ne $null -and $_ -ne '' })
  $extra = @($cleanSubset | Where-Object { $_ -notin $Superset })
  if ($extra.Count -gt 0) {
    Fail "$Label exports symbols outside allowed set: $($extra -join ', ')"
  }
}

function CompareFileSets($Label, $Expected, $Actual) {
  $missing = @($Expected | Where-Object { $_ -notin $Actual })
  $extra = @($Actual | Where-Object { $_ -notin $Expected })

  if ($missing.Count -gt 0) {
    Fail "$Label catalog is missing moon.pkg files: $($missing -join ', ')"
  }

  if ($extra.Count -gt 0) {
    Fail "$Label catalog contains files not listed in moon.pkg: $($extra -join ', ')"
  }
}

function CompareRawSocketAbi($Label, $Expected, $Actual) {
  $cleanExpected = @($Expected | Where-Object { $_ -ne $null -and $_ -ne '' })
  $cleanActual = @($Actual | Where-Object { $_ -ne $null -and $_ -ne '' })
  $missing = @($cleanExpected | Where-Object { $_ -notin $cleanActual })
  $extra = @($cleanActual | Where-Object { $_ -notin $cleanExpected })

  if ($missing.Count -gt 0) {
    Fail "$Label raw socket ABI symbol mirror is missing: $($missing -join ', ')"
  }
  if ($extra.Count -gt 0) {
    Fail "$Label raw socket ABI symbol mirror has extra symbols: $($extra -join ', ')"
  }
}

function CompareExactSet($Label, $Expected, $Actual) {
  $cleanExpected = @($Expected | Where-Object { $_ -ne $null -and $_ -ne '' })
  $cleanActual = @($Actual | Where-Object { $_ -ne $null -and $_ -ne '' })
  $missing = @($cleanExpected | Where-Object { $_ -notin $cleanActual })
  $extra = @($cleanActual | Where-Object { $_ -notin $cleanExpected })

  if ($missing.Count -gt 0) {
    Fail "$Label missing entries: $($missing -join ', ')"
  }
  if ($extra.Count -gt 0) {
    Fail "$Label has unexpected entries: $($extra -join ', ')"
  }
}

function ExtractRawSocketExports($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "raw socket source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $symbols = @()
  $matches = [regex]::Matches(
    $text,
    'MOONBIT_FFI_EXPORT\s*([\s\S]*?)\{',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )
  foreach ($entry in $matches) {
    $signature = $entry.Groups[1].Value
    $symbolMatches = [regex]::Matches($signature, '(?<symbol>[A-Za-z_][A-Za-z0-9_]*)\s*\(')
    if ($symbolMatches.Count -gt 0) {
      $symbols += $symbolMatches[$symbolMatches.Count - 1].Groups['symbol'].Value
    }
  }
  $symbols |
    Where-Object { $_ -like 'lockwire_native_raw_socket_*' } |
    Select-Object -Unique
}

function ExtractRawSocketFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "raw socket source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_raw_socket_[A-Za-z0-9_]+)\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractUdpExports($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "UDP source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $symbols = @()
  $matches = [regex]::Matches(
    $text,
    'MOONBIT_FFI_EXPORT\s*([\s\S]*?)\{',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )
  foreach ($entry in $matches) {
    $signature = $entry.Groups[1].Value
    $symbolMatches = [regex]::Matches($signature, '(?<symbol>[A-Za-z_][A-Za-z0-9_]*)\s*\(')
    if ($symbolMatches.Count -gt 0) {
      $symbols += $symbolMatches[$symbolMatches.Count - 1].Groups['symbol'].Value
    }
  }
  $symbols |
    Where-Object { $_ -like 'lockwire_native_udp_*' } |
    Select-Object -Unique
}

function ExtractUdpFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "UDP source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_udp_(?:windows|posix)_[A-Za-z0-9_]+)\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractNpcapExports($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "Npcap source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $symbols = @()
  $matches = [regex]::Matches(
    $text,
    'MOONBIT_FFI_EXPORT\s*([\s\S]*?)\{',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )
  foreach ($entry in $matches) {
    $signature = $entry.Groups[1].Value
    $symbolMatches = [regex]::Matches($signature, '(?<symbol>[A-Za-z_][A-Za-z0-9_]*)\s*\(')
    if ($symbolMatches.Count -gt 0) {
      $symbols += $symbolMatches[$symbolMatches.Count - 1].Groups['symbol'].Value
    }
  }
  $symbols |
    Where-Object { $_ -like 'lockwire_native_npcap_*' } |
    Select-Object -Unique
}

function ExtractNativeExports($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "native stub source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $symbols = @()
  $matches = [regex]::Matches(
    $text,
    'MOONBIT_FFI_EXPORT\s*([\s\S]*?)\{',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )
  foreach ($entry in $matches) {
    $signature = $entry.Groups[1].Value
    $symbolMatches = [regex]::Matches($signature, '(?<symbol>[A-Za-z_][A-Za-z0-9_]*)\s*\(')
    if ($symbolMatches.Count -gt 0) {
      $symbols += $symbolMatches[$symbolMatches.Count - 1].Groups['symbol'].Value
    }
  }
  $symbols |
    Where-Object { $_ -like 'lockwire_native_*' } |
    Select-Object -Unique
}

function ExtractCommonFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "common source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_(?:set_error|handle_[A-Za-z0-9_]+|u16_[A-Za-z0-9_]+))\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractPcapFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "pcap source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_pcap_[A-Za-z0-9_]+)\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractFramePoolFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "FramePool source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_frame_pool_[A-Za-z0-9_]+)\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractNpcapFunctionSymbols($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "Npcap source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      '(?m)^\s*(?:[A-Za-z_][A-Za-z0-9_]*\s+)+(?:\*)?(?<symbol>lockwire_native_npcap_[A-Za-z0-9_]+)\s*\('
    ) |
      ForEach-Object { $_.Groups['symbol'].Value } |
      Select-Object -Unique
  )
}

function ExtractMoonbitFnNames($filePath, $Prefix) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "MoonBit source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $matches = [regex]::Matches(
    $text,
    '(?m)^(?:\s*extern\s+"c"\s+)?fn\s+(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*\('
  )
  $names = @()
  foreach ($entry in $matches) {
    $name = $entry.Groups['name'].Value
    if ($name -like "$Prefix*") {
      $names += $name
    }
  }
  $names | Select-Object -Unique
}

function ExtractMoonbitExternTargets($filePath, $Prefix) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "MoonBit source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  @(
    [regex]::Matches(
      $text,
      'extern\s+"c"\s+fn\s+[A-Za-z_][A-Za-z0-9_]*\s*\([^)]*\)\s*->\s*[A-Za-z0-9_\[\]]+\s*=\s*"(?<target>[A-Za-z_][A-Za-z0-9_]*)"',
      [System.Text.RegularExpressions.RegexOptions]::Singleline
    ) |
      ForEach-Object { $_.Groups['target'].Value } |
      Where-Object { $_ -like "$Prefix*" } |
      Select-Object -Unique
  )
}

function ExtractCapabilityLedgerEntries($text) {
  $start = $text.IndexOf('pub fn native_stub_capability_ledger')
  if ($start -lt 0) {
    Fail "native_stub_capability_ledger() not found"
  }
  $end = $text.IndexOf('pub fn native_stub_module_catalog', $start)
  if ($end -lt $start) {
    Fail "native_stub_capability_ledger() end marker not found"
  }
  $body = $text.Substring($start, $end - $start)
  @(
    [regex]::Matches(
      $body,
      '\{\s*c_file:\s*"(?<c_file>[^"]+)",\s*module_id:\s*"(?<module_id>[^"]+)",\s*capability_family:\s*"(?<family>[^"]+)",\s*phase:\s*"(?<phase>[^"]+)",\s*target_gate:\s*(?<target>[A-Za-z0-9_]+),\s*live_boundary:\s*(?<boundary>[A-Za-z0-9_]+),\s*native_ffi_file:\s*"(?<native_ffi>[^"]+)",\s*fallback_ffi_file:\s*"(?<fallback_ffi>[^"]+)",\s*public_symbols:\s*\[(?<symbols>.*?)\],\s*ffi_wrappers:\s*\[(?<wrappers>.*?)\],\s*helper_only:\s*(?<helper>true|false),\s*fallback_mirror_exports:\s*(?<fallback>true|false),\s*\}',
      [System.Text.RegularExpressions.RegexOptions]::Singleline
    ) |
      ForEach-Object {
        [pscustomobject]@{
          c_file = $_.Groups['c_file'].Value
          module_id = $_.Groups['module_id'].Value
          capability_family = $_.Groups['family'].Value
          phase = $_.Groups['phase'].Value
          target_gate = $_.Groups['target'].Value
          live_boundary = $_.Groups['boundary'].Value
          native_ffi_file = $_.Groups['native_ffi'].Value
          fallback_ffi_file = $_.Groups['fallback_ffi'].Value
          public_symbols = @(ExtractQuotedFiles $_.Groups['symbols'].Value)
          ffi_wrappers = @(ExtractQuotedFiles $_.Groups['wrappers'].Value)
          helper_only = ($_.Groups['helper'].Value -eq 'true')
          fallback_mirror_exports = ($_.Groups['fallback'].Value -eq 'true')
        }
      }
  )
}

function ExtractIncludedHeaders($filePath) {
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "raw socket source file not found: $filePath"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $headers = @()
  $matches = [regex]::Matches(
    $text,
    '#include\s+"(?<header>[^"]+)"'
  )
  foreach ($entry in $matches) {
    $headers += $entry.Groups['header'].Value
  }
  $headers | Select-Object -Unique
}

function EnsurePlatformGate($Label, $File, $RequiredGate, $ForbiddenGate, $RequireExport) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$File"
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "$Label platform gate file not found: $File"
  }
  $text = Get-Content -Raw -LiteralPath $filePath
  $requiredIndex = $text.IndexOf($RequiredGate)
  if ($requiredIndex -lt 0) {
    Fail "$Label expected platform gate '$RequiredGate' in $File"
  }
  if ($text.Contains($ForbiddenGate)) {
    Fail "$Label forbidden platform gate '$ForbiddenGate' in $File"
  }
  $endifIndex = $text.LastIndexOf('#endif')
  if ($endifIndex -lt $requiredIndex) {
    Fail "$Label platform gate '$RequiredGate' in $File is not closed"
  }
  $exportIndex = $text.IndexOf('MOONBIT_FFI_EXPORT')
  if ($RequireExport -and $exportIndex -lt 0) {
    Fail "$Label expected at least one MOONBIT_FFI_EXPORT in $File"
  }
  if ($exportIndex -ge 0 -and $exportIndex -lt $requiredIndex) {
    Fail "$Label exports raw socket ABI before platform gate in $File"
  }
}

function EnsureRequiredInclude($Label, $File, $Includes, $Required) {
  for ($i = 0; $i -lt $Required.Count; $i++) {
    $item = $Required[$i]
    if ($Includes -notcontains $item) {
      Fail "$Label expected include '$item' in $File"
    }
  }
}

function EnsureForbiddenInclude($Label, $File, $Includes, $Forbidden) {
  for ($i = 0; $i -lt $Forbidden.Count; $i++) {
    $item = $Forbidden[$i]
    if ($Includes -contains $item) {
      Fail "$Label forbidden include '$item' in $File"
    }
  }
}

function EnsureNoSourceIncludes($Label, $File, $Includes) {
  $sourceIncludes = @($Includes | Where-Object { $_ -match '\.c$' })
  if ($sourceIncludes.Count -gt 0) {
    Fail "$Label source file include is forbidden in ${File}: $($sourceIncludes -join ', ')"
  }
}

function EnsureIncludeLattice($Label, $File, $Includes, $Kind) {
  EnsureNoSourceIncludes $Label $File $Includes
  switch ($Kind) {
    "raw_linux" {
      EnsureRequiredInclude $Label $File $Includes @("stub_raw_socket_linux.h")
    }
    "raw_unsupported" {
      EnsureForbiddenInclude $Label $File $Includes @(
        "stub_raw_socket_linux.h",
        "stub_raw_socket_linux_adapter.c",
        "stub_raw_socket_linux_common.c",
        "stub_raw_socket_linux_send.c",
        "stub_raw_socket_linux_capture.c",
        "stub_raw_socket_linux_list.c"
      )
      EnsureRequiredInclude $Label $File $Includes @("stub_common.h")
    }
    "udp_windows" {
      EnsureRequiredInclude $Label $File $Includes @("stub_udp_windows.h")
    }
    "udp_posix" {
      EnsureRequiredInclude $Label $File $Includes @("stub_udp_posix.h")
    }
    "udp_unsupported" {
      EnsureForbiddenInclude $Label $File $Includes @(
        "stub_udp_windows.h",
        "stub_udp_posix.h",
        "stub_udp_windows_common.c",
        "stub_udp_windows_adapter.c",
        "stub_udp_windows_send.c",
        "stub_udp_windows_recv.c",
        "stub_udp_posix_common.c",
        "stub_udp_posix_adapter.c",
        "stub_udp_posix_send.c",
        "stub_udp_posix_recv.c"
      )
      EnsureRequiredInclude $Label $File $Includes @("stub_common.h")
    }
    "pcap_common" {
      EnsureRequiredInclude $Label $File $Includes @("stub_pcap.h")
    }
    "common_root" {
      EnsureRequiredInclude $Label $File $Includes @("stub_common.h")
    }
    "clock" {
      EnsureRequiredInclude $Label $File $Includes @("stub_common.h")
    }
    "pcap_writer" {
      EnsureRequiredInclude $Label $File $Includes @("stub_pcap.h")
    }
    "frame_pool" {
      EnsureRequiredInclude $Label $File $Includes @("stub_frame_pool.h")
    }
    "npcap_windows" {
      EnsureRequiredInclude $Label $File $Includes @("stub_npcap_windows.h")
    }
    "npcap_unsupported" {
      EnsureForbiddenInclude $Label $File $Includes @(
        "stub_npcap_windows.h",
        "stub_npcap_windows_loader.c",
        "stub_npcap_windows_listing.c",
        "stub_npcap_windows_common.c",
        "stub_npcap_windows_live.c",
        "stub_npcap_windows_live_send.c",
        "stub_npcap_windows_live_filter.c",
        "stub_npcap_windows_live_capture.c"
      )
      EnsureRequiredInclude $Label $File $Includes @("stub_common.h")
    }
    default {
    }
  }
}

function EnsureTextContains($Label, $File, $Text, $Needle) {
  if (-not $Text.Contains($Needle)) {
    Fail "$Label expected '$Needle' in $File"
  }
}

function EnsureSymbolOwner($Label, $Symbol, $Owners) {
  if ($Owners.Count -eq 0) {
    Fail "$Label missing owner for raw socket symbol $Symbol"
  }
}

function EnsureSingleLinuxOwner($Label, $Symbol, $Owners) {
  if ($Owners.Count -ne 1) {
    Fail "$Label raw socket symbol $Symbol has unexpected Linux owner count: $($Owners.Count) ($($Owners -join ', '))"
  }
}

function EnsureExpectedLinuxOwner($Label, $Symbol, $Owners, $Expected) {
  if ($Owners[0] -ne $Expected) {
    Fail "$Label raw socket symbol $Symbol expected Linux owner '$Expected' but got '$($Owners[0])'"
  }
}

function EnsureNpcapFallbackLockdown($Label, $File, $ExpectedSymbols) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$File"
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "$Label fallback file not found: $File"
  }

  $text = Get-Content -Raw -LiteralPath $filePath
  $includes = ExtractIncludedHeaders $filePath
  CompareExactSet "$Label include set" @("stub_common.h") $includes

  EnsureTextContains $Label $File $text '#if !defined(_WIN32)'
  EnsureTextContains $Label $File $text 'MOONBIT_FFI_EXPORT'

  $setErrorCalls = [regex]::Matches($text, 'lockwire_native_set_error\s*\(').Count
  if ($setErrorCalls -ne $ExpectedSymbols.Count) {
    Fail "$Label expected one Npcap set_error call per fallback ABI symbol ($($ExpectedSymbols.Count)), got $setErrorCalls"
  }

  $forbiddenPatterns = @(
    'stub_npcap_windows\.h',
    'stub_npcap_windows_[A-Za-z0-9_]+\.c',
    '#include\s+<pcap\.h>',
    'PCAP_OPENFLAG_PROMISCUOUS',
    '\blockwire_native_npcap_ensure\b',
    '\blockwire_native_npcap_findalldevs\b',
    '\blockwire_native_npcap_freealldevs\b',
    '\blockwire_native_npcap_live_ensure\b',
    '\blockwire_native_npcap_open_live_handle\b',
    '\blockwire_native_npcap_close_handle\b',
    '\blockwire_native_npcap_sendpacket_handle\b',
    '\blockwire_native_npcap_next_ex_handle\b',
    '\blockwire_native_npcap_geterr_handle\b',
    '\blockwire_native_npcap_compile_filter_handle\b',
    '\blockwire_native_npcap_setfilter_handle\b',
    '\blockwire_native_npcap_freecode_handle\b',
    '\blockwire_native_npcap_live_handle_get\b',
    '\blockwire_native_npcap_live_handle_alloc\b',
    '\blockwire_native_npcap_live_handle_release\b',
    '\blockwire_native_npcap_copy_moonbit_bytes_to_c_string\b'
  )

  foreach ($pattern in $forbiddenPatterns) {
    if ([regex]::IsMatch($text, $pattern)) {
      Fail "$Label fallback file contains forbidden Npcap implementation token: $pattern"
    }
  }
}

function EnsureRawSocketFallbackLockdown($Label, $File, $ExpectedSymbols) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$File"
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "$Label fallback file not found: $File"
  }

  $text = Get-Content -Raw -LiteralPath $filePath
  $includes = ExtractIncludedHeaders $filePath
  CompareExactSet "$Label include set" @("stub_common.h") $includes

  EnsureTextContains $Label $File $text '#define LOCKWIRE_RAW_SOCKET_UNSUPPORTED_ERROR (-90)'
  EnsureTextContains $Label $File $text 'static void raw_socket_unsupported_error(void)'

  $setErrorCalls = [regex]::Matches($text, 'lockwire_native_set_error\s*\(').Count
  if ($setErrorCalls -ne 1) {
    Fail "$Label expected exactly one direct lockwire_native_set_error call, got $setErrorCalls"
  }

  $helperCalls = [regex]::Matches($text, 'raw_socket_unsupported_error\s*\(\s*\);').Count
  if ($helperCalls -ne $ExpectedSymbols.Count) {
    Fail "$Label expected one unsupported helper call per fallback ABI symbol ($($ExpectedSymbols.Count)), got $helperCalls"
  }

  $forbiddenPatterns = @(
    'stub_raw_socket_linux\.h',
    'stub_raw_socket_linux_[A-Za-z0-9_]+\.c',
    '#include\s+<linux/',
    '#include\s+<sys/socket\.h>',
    '#include\s+<net/if\.h>',
    '#include\s+<netpacket/packet\.h>',
    '#include\s+<arpa/inet\.h>',
    '#include\s+<poll\.h>',
    '\bAF_PACKET\b',
    '\bSOCK_RAW\b',
    '\bETH_P_[A-Za-z0-9_]+\b',
    '\bsockaddr_ll\b',
    '\bif_nametoindex\s*\(',
    '\bsocket\s*\(',
    '\bbind\s*\(',
    '\bsetsockopt\s*\(',
    '\bsend\s*\(',
    '\brecv\s*\(',
    '\bpoll\s*\(',
    '\bclose\s*\('
  )

  foreach ($pattern in $forbiddenPatterns) {
    if ([regex]::IsMatch($text, $pattern)) {
      Fail "$Label fallback file contains forbidden Linux/raw socket implementation token: $pattern"
    }
  }
}

function EnsureUdpFallbackLockdown($Label, $File, $ExpectedSymbols) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$File"
  if (-not (Test-Path -LiteralPath $filePath)) {
    Fail "$Label fallback file not found: $File"
  }

  $text = Get-Content -Raw -LiteralPath $filePath
  $includes = ExtractIncludedHeaders $filePath
  CompareExactSet "$Label include set" @("stub_common.h") $includes

  EnsureTextContains $Label $File $text '#define LOCKWIRE_UDP_UNSUPPORTED_ERROR (-20)'
  EnsureTextContains $Label $File $text 'static void udp_unsupported_error(void)'
  EnsureTextContains $Label $File $text '#if !defined(_WIN32)'
  EnsureTextContains $Label $File $text '!defined(__linux__)'
  EnsureTextContains $Label $File $text '!defined(__APPLE__)'
  EnsureTextContains $Label $File $text '!defined(__FreeBSD__)'

  $setErrorCalls = [regex]::Matches($text, 'lockwire_native_set_error\s*\(').Count
  if ($setErrorCalls -ne 1) {
    Fail "$Label expected exactly one direct lockwire_native_set_error call, got $setErrorCalls"
  }

  $helperCalls = [regex]::Matches($text, 'udp_unsupported_error\s*\(\s*\);').Count
  if ($helperCalls -ne $ExpectedSymbols.Count) {
    Fail "$Label expected one unsupported helper call per fallback ABI symbol ($($ExpectedSymbols.Count)), got $helperCalls"
  }

  $forbiddenPatterns = @(
    'stub_udp_windows\.h',
    'stub_udp_posix\.h',
    'stub_udp_[A-Za-z0-9_]+\.c',
    '#include\s+<windows\.h>',
    '#include\s+<sys/socket\.h>',
    '#include\s+<netinet/in\.h>',
    '#include\s+<unistd\.h>',
    '\bAF_INET\b',
    '\bSOCK_DGRAM\b',
    '\bsockaddr_in\b',
    '\bWSAStartup\b',
    '\bLoadLibraryA\s*\(',
    '\bGetProcAddress\s*\(',
    '\bsocket\s*\(',
    '\bbind\s*\(',
    '\bsetsockopt\s*\(',
    '\bsendto\s*\(',
    '\brecvfrom\s*\(',
    '\bgetsockname\s*\(',
    '\bclose\s*\(',
    '\bclosesocket\s*\('
  )

  foreach ($pattern in $forbiddenPatterns) {
    if ([regex]::IsMatch($text, $pattern)) {
      Fail "$Label fallback file contains forbidden UDP implementation token: $pattern"
    }
  }
}

$pkgText = Get-Content -Raw -LiteralPath $pkgPath
$catalogText = Get-Content -Raw -LiteralPath $catalogPath

$nativeStubMatch = [regex]::Match(
  $pkgText,
  '"native-stub"\s*:\s*\[(?<body>.*?)\]',
  [System.Text.RegularExpressions.RegexOptions]::Singleline
)

if (-not $nativeStubMatch.Success) {
  Fail "moon.pkg does not contain a native-stub list"
}

$pkgFiles = @(
  ExtractQuotedFiles $nativeStubMatch.Groups['body'].Value |
    Where-Object { $_ -match '\.c$' }
)

$catalogFiles = @(
  ExtractBlockFiles $catalogText 'c_files' |
    Where-Object { $_ -match '\.c$' }
)

$pkgNativeFfiFiles = @(
  [regex]::Matches(
    $pkgText,
    '"(?<file>ffi_[^"]+_native\.mbt)"\s*:\s*\[\s*"native"\s*\]',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  ) |
    ForEach-Object { $_.Groups['file'].Value }
)

$pkgFallbackFfiFiles = @(
  [regex]::Matches(
    $pkgText,
    '"(?<file>ffi_[^"]+_fallback\.mbt)"\s*:\s*\[\s*"not"\s*,\s*"native"\s*\]',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  ) |
    ForEach-Object { $_.Groups['file'].Value }
)

$catalogNativeFfiFiles = @(
  ExtractBlockFiles $catalogText 'native_ffi_files' |
    Where-Object { $_ -match 'native\.mbt$' } |
    Select-Object -Unique
)

$catalogFallbackFfiFiles = @(
  ExtractBlockFiles $catalogText 'fallback_ffi_files' |
    Where-Object { $_ -match 'fallback\.mbt$' } |
    Select-Object -Unique
)

$catalogModuleIds = @(
  [regex]::Matches($catalogText, 'id:\s*"(?<id>native\.stub\.[^"]+)"') |
    ForEach-Object { $_.Groups['id'].Value } |
    Select-Object -Unique
)

$capabilityLedgerEntries = @(ExtractCapabilityLedgerEntries $catalogText)
$capabilityLedgerFiles = @(
  $capabilityLedgerEntries |
    ForEach-Object { $_.c_file }
)

$rawSocketRosterMatches = [regex]::Matches(
  $catalogText,
  'native_stub_raw_socket_symbol_roster\(\)\s*->\s*Array\[String\]\s*\{(?<body>.*?)\}',
  [System.Text.RegularExpressions.RegexOptions]::Singleline
)

$rawSocketRoster = @(
  if ($rawSocketRosterMatches.Count -gt 0) {
    [regex]::Matches(
      $rawSocketRosterMatches[0].Groups['body'].Value,
      '"(?<sym>lockwire_native_raw_socket_[^"]+)"'
    ) |
      ForEach-Object { $_.Groups['sym'].Value }
  }
)

$udpRosterMatches = [regex]::Matches(
  $catalogText,
  'native_stub_udp_symbol_roster\(\)\s*->\s*Array\[String\]\s*\{(?<body>.*?)\}',
  [System.Text.RegularExpressions.RegexOptions]::Singleline
)

$udpRoster = @(
  if ($udpRosterMatches.Count -gt 0) {
    [regex]::Matches(
      $udpRosterMatches[0].Groups['body'].Value,
      '"(?<sym>lockwire_native_udp_[^"]+)"'
    ) |
      ForEach-Object { $_.Groups['sym'].Value }
  }
)

if ($pkgFiles.Count -eq 0) {
  Fail "moon.pkg native-stub list is empty"
}

if ($catalogFiles.Count -eq 0) {
  Fail "native_stub_module_catalog has no c_files entries"
}

if ($pkgNativeFfiFiles.Count -eq 0) {
  Fail "moon.pkg targets has no native FFI shim files"
}

if ($pkgFallbackFfiFiles.Count -eq 0) {
  Fail "moon.pkg targets has no fallback FFI shim files"
}

if ($catalogNativeFfiFiles.Count -eq 0) {
  Fail "native_stub_module_catalog has no native_ffi_files entries"
}

if ($catalogFallbackFfiFiles.Count -eq 0) {
  Fail "native_stub_module_catalog has no fallback_ffi_files entries"
}

if ($capabilityLedgerEntries.Count -eq 0) {
  Fail "native_stub_capability_ledger has no entries"
}

if ($rawSocketRoster.Count -eq 0) {
  Fail "native_stub_raw_socket_symbol_roster() is empty or not parseable"
}

if ($udpRoster.Count -eq 0) {
  Fail "native_stub_udp_symbol_roster() is empty or not parseable"
}

if ((UniqueCount $pkgFiles) -ne $pkgFiles.Count) {
  Fail "moon.pkg native-stub list contains duplicate C files"
}

if ((UniqueCount $catalogFiles) -ne $catalogFiles.Count) {
  Fail "native_stub_module_catalog contains duplicate C files"
}

if ((UniqueCount $capabilityLedgerFiles) -ne $capabilityLedgerFiles.Count) {
  Fail "native_stub_capability_ledger contains duplicate C files"
}

if ((UniqueCount $pkgNativeFfiFiles) -ne $pkgNativeFfiFiles.Count) {
  Fail "moon.pkg native FFI target list contains duplicate files"
}

if ((UniqueCount $pkgFallbackFfiFiles) -ne $pkgFallbackFfiFiles.Count) {
  Fail "moon.pkg fallback FFI target list contains duplicate files"
}

CompareFileSets 'native-stub C' $pkgFiles $catalogFiles
CompareFileSets 'native FFI shim' $pkgNativeFfiFiles $catalogNativeFfiFiles
CompareFileSets 'fallback FFI shim' $pkgFallbackFfiFiles $catalogFallbackFfiFiles
CompareFileSets 'capability ledger C' $pkgFiles $capabilityLedgerFiles

$requiredCapabilityFamilies = @(
  'common-status',
  'common-handle',
  'common-bytes',
  'common',
  'loader',
  'listing',
  'adapter',
  'session',
  'send',
  'receive',
  'capture',
  'filter',
  'pcap-common',
  'pcap',
  'frame-pool-common',
  'frame-pool-lifecycle',
  'frame-pool-state',
  'frame-pool-io',
  'fallback',
  'clock-windows',
  'clock-posix',
  'clock-unsupported'
)

foreach ($family in $requiredCapabilityFamilies) {
  $matches = @($capabilityLedgerEntries | Where-Object { $_.capability_family -eq $family })
  if ($matches.Count -eq 0) {
    Fail "native_stub_capability_ledger is missing capability family: $family"
  }
}

$helperOnlyCount = 0
$fallbackMirrorCount = 0
foreach ($entry in $capabilityLedgerEntries) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.c_file)"
  $actualExports = @(ExtractNativeExports $filePath)
  CompareExactSet "capability ledger public symbols for $($entry.c_file)" $entry.public_symbols $actualExports

  if ($entry.native_ffi_file -notin $pkgNativeFfiFiles) {
    Fail "capability ledger native FFI file is not in moon.pkg targets for $($entry.c_file): $($entry.native_ffi_file)"
  }
  if ($entry.fallback_ffi_file -notin $pkgFallbackFfiFiles) {
    Fail "capability ledger fallback FFI file is not in moon.pkg targets for $($entry.c_file): $($entry.fallback_ffi_file)"
  }
  if ($entry.module_id -notin $catalogModuleIds) {
    Fail "capability ledger module id is not in native_stub_module_catalog for $($entry.c_file): $($entry.module_id)"
  }

  if ($entry.helper_only) {
    $helperOnlyCount += 1
    if ($entry.public_symbols.Count -ne 0 -or $entry.ffi_wrappers.Count -ne 0) {
      Fail "helper-only capability ledger entry must not declare public symbols or wrappers: $($entry.c_file)"
    }
    if ($entry.fallback_mirror_exports) {
      Fail "helper-only capability ledger entry must not be a fallback mirror: $($entry.c_file)"
    }
  }
  else {
    if ($entry.public_symbols.Count -eq 0) {
      Fail "capability ledger entry has no public symbols: $($entry.c_file)"
    }
    if ($entry.public_symbols.Count -ne $entry.ffi_wrappers.Count) {
      Fail "capability ledger wrapper count mismatch for $($entry.c_file)"
    }
  }

  if ($entry.fallback_mirror_exports) {
    $fallbackMirrorCount += 1
    $isClockUnsupportedMirror = $entry.capability_family -eq 'clock-unsupported'
    if ($entry.capability_family -ne 'fallback' -and -not $isClockUnsupportedMirror) {
      Fail "fallback mirror capability must use fallback family: $($entry.c_file)"
    }
    $expectedFallbackTargetGate = $(if ($isClockUnsupportedMirror) { 'StubTargetNativeAll' } else { 'StubTargetNonWindowsUnsupported' })
    if ($entry.target_gate -ne $expectedFallbackTargetGate) {
      Fail "fallback mirror capability has unexpected target gate: $($entry.c_file)"
    }
    if ($entry.live_boundary -ne 'StubUnsupportedOnly') {
      Fail "fallback mirror capability must declare unsupported-only live boundary: $($entry.c_file)"
    }
  }

  if ($entry.ffi_wrappers.Count -gt 0) {
    $nativeFfiPath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.native_ffi_file)"
    $fallbackFfiPath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.fallback_ffi_file)"
    $nativeWrappers = @(ExtractMoonbitFnNames $nativeFfiPath 'ffi_')
    $fallbackWrappers = @(ExtractMoonbitFnNames $fallbackFfiPath 'ffi_')
    foreach ($wrapper in $entry.ffi_wrappers) {
      if ($wrapper -notin $nativeWrappers) {
        Fail "capability ledger wrapper $wrapper missing from native shim $($entry.native_ffi_file)"
      }
      if ($wrapper -notin $fallbackWrappers) {
        Fail "capability ledger wrapper $wrapper missing from fallback shim $($entry.fallback_ffi_file)"
      }
    }
  }
}

if ($helperOnlyCount -ne 8) {
  Fail "native_stub_capability_ledger helper-only count expected 8, got $helperOnlyCount"
}
if ($fallbackMirrorCount -ne 4) {
  Fail "native_stub_capability_ledger fallback mirror count expected 4, got $fallbackMirrorCount"
}

$commonStatusFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_common_status.c'
$commonHandleFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_common_handle.c'
$commonBytesFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_common_bytes.c'
$commonHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_common.h'
$clockWindowsFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_clock_windows.c'
$clockPosixFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_clock_posix.c'
$clockUnsupportedFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_clock_unsupported.c'

$commonRoster = @(
  'lockwire_native_stub_version',
  'lockwire_native_last_error_code',
  'lockwire_native_last_error_message'
)
$expectedCommonHeaderHelperSymbols = @(
  'lockwire_native_set_error',
  'lockwire_native_handle_alloc',
  'lockwire_native_handle_is_valid',
  'lockwire_native_u16_to_network',
  'lockwire_native_u16_from_network'
)
$expectedCommonStatusHelperSymbols = @('lockwire_native_set_error')
$expectedCommonHandleHelperSymbols = @(
  'lockwire_native_handle_alloc',
  'lockwire_native_handle_is_valid'
)
$expectedCommonByteOrderHelperSymbols = @(
  'lockwire_native_u16_to_network',
  'lockwire_native_u16_from_network'
)

CompareExactSet 'common status public ABI set' $commonRoster (ExtractNativeExports $commonStatusFile)
CompareExactSet 'common handle public ABI set' @() (ExtractNativeExports $commonHandleFile)
CompareExactSet 'common byte-order public ABI set' @() (ExtractNativeExports $commonBytesFile)
CompareExactSet 'clock Windows public ABI set' @('lockwire_native_highres_micros') (ExtractNativeExports $clockWindowsFile)
CompareExactSet 'clock POSIX public ABI set' @('lockwire_native_highres_micros') (ExtractNativeExports $clockPosixFile)
CompareExactSet 'clock unsupported public ABI set' @('lockwire_native_highres_micros') (ExtractNativeExports $clockUnsupportedFile)

$commonHeaderIncludes = ExtractIncludedHeaders $commonHeaderFile
if ($commonHeaderIncludes.Count -ne 0) {
  Fail "common shared header should not include local project headers: $($commonHeaderIncludes -join ', ')"
}
$commonHeaderText = Get-Content -Raw -LiteralPath $commonHeaderFile
EnsureTextContains 'common shared header guard' 'stub_common.h' $commonHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_COMMON_H'
EnsureTextContains 'common shared header guard' 'stub_common.h' $commonHeaderText '#define LOCKWIRE_NATIVE_STUB_COMMON_H'
EnsureTextContains 'common shared header constant' 'stub_common.h' $commonHeaderText '#define LOCKWIRE_NATIVE_OK 1'
if ($commonHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "common shared header must not declare exported FFI ABI symbols"
}
$commonHeaderSymbols = ExtractCommonFunctionSymbols $commonHeaderFile
CompareExactSet 'common shared header helper declarations' $expectedCommonHeaderHelperSymbols $commonHeaderSymbols
foreach ($symbol in $commonRoster) {
  if ($commonHeaderSymbols -contains $symbol) {
    Fail "common shared header must not declare public ABI roster symbol $symbol"
  }
}

CompareExactSet 'common status helper definitions' $expectedCommonStatusHelperSymbols (ExtractCommonFunctionSymbols $commonStatusFile)
CompareExactSet 'common handle helper definitions' $expectedCommonHandleHelperSymbols (ExtractCommonFunctionSymbols $commonHandleFile)
CompareExactSet 'common byte-order helper definitions' $expectedCommonByteOrderHelperSymbols (ExtractCommonFunctionSymbols $commonBytesFile)

foreach ($entry in @(
  @{ file = 'stub_common_status.c'; path = $commonStatusFile; label = 'common status owner' },
  @{ file = 'stub_common_handle.c'; path = $commonHandleFile; label = 'common handle helper' },
  @{ file = 'stub_common_bytes.c'; path = $commonBytesFile; label = 'common byte-order helper' },
  @{ file = 'stub_clock_windows.c'; path = $clockWindowsFile; label = 'clock Windows owner' },
  @{ file = 'stub_clock_posix.c'; path = $clockPosixFile; label = 'clock POSIX owner' },
  @{ file = 'stub_clock_unsupported.c'; path = $clockUnsupportedFile; label = 'clock unsupported owner' }
)) {
  $includes = ExtractIncludedHeaders $entry.path
  EnsureIncludeLattice $entry.label $entry.file $includes $(if ($entry.file.StartsWith('stub_clock_')) { 'clock' } else { 'common_root' })
}

$commonStatusText = Get-Content -Raw -LiteralPath $commonStatusFile
EnsureTextContains 'common status owner' 'stub_common_status.c' $commonStatusText '#include <string.h>'
$clockWindowsText = Get-Content -Raw -LiteralPath $clockWindowsFile
$clockPosixText = Get-Content -Raw -LiteralPath $clockPosixFile
$clockUnsupportedText = Get-Content -Raw -LiteralPath $clockUnsupportedFile
EnsureTextContains 'clock Windows platform gate' 'stub_clock_windows.c' $clockWindowsText '#if defined(_WIN32)'
EnsureTextContains 'clock Windows clock source' 'stub_clock_windows.c' $clockWindowsText 'QueryPerformanceCounter'
EnsureTextContains 'clock POSIX platform gate' 'stub_clock_posix.c' $clockPosixText '#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)'
EnsureTextContains 'clock POSIX raw source' 'stub_clock_posix.c' $clockPosixText '#if defined(CLOCK_MONOTONIC_RAW)'
EnsureTextContains 'clock POSIX fallback source' 'stub_clock_posix.c' $clockPosixText '#elif defined(CLOCK_MONOTONIC)'
EnsureTextContains 'clock POSIX clock source' 'stub_clock_posix.c' $clockPosixText 'clock_gettime'
EnsureTextContains 'clock unsupported platform gate' 'stub_clock_unsupported.c' $clockUnsupportedText '#if !defined(_WIN32) && !defined(__linux__) && !defined(__APPLE__) && !defined(__FreeBSD__)'
EnsureTextContains 'clock unsupported error' 'stub_clock_unsupported.c' $clockUnsupportedText 'high resolution clock unavailable'

$pcapRoster = @(
  'lockwire_native_pcap_open',
  'lockwire_native_pcap_write_packet',
  'lockwire_native_pcap_write_packet_at',
  'lockwire_native_pcap_close'
)
$pcapCommonFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_pcap_common.c'
$pcapWriterFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_pcap_writer.c'
$pcapHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_pcap.h'
$expectedPcapHelperSymbols = @(
  'lockwire_native_pcap_handle_get',
  'lockwire_native_pcap_handle_alloc',
  'lockwire_native_pcap_handle_release',
  'lockwire_native_pcap_ensure_parent_dir',
  'lockwire_native_pcap_timestamp',
  'lockwire_native_pcap_write_u16_le',
  'lockwire_native_pcap_write_u32_le'
)

CompareRawSocketAbi 'pcap writer public ABI set' $pcapRoster (ExtractNativeExports $pcapWriterFile)
CompareRawSocketAbi 'pcap common public ABI set' @() (ExtractNativeExports $pcapCommonFile)
$pcapWriterSymbols = ExtractPcapFunctionSymbols $pcapWriterFile
CompareExactSet 'pcap writer function ownership' $pcapRoster $pcapWriterSymbols
$pcapCommonSymbols = ExtractPcapFunctionSymbols $pcapCommonFile
CompareExactSet 'pcap common helper definitions' $expectedPcapHelperSymbols $pcapCommonSymbols
$pcapCommonText = Get-Content -Raw -LiteralPath $pcapCommonFile
if ($pcapCommonText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail 'pcap shared common file should not define MOONBIT_FFI_EXPORT symbols'
}
$pcapHeaderIncludes = ExtractIncludedHeaders $pcapHeaderFile
EnsureRequiredInclude 'pcap shared header' 'stub_pcap.h' $pcapHeaderIncludes @('stub_common.h')
$pcapHeaderText = Get-Content -Raw -LiteralPath $pcapHeaderFile
EnsureTextContains 'pcap shared header guard' 'stub_pcap.h' $pcapHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_PCAP_H'
EnsureTextContains 'pcap shared header guard' 'stub_pcap.h' $pcapHeaderText '#define LOCKWIRE_NATIVE_STUB_PCAP_H'
EnsureTextContains 'pcap shared header constants' 'stub_pcap.h' $pcapHeaderText '#define LOCKWIRE_MAX_PCAP_HANDLES 32'
if ($pcapHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "pcap shared header must not declare exported FFI ABI symbols"
}
$pcapHeaderSymbols = ExtractPcapFunctionSymbols $pcapHeaderFile
CompareExactSet 'pcap shared header helper declarations' $expectedPcapHelperSymbols $pcapHeaderSymbols
foreach ($symbol in $pcapRoster) {
  if ($pcapHeaderSymbols -contains $symbol) {
    Fail "pcap shared header must not declare public ABI roster symbol $symbol"
  }
}
$pcapLatticeChecks = @(
  @{ file = 'stub_pcap_common.c'; kind = 'pcap_common'; label = 'pcap shared common' },
  @{ file = 'stub_pcap_writer.c'; kind = 'pcap_writer'; label = 'pcap artifact writer' }
)

foreach ($entry in $pcapLatticeChecks) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.file)"
  $includes = ExtractIncludedHeaders $filePath
  EnsureIncludeLattice $entry.label $entry.file $includes $entry.kind
}

$framePoolRoster = @(
  'lockwire_native_frame_pool_create',
  'lockwire_native_frame_pool_destroy',
  'lockwire_native_frame_pool_acquire',
  'lockwire_native_frame_pool_acquire_rx',
  'lockwire_native_frame_pool_release',
  'lockwire_native_frame_pool_mark_filled',
  'lockwire_native_frame_pool_mark_sending',
  'lockwire_native_frame_pool_mark_sent',
  'lockwire_native_frame_pool_mark_received',
  'lockwire_native_frame_pool_free_count',
  'lockwire_native_frame_pool_slot_state',
  'lockwire_native_frame_pool_slot_length',
  'lockwire_native_frame_pool_write',
  'lockwire_native_frame_pool_read_into',
  'lockwire_native_frame_pool_copy'
)
$framePoolCommonFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_frame_pool_common.c'
$framePoolLifecycleFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_frame_pool_lifecycle.c'
$framePoolStateFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_frame_pool_state.c'
$framePoolIoFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_frame_pool_io.c'
$framePoolHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_frame_pool.h'
$framePoolLifecycleRoster = @(
  'lockwire_native_frame_pool_create',
  'lockwire_native_frame_pool_destroy',
  'lockwire_native_frame_pool_acquire',
  'lockwire_native_frame_pool_acquire_rx',
  'lockwire_native_frame_pool_release'
)
$framePoolStateRoster = @(
  'lockwire_native_frame_pool_mark_filled',
  'lockwire_native_frame_pool_mark_sending',
  'lockwire_native_frame_pool_mark_sent',
  'lockwire_native_frame_pool_mark_received',
  'lockwire_native_frame_pool_free_count',
  'lockwire_native_frame_pool_slot_state',
  'lockwire_native_frame_pool_slot_length'
)
$framePoolIoRoster = @(
  'lockwire_native_frame_pool_write',
  'lockwire_native_frame_pool_read_into',
  'lockwire_native_frame_pool_copy'
)
$expectedFramePoolHelperSymbols = @(
  'lockwire_native_frame_pool_handle_alloc',
  'lockwire_native_frame_pool_handle_release',
  'lockwire_native_frame_pool_get',
  'lockwire_native_frame_pool_slot_is_valid',
  'lockwire_native_frame_pool_slot_ptr',
  'lockwire_native_frame_pool_bounds_ok'
)

CompareRawSocketAbi 'FramePool lifecycle public ABI set' $framePoolLifecycleRoster (ExtractNativeExports $framePoolLifecycleFile)
CompareRawSocketAbi 'FramePool state public ABI set' $framePoolStateRoster (ExtractNativeExports $framePoolStateFile)
CompareRawSocketAbi 'FramePool io public ABI set' $framePoolIoRoster (ExtractNativeExports $framePoolIoFile)
CompareRawSocketAbi 'FramePool common public ABI set' @() (ExtractNativeExports $framePoolCommonFile)
$framePoolExportUnion = @()
$framePoolExportUnion += ExtractNativeExports $framePoolLifecycleFile
$framePoolExportUnion += ExtractNativeExports $framePoolStateFile
$framePoolExportUnion += ExtractNativeExports $framePoolIoFile
$framePoolExportUnion = $framePoolExportUnion | Select-Object -Unique
CompareRawSocketAbi 'FramePool symbol roster vs split public ABI exports' $framePoolRoster $framePoolExportUnion
CompareExactSet 'FramePool lifecycle function ownership' $framePoolLifecycleRoster (ExtractFramePoolFunctionSymbols $framePoolLifecycleFile)
CompareExactSet 'FramePool state function ownership' $framePoolStateRoster (ExtractFramePoolFunctionSymbols $framePoolStateFile)
CompareExactSet 'FramePool io function ownership' $framePoolIoRoster (ExtractFramePoolFunctionSymbols $framePoolIoFile)
CompareExactSet 'FramePool common helper definitions' $expectedFramePoolHelperSymbols (ExtractFramePoolFunctionSymbols $framePoolCommonFile)
$framePoolCommonText = Get-Content -Raw -LiteralPath $framePoolCommonFile
if ($framePoolCommonText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail 'FramePool shared common file should not define MOONBIT_FFI_EXPORT symbols'
}
$framePoolHeaderIncludes = ExtractIncludedHeaders $framePoolHeaderFile
EnsureRequiredInclude 'FramePool shared header' 'stub_frame_pool.h' $framePoolHeaderIncludes @('stub_common.h')
$framePoolHeaderText = Get-Content -Raw -LiteralPath $framePoolHeaderFile
EnsureTextContains 'FramePool shared header guard' 'stub_frame_pool.h' $framePoolHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_FRAME_POOL_H'
EnsureTextContains 'FramePool shared header guard' 'stub_frame_pool.h' $framePoolHeaderText '#define LOCKWIRE_NATIVE_STUB_FRAME_POOL_H'
EnsureTextContains 'FramePool shared header constants' 'stub_frame_pool.h' $framePoolHeaderText '#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS 16'
EnsureTextContains 'FramePool shared header constants' 'stub_frame_pool.h' $framePoolHeaderText '#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_CAPACITY 128'
EnsureTextContains 'FramePool shared header constants' 'stub_frame_pool.h' $framePoolHeaderText '#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_FRAME_SIZE 65536'
if ($framePoolHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "FramePool shared header must not declare exported FFI ABI symbols"
}
$framePoolHeaderSymbols = ExtractFramePoolFunctionSymbols $framePoolHeaderFile
CompareExactSet 'FramePool shared header helper declarations' $expectedFramePoolHelperSymbols $framePoolHeaderSymbols
foreach ($symbol in $framePoolRoster) {
  if ($framePoolHeaderSymbols -contains $symbol) {
    Fail "FramePool shared header must not declare public ABI roster symbol $symbol"
  }
}
$framePoolLatticeChecks = @(
  @{ file = 'stub_frame_pool_common.c'; kind = 'frame_pool'; label = 'FramePool shared common' },
  @{ file = 'stub_frame_pool_lifecycle.c'; kind = 'frame_pool'; label = 'FramePool lifecycle' },
  @{ file = 'stub_frame_pool_state.c'; kind = 'frame_pool'; label = 'FramePool state' },
  @{ file = 'stub_frame_pool_io.c'; kind = 'frame_pool'; label = 'FramePool io' }
)

foreach ($entry in $framePoolLatticeChecks) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.file)"
  $includes = ExtractIncludedHeaders $filePath
  EnsureIncludeLattice $entry.label $entry.file $includes $entry.kind
}

$npcapSymbolRegistry = @(
  @{
    symbol = 'lockwire_native_npcap_ensure'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_findalldevs'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_freealldevs'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_live_ensure'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_open_live_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_close_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_sendpacket_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_next_ex_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_geterr_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_compile_filter_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_setfilter_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_freecode_handle'
    wrapper = ''
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_probe_implemented'
    wrapper = 'ffi_npcap_probe_implemented'
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_runtime_available'
    wrapper = 'ffi_npcap_runtime_available'
    owner_file = 'stub_npcap_windows_loader.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_live_handle_get'
    wrapper = ''
    owner_file = 'stub_npcap_windows_common.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_live_handle_alloc'
    wrapper = ''
    owner_file = 'stub_npcap_windows_common.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_live_handle_release'
    wrapper = ''
    owner_file = 'stub_npcap_windows_common.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_copy_moonbit_bytes_to_c_string'
    wrapper = ''
    owner_file = 'stub_npcap_windows_common.c'
    phase = 'phase1-platform'
  },
  @{
    symbol = 'lockwire_native_npcap_list_interfaces_text'
    wrapper = 'ffi_npcap_list_interfaces_text'
    owner_file = 'stub_npcap_windows_listing.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_live_adapter_implemented'
    wrapper = 'ffi_npcap_live_adapter_implemented'
    owner_file = 'stub_npcap_windows_live.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_open_live'
    wrapper = 'ffi_npcap_open_live'
    owner_file = 'stub_npcap_windows_live.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_close_live'
    wrapper = 'ffi_npcap_close_live'
    owner_file = 'stub_npcap_windows_live.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_send_packet'
    wrapper = 'ffi_npcap_send_packet'
    owner_file = 'stub_npcap_windows_live_send.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_set_filter'
    wrapper = 'ffi_npcap_set_filter'
    owner_file = 'stub_npcap_windows_live_filter.c'
    phase = 'phase2-execution'
  },
  @{
    symbol = 'lockwire_native_npcap_capture_one'
    wrapper = 'ffi_npcap_capture_one'
    owner_file = 'stub_npcap_windows_live_capture.c'
    phase = 'phase2-execution'
  }
)
$npcapRoster = @(
  $npcapSymbolRegistry |
    Where-Object { $_.wrapper -ne '' } |
    ForEach-Object { $_.symbol }
)
$npcapWindowsFiles = @(
  $npcapSymbolRegistry |
    ForEach-Object { $_.owner_file } |
    Select-Object -Unique |
    ForEach-Object { Join-Path $RepoRoot "lockwire\driver\native\$_" }
)
$npcapFallbackFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_unsupported.c'
$npcapHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows.h'
$npcapNativeFfiFile = Join-Path $RepoRoot 'lockwire\driver\native\ffi_npcap_native.mbt'
$npcapFallbackFfiFile = Join-Path $RepoRoot 'lockwire\driver\native\ffi_npcap_fallback.mbt'

$npcapFfiWrappers = @(
  $npcapSymbolRegistry |
    Where-Object { $_.wrapper -ne '' } |
    ForEach-Object { $_.wrapper }
)

$npcapExpectedOwners = @{}
foreach ($entry in $npcapSymbolRegistry) {
  if ($entry.wrapper -ne '') {
    $npcapExpectedOwners[$entry.symbol] = $entry.owner_file
  }
}

function SelectNpcapRegistrySymbolsByOwner($OwnerFile, [switch]$PublicOnly) {
  @(
    $npcapSymbolRegistry |
      Where-Object {
        $_.owner_file -eq $OwnerFile -and
        ((-not $PublicOnly) -or $_.wrapper -ne '')
      } |
      ForEach-Object { $_.symbol }
  )
}

function SelectNpcapRegistrySymbolsByPhase($Phase) {
  @(
    $npcapSymbolRegistry |
      Where-Object { $_.phase -eq $Phase } |
      ForEach-Object { $_.symbol }
  )
}

CompareExactSet 'Npcap native shim wrapper set' $npcapFfiWrappers (ExtractMoonbitFnNames $npcapNativeFfiFile 'ffi_npcap_')
CompareExactSet 'Npcap fallback shim wrapper set' $npcapFfiWrappers (ExtractMoonbitFnNames $npcapFallbackFfiFile 'ffi_npcap_')
CompareExactSet 'Npcap native shim extern target set' $npcapRoster (ExtractMoonbitExternTargets $npcapNativeFfiFile 'lockwire_native_npcap_')

$npcapFallbackExternTargets = @(ExtractMoonbitExternTargets $npcapFallbackFfiFile 'lockwire_native_npcap_')
if ($npcapFallbackExternTargets.Count -gt 0) {
  Fail "Npcap fallback shim must not bind directly to live/native C ABI targets: $($npcapFallbackExternTargets -join ', ')"
}

$npcapResponsibilityExports = @(
  @{
    label = 'Npcap loader'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_loader.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_loader.c' -PublicOnly
  },
  @{
    label = 'Npcap interface listing'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_listing.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_listing.c' -PublicOnly
  },
  @{
    label = 'Npcap shared common'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_common.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_common.c' -PublicOnly
  },
  @{
    label = 'Npcap live session'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_live.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_live.c' -PublicOnly
  },
  @{
    label = 'Npcap live send'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_live_send.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_live_send.c' -PublicOnly
  },
  @{
    label = 'Npcap live filter'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_live_filter.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_live_filter.c' -PublicOnly
  },
  @{
    label = 'Npcap live capture'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_live_capture.c'
    expected = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_live_capture.c' -PublicOnly
  },
  @{
    label = 'Npcap unsupported fallback'
    file = $npcapFallbackFile
    expected = $npcapRoster
  }
)

foreach ($entry in $npcapResponsibilityExports) {
  CompareRawSocketAbi "$($entry.label) responsibility export set" $entry.expected (ExtractNpcapExports $entry.file)
}

$npcapWindowsUnion = @()
foreach ($file in $npcapWindowsFiles) {
  $fileName = [System.IO.Path]::GetFileName($file)
  $exports = ExtractNpcapExports $file
  EnsureSubsetOf "Npcap symbols in $fileName" $exports $npcapRoster
  foreach ($symbol in $exports) {
    if (-not $npcapExpectedOwners.ContainsKey($symbol)) {
      Fail "Npcap symbol owner expectation is missing for $symbol"
    }
    if ($npcapExpectedOwners[$symbol] -ne $fileName) {
      Fail "Npcap symbol $symbol expected owner '$($npcapExpectedOwners[$symbol])' but got '$fileName'"
    }
  }
  $npcapWindowsUnion += $exports
}
$npcapWindowsUnion = $npcapWindowsUnion | Select-Object -Unique
$npcapFallbackSymbols = ExtractNpcapExports $npcapFallbackFile
CompareRawSocketAbi 'Npcap symbol roster vs Windows implementation exports' $npcapRoster $npcapWindowsUnion
CompareRawSocketAbi 'Npcap symbol roster vs fallback exports' $npcapRoster $npcapFallbackSymbols
EnsureNpcapFallbackLockdown 'Npcap unsupported fallback lockdown' 'stub_npcap_unsupported.c' $npcapFallbackSymbols

$npcapPhaseBoundaries = @(
  @{
    label = 'Npcap phase1 platform/helper'
    files = @(
      'stub_npcap_windows_loader.c',
      'stub_npcap_windows_common.c'
    )
    expected = SelectNpcapRegistrySymbolsByPhase 'phase1-platform'
  },
  @{
    label = 'Npcap phase2 execution'
    files = @(
      'stub_npcap_windows_listing.c',
      'stub_npcap_windows_live.c',
      'stub_npcap_windows_live_send.c',
      'stub_npcap_windows_live_filter.c',
      'stub_npcap_windows_live_capture.c'
    )
    expected = SelectNpcapRegistrySymbolsByPhase 'phase2-execution'
  },
  @{
    label = 'Npcap phase3 fallback'
    files = @('stub_npcap_unsupported.c')
    expected = $npcapRoster
  }
)

foreach ($entry in $npcapPhaseBoundaries) {
  $actual = @()
  foreach ($file in $entry.files) {
    $actual += ExtractNpcapFunctionSymbols (Join-Path $RepoRoot "lockwire\driver\native\$file")
  }
  CompareExactSet "$($entry.label) phase-only symbol set" $entry.expected ($actual | Select-Object -Unique)
}

$npcapLatticeChecks = @(
  @{ file = 'stub_npcap_windows_loader.c'; kind = 'npcap_windows'; label = 'Npcap loader' },
  @{ file = 'stub_npcap_windows_listing.c'; kind = 'npcap_windows'; label = 'Npcap interface-list' },
  @{ file = 'stub_npcap_windows_common.c'; kind = 'npcap_windows'; label = 'Npcap shared common' },
  @{ file = 'stub_npcap_windows_live.c'; kind = 'npcap_windows'; label = 'Npcap live session' },
  @{ file = 'stub_npcap_windows_live_send.c'; kind = 'npcap_windows'; label = 'Npcap live send' },
  @{ file = 'stub_npcap_windows_live_filter.c'; kind = 'npcap_windows'; label = 'Npcap live filter' },
  @{ file = 'stub_npcap_windows_live_capture.c'; kind = 'npcap_windows'; label = 'Npcap live capture' },
  @{ file = 'stub_npcap_unsupported.c'; kind = 'npcap_unsupported'; label = 'Npcap unsupported fallback' }
)

foreach ($entry in $npcapLatticeChecks) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.file)"
  $includes = ExtractIncludedHeaders $filePath
  EnsureIncludeLattice $entry.label $entry.file $includes $entry.kind
}

$npcapPlatformGateChecks = @(
  @{ file = 'stub_npcap_windows_loader.c'; label = 'Npcap loader'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_windows_listing.c'; label = 'Npcap interface-list'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_windows_common.c'; label = 'Npcap shared common'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $false },
  @{ file = 'stub_npcap_windows_live.c'; label = 'Npcap live session'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_windows_live_send.c'; label = 'Npcap live send'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_windows_live_filter.c'; label = 'Npcap live filter'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_windows_live_capture.c'; label = 'Npcap live capture'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_npcap_unsupported.c'; label = 'Npcap unsupported fallback'; gate = '#if !defined(_WIN32)'; forbidden = '#if defined(_WIN32)'; exports = $true }
)

foreach ($entry in $npcapPlatformGateChecks) {
  EnsurePlatformGate $entry.label $entry.file $entry.gate $entry.forbidden $entry.exports
}

$expectedNpcapHeaderSymbols = @(
  $npcapSymbolRegistry |
    Where-Object { $_.wrapper -eq '' } |
    ForEach-Object { $_.symbol }
)
$expectedNpcapCommonSymbols = SelectNpcapRegistrySymbolsByOwner 'stub_npcap_windows_common.c'

$npcapHeaderIncludes = ExtractIncludedHeaders $npcapHeaderFile
EnsureRequiredInclude 'Npcap shared header' 'stub_npcap_windows.h' $npcapHeaderIncludes @('stub_common.h')
$npcapHeaderText = Get-Content -Raw -LiteralPath $npcapHeaderFile
EnsureTextContains 'Npcap shared header guard' 'stub_npcap_windows.h' $npcapHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H'
EnsureTextContains 'Npcap shared header guard' 'stub_npcap_windows.h' $npcapHeaderText '#define LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H'
EnsureTextContains 'Npcap shared header constants' 'stub_npcap_windows.h' $npcapHeaderText '#define LOCKWIRE_MAX_NPCAP_LIVE_HANDLES 32'
EnsureTextContains 'Npcap shared header constants' 'stub_npcap_windows.h' $npcapHeaderText '#define LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE 65536'
EnsureTextContains 'Npcap shared header constants' 'stub_npcap_windows.h' $npcapHeaderText '#define LOCKWIRE_NPCAP_FILTER_MAX_EXPR_SIZE 4096'
if ($npcapHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "Npcap shared header must not declare exported FFI ABI symbols"
}
$npcapHeaderSymbols = ExtractNpcapFunctionSymbols $npcapHeaderFile
CompareExactSet 'Npcap shared header helper declarations' $expectedNpcapHeaderSymbols $npcapHeaderSymbols
foreach ($symbol in $npcapRoster) {
  if ($npcapHeaderSymbols -contains $symbol) {
    Fail "Npcap shared header must not declare public ABI roster symbol $symbol"
  }
}
$npcapCommonFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_common.c'
$npcapLiveFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_npcap_windows_live.c'
$npcapCommonSymbols = ExtractNpcapFunctionSymbols $npcapCommonFile
CompareExactSet 'Npcap common helper definitions' $expectedNpcapCommonSymbols $npcapCommonSymbols
$npcapCommonText = Get-Content -Raw -LiteralPath $npcapCommonFile
if ($npcapCommonText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail 'Npcap shared common file should not define MOONBIT_FFI_EXPORT symbols'
}
$npcapLiveExports = ExtractNpcapExports $npcapLiveFile
CompareRawSocketAbi 'Npcap live session public ABI set' @(
  'lockwire_native_npcap_live_adapter_implemented',
  'lockwire_native_npcap_open_live',
  'lockwire_native_npcap_close_live'
) $npcapLiveExports
$npcapCommonLeaks = @(
  'lockwire_native_npcap_live_handle_get',
  'lockwire_native_npcap_live_handle_alloc',
  'lockwire_native_npcap_live_handle_release',
  'lockwire_native_npcap_copy_moonbit_bytes_to_c_string'
)
$npcapLivePrivateLeaks = @($npcapCommonLeaks | Where-Object { $npcapLiveExports -contains $_ })
if ($npcapLivePrivateLeaks.Count -gt 0) {
  Fail "Npcap live session exports helper symbols that should remain in common: $($npcapLivePrivateLeaks -join ', ')"
}

$rawSocketLinuxFiles = @(
  Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_adapter.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_list.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_send.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_capture.c'
)
$rawSocketCommonFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_common.c'
$rawSocketFallbackFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_unsupported.c'
$rawSocketHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux.h'

$rawSocketSymbolOwners = @{}

$expectedOwners = @{
  lockwire_native_raw_socket_adapter_implemented = 'stub_raw_socket_linux_adapter.c'
  lockwire_native_raw_socket_open = 'stub_raw_socket_linux_adapter.c'
  lockwire_native_raw_socket_close = 'stub_raw_socket_linux_adapter.c'
  lockwire_native_raw_socket_list_interfaces_text = 'stub_raw_socket_linux_list.c'
  lockwire_native_raw_socket_send_packet = 'stub_raw_socket_linux_send.c'
  lockwire_native_raw_socket_capture_one = 'stub_raw_socket_linux_capture.c'
}

$rawSocketResponsibilityExports = @(
  @{
    label = 'raw socket shared common'
    file = $rawSocketCommonFile
    expected = @()
  },
  @{
    label = 'raw socket adapter lifecycle'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_adapter.c'
    expected = @(
      'lockwire_native_raw_socket_adapter_implemented',
      'lockwire_native_raw_socket_open',
      'lockwire_native_raw_socket_close'
    )
  },
  @{
    label = 'raw socket interface listing'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_list.c'
    expected = @('lockwire_native_raw_socket_list_interfaces_text')
  },
  @{
    label = 'raw socket send'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_send.c'
    expected = @('lockwire_native_raw_socket_send_packet')
  },
  @{
    label = 'raw socket capture'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_raw_socket_linux_capture.c'
    expected = @('lockwire_native_raw_socket_capture_one')
  },
  @{
    label = 'raw socket unsupported fallback'
    file = $rawSocketFallbackFile
    expected = $rawSocketRoster
  }
)

foreach ($entry in $rawSocketResponsibilityExports) {
  CompareRawSocketAbi "$($entry.label) responsibility export set" $entry.expected (ExtractRawSocketExports $entry.file)
}

foreach ($file in @($rawSocketLinuxFiles + $rawSocketCommonFile + $rawSocketFallbackFile)) {
  $name = [System.IO.Path]::GetFileName($file)
  $exportNames = ExtractRawSocketExports $file
  EnsureSubsetOf "raw socket symbols in $name" $exportNames $rawSocketRoster
  if ($name -eq 'stub_raw_socket_linux_common.c' -and $exportNames.Count -gt 0) {
    Fail "raw socket common file should not export lockwire_native_raw_socket_* FFI symbols directly"
  }
  foreach ($symbol in $exportNames) {
    if (-not $rawSocketSymbolOwners.ContainsKey($symbol)) {
      $rawSocketSymbolOwners[$symbol] = @()
    }
    $rawSocketSymbolOwners[$symbol] += $name
  }
}

$rawSocketUnsupportedSymbols = ExtractRawSocketExports $rawSocketFallbackFile
EnsureSubsetOf 'raw socket fallback symbol set' $rawSocketUnsupportedSymbols $rawSocketRoster
$rawSocketLinuxUnion = @()
foreach ($file in $rawSocketLinuxFiles) {
  $rawSocketLinuxUnion += ExtractRawSocketExports $file
}
$rawSocketLinuxUnion = $rawSocketLinuxUnion | Select-Object -Unique

for ($i = 0; $i -lt $rawSocketRoster.Length; $i++) {
  $symbol = $rawSocketRoster[$i]
  $owners = @($rawSocketSymbolOwners[$symbol])
  EnsureSymbolOwner 'raw socket symbol ownership' $symbol $owners
  $linuxOwners = @(
    $owners | Where-Object {
      $_ -ne 'stub_raw_socket_linux_common.c' -and $_ -ne 'stub_raw_socket_unsupported.c'
    }
  )
  if (-not $expectedOwners.ContainsKey($symbol)) {
    Fail "raw socket symbol owner expectation is missing for $symbol"
  }
  EnsureSingleLinuxOwner 'raw socket symbol ownership' $symbol $linuxOwners
  EnsureExpectedLinuxOwner 'raw socket symbol ownership' $symbol $linuxOwners $expectedOwners[$symbol]
}

if ($rawSocketRoster.Count -ne $rawSocketLinuxUnion.Count) {
  Fail "raw socket Linux symbol union count mismatch: roster=$($rawSocketRoster.Count), linux=$($rawSocketLinuxUnion.Count)"
}

CompareRawSocketAbi 'raw socket symbol roster vs Linux implementation exports' $rawSocketRoster $rawSocketLinuxUnion
if ($rawSocketRoster.Count -ne $rawSocketSymbolOwners.Keys.Count) {
  $extra = @($rawSocketSymbolOwners.Keys | Where-Object { $_ -notin $rawSocketRoster })
  $missing = @($rawSocketRoster | Where-Object { -not $rawSocketSymbolOwners.ContainsKey($_) })
  if ($extra.Count -gt 0) {
    Fail "raw socket symbol roster has extra symbols in ownership map: $($extra -join ', ')"
  }
  if ($missing.Count -gt 0) {
    Fail "raw socket symbol roster has missing symbol owners: $($missing -join ', ')"
  }
}

CompareRawSocketAbi 'raw socket symbol roster vs fallback exports' $rawSocketRoster $rawSocketUnsupportedSymbols
EnsureRawSocketFallbackLockdown 'raw socket unsupported fallback lockdown' 'stub_raw_socket_unsupported.c' $rawSocketRoster

$rawSocketLatticeChecks = @(
  @{ file = 'stub_raw_socket_linux_adapter.c'; kind = 'raw_linux'; label = 'raw socket adapter' },
  @{ file = 'stub_raw_socket_linux_send.c'; kind = 'raw_linux'; label = 'raw socket send' },
  @{ file = 'stub_raw_socket_linux_capture.c'; kind = 'raw_linux'; label = 'raw socket capture' },
  @{ file = 'stub_raw_socket_linux_list.c'; kind = 'raw_linux'; label = 'raw socket interface-list' },
  @{ file = 'stub_raw_socket_linux_common.c'; kind = 'raw_linux'; label = 'raw socket shared common' },
  @{ file = 'stub_raw_socket_unsupported.c'; kind = 'raw_unsupported'; label = 'raw socket unsupported fallback' }
)

foreach ($entry in $rawSocketLatticeChecks) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.file)"
  $includes = ExtractIncludedHeaders $filePath
  EnsureIncludeLattice $entry.label $entry.file $includes $entry.kind
}

$rawSocketPlatformGateChecks = @(
  @{ file = 'stub_raw_socket_linux_adapter.c'; label = 'raw socket adapter'; gate = '#if defined(__linux__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_raw_socket_linux_send.c'; label = 'raw socket send'; gate = '#if defined(__linux__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_raw_socket_linux_capture.c'; label = 'raw socket capture'; gate = '#if defined(__linux__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_raw_socket_linux_list.c'; label = 'raw socket interface-list'; gate = '#if defined(__linux__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_raw_socket_linux_common.c'; label = 'raw socket shared common'; gate = '#if defined(__linux__)'; forbidden = '#if !defined(__linux__)'; exports = $false },
  @{ file = 'stub_raw_socket_unsupported.c'; label = 'raw socket unsupported fallback'; gate = '#if !defined(__linux__)'; forbidden = '#if defined(__linux__)'; exports = $true }
)

foreach ($entry in $rawSocketPlatformGateChecks) {
  EnsurePlatformGate $entry.label $entry.file $entry.gate $entry.forbidden $entry.exports
}

$expectedRawSocketHelperSymbols = @(
  'lockwire_native_raw_socket_handle_get',
  'lockwire_native_raw_socket_handle_alloc',
  'lockwire_native_raw_socket_copy_interface_name',
  'lockwire_native_raw_socket_set_errno_error',
  'lockwire_native_raw_socket_handle_release'
)

$headerPath = $rawSocketHeaderFile
$headerIncludes = ExtractIncludedHeaders $headerPath
EnsureRequiredInclude 'raw socket shared header' 'stub_raw_socket_linux.h' $headerIncludes @('stub_common.h')
$headerText = Get-Content -Raw -LiteralPath $headerPath
EnsureTextContains 'raw socket shared header guard' 'stub_raw_socket_linux.h' $headerText '#ifndef LOCKWIRE_NATIVE_STUB_RAW_SOCKET_LINUX_H'
EnsureTextContains 'raw socket shared header guard' 'stub_raw_socket_linux.h' $headerText '#define LOCKWIRE_NATIVE_STUB_RAW_SOCKET_LINUX_H'
EnsureTextContains 'raw socket shared header constants' 'stub_raw_socket_linux.h' $headerText '#define LOCKWIRE_MAX_RAW_SOCKET_HANDLES 32'
EnsureTextContains 'raw socket shared header constants' 'stub_raw_socket_linux.h' $headerText '#define LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE 65535'
if ($headerText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "raw socket shared header must not declare exported FFI ABI symbols"
}
$headerSymbols = ExtractRawSocketFunctionSymbols $headerPath
CompareExactSet 'raw socket shared header helper declarations' $expectedRawSocketHelperSymbols $headerSymbols
foreach ($symbol in $rawSocketRoster) {
  if ($headerSymbols -contains $symbol) {
    Fail "raw socket shared header must not declare public ABI roster symbol $symbol"
  }
}
$commonHelperSymbols = ExtractRawSocketFunctionSymbols $rawSocketCommonFile
CompareExactSet 'raw socket common helper definitions' $expectedRawSocketHelperSymbols $commonHelperSymbols

$udpWindowsFiles = @(
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_common.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_adapter.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_send.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_recv.c'
)
$udpPosixFiles = @(
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_common.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_adapter.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_send.c'
  Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_recv.c'
)
$udpFallbackFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_unsupported.c'
$udpWindowsHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows.h'
$udpPosixHeaderFile = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix.h'

$udpResponsibilityExports = @(
  @{
    label = 'UDP Windows shared common'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_common.c'
    expected = @()
  },
  @{
    label = 'UDP Windows adapter lifecycle'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_adapter.c'
    expected = @(
      'lockwire_native_udp_open',
      'lockwire_native_udp_bound_port',
      'lockwire_native_udp_close'
    )
  },
  @{
    label = 'UDP Windows send'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_send.c'
    expected = @('lockwire_native_udp_sendto')
  },
  @{
    label = 'UDP Windows receive'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_recv.c'
    expected = @('lockwire_native_udp_receive')
  },
  @{
    label = 'UDP POSIX shared common'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_common.c'
    expected = @()
  },
  @{
    label = 'UDP POSIX adapter lifecycle'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_adapter.c'
    expected = @(
      'lockwire_native_udp_open',
      'lockwire_native_udp_bound_port',
      'lockwire_native_udp_close'
    )
  },
  @{
    label = 'UDP POSIX send'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_send.c'
    expected = @('lockwire_native_udp_sendto')
  },
  @{
    label = 'UDP POSIX receive'
    file = Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_recv.c'
    expected = @('lockwire_native_udp_receive')
  },
  @{
    label = 'UDP unsupported fallback'
    file = $udpFallbackFile
    expected = $udpRoster
  }
)

foreach ($entry in $udpResponsibilityExports) {
  CompareRawSocketAbi "$($entry.label) responsibility export set" $entry.expected (ExtractUdpExports $entry.file)
}

$udpExpectedWindowsOwners = @{
  lockwire_native_udp_open = 'stub_udp_windows_adapter.c'
  lockwire_native_udp_bound_port = 'stub_udp_windows_adapter.c'
  lockwire_native_udp_sendto = 'stub_udp_windows_send.c'
  lockwire_native_udp_receive = 'stub_udp_windows_recv.c'
  lockwire_native_udp_close = 'stub_udp_windows_adapter.c'
}
$udpExpectedPosixOwners = @{
  lockwire_native_udp_open = 'stub_udp_posix_adapter.c'
  lockwire_native_udp_bound_port = 'stub_udp_posix_adapter.c'
  lockwire_native_udp_sendto = 'stub_udp_posix_send.c'
  lockwire_native_udp_receive = 'stub_udp_posix_recv.c'
  lockwire_native_udp_close = 'stub_udp_posix_adapter.c'
}

function EnsureUdpPlatformOwner($Label, $Symbol, $Files, $ExpectedOwners) {
  $owners = @()
  foreach ($filePath in $Files) {
    $fileName = [System.IO.Path]::GetFileName($filePath)
    $exports = ExtractUdpExports $filePath
    EnsureSubsetOf "$Label symbols in $fileName" $exports $udpRoster
    if ($exports -contains $Symbol) {
      $owners += $fileName
    }
  }
  if ($owners.Count -ne 1) {
    Fail "$Label UDP symbol $Symbol has unexpected owner count: $($owners.Count) ($($owners -join ', '))"
  }
  if (-not $ExpectedOwners.ContainsKey($Symbol)) {
    Fail "$Label UDP symbol owner expectation is missing for $Symbol"
  }
  if ($owners[0] -ne $ExpectedOwners[$Symbol]) {
    Fail "$Label UDP symbol $Symbol expected owner '$($ExpectedOwners[$Symbol])' but got '$($owners[0])'"
  }
}

foreach ($symbol in $udpRoster) {
  EnsureUdpPlatformOwner 'UDP Windows' $symbol $udpWindowsFiles $udpExpectedWindowsOwners
  EnsureUdpPlatformOwner 'UDP POSIX' $symbol $udpPosixFiles $udpExpectedPosixOwners
}

$udpWindowsUnion = @()
foreach ($file in $udpWindowsFiles) {
  $udpWindowsUnion += ExtractUdpExports $file
}
$udpWindowsUnion = $udpWindowsUnion | Select-Object -Unique

$udpPosixUnion = @()
foreach ($file in $udpPosixFiles) {
  $udpPosixUnion += ExtractUdpExports $file
}
$udpPosixUnion = $udpPosixUnion | Select-Object -Unique

$udpFallbackSymbols = ExtractUdpExports $udpFallbackFile
CompareRawSocketAbi 'UDP symbol roster vs Windows implementation exports' $udpRoster $udpWindowsUnion
CompareRawSocketAbi 'UDP symbol roster vs POSIX implementation exports' $udpRoster $udpPosixUnion
CompareRawSocketAbi 'UDP symbol roster vs fallback exports' $udpRoster $udpFallbackSymbols
EnsureUdpFallbackLockdown 'UDP unsupported fallback lockdown' 'stub_udp_unsupported.c' $udpRoster

$udpLatticeChecks = @(
  @{ file = 'stub_udp_windows_common.c'; kind = 'udp_windows'; label = 'UDP Windows shared common' },
  @{ file = 'stub_udp_windows_adapter.c'; kind = 'udp_windows'; label = 'UDP Windows adapter' },
  @{ file = 'stub_udp_windows_send.c'; kind = 'udp_windows'; label = 'UDP Windows send' },
  @{ file = 'stub_udp_windows_recv.c'; kind = 'udp_windows'; label = 'UDP Windows receive' },
  @{ file = 'stub_udp_posix_common.c'; kind = 'udp_posix'; label = 'UDP POSIX shared common' },
  @{ file = 'stub_udp_posix_adapter.c'; kind = 'udp_posix'; label = 'UDP POSIX adapter' },
  @{ file = 'stub_udp_posix_send.c'; kind = 'udp_posix'; label = 'UDP POSIX send' },
  @{ file = 'stub_udp_posix_recv.c'; kind = 'udp_posix'; label = 'UDP POSIX receive' },
  @{ file = 'stub_udp_unsupported.c'; kind = 'udp_unsupported'; label = 'UDP unsupported fallback' }
)

foreach ($entry in $udpLatticeChecks) {
  $filePath = Join-Path $RepoRoot "lockwire\driver\native\$($entry.file)"
  $includes = ExtractIncludedHeaders $filePath
  EnsureIncludeLattice $entry.label $entry.file $includes $entry.kind
}

$udpPlatformGateChecks = @(
  @{ file = 'stub_udp_windows_common.c'; label = 'UDP Windows shared common'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $false },
  @{ file = 'stub_udp_windows_adapter.c'; label = 'UDP Windows adapter'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_udp_windows_send.c'; label = 'UDP Windows send'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_udp_windows_recv.c'; label = 'UDP Windows receive'; gate = '#if defined(_WIN32)'; forbidden = '#if !defined(_WIN32)'; exports = $true },
  @{ file = 'stub_udp_posix_common.c'; label = 'UDP POSIX shared common'; gate = '#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)'; forbidden = '#if !defined(__linux__)'; exports = $false },
  @{ file = 'stub_udp_posix_adapter.c'; label = 'UDP POSIX adapter'; gate = '#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_udp_posix_send.c'; label = 'UDP POSIX send'; gate = '#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_udp_posix_recv.c'; label = 'UDP POSIX receive'; gate = '#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)'; forbidden = '#if !defined(__linux__)'; exports = $true },
  @{ file = 'stub_udp_unsupported.c'; label = 'UDP unsupported fallback'; gate = '#if !defined(_WIN32)'; forbidden = '#if defined(_WIN32)'; exports = $true }
)

foreach ($entry in $udpPlatformGateChecks) {
  EnsurePlatformGate $entry.label $entry.file $entry.gate $entry.forbidden $entry.exports
}

$expectedUdpWindowsHelperSymbols = @(
  'lockwire_native_udp_windows_ensure',
  'lockwire_native_udp_windows_fill_sockaddr',
  'lockwire_native_udp_windows_handle_get',
  'lockwire_native_udp_windows_handle_alloc',
  'lockwire_native_udp_windows_handle_release'
)
$expectedUdpPosixHelperSymbols = @(
  'lockwire_native_udp_posix_fill_sockaddr',
  'lockwire_native_udp_posix_handle_get',
  'lockwire_native_udp_posix_handle_alloc',
  'lockwire_native_udp_posix_handle_release'
)

$udpWindowsHeaderIncludes = ExtractIncludedHeaders $udpWindowsHeaderFile
EnsureRequiredInclude 'UDP Windows shared header' 'stub_udp_windows.h' $udpWindowsHeaderIncludes @('stub_common.h')
$udpWindowsHeaderText = Get-Content -Raw -LiteralPath $udpWindowsHeaderFile
EnsureTextContains 'UDP Windows shared header guard' 'stub_udp_windows.h' $udpWindowsHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_UDP_WINDOWS_H'
EnsureTextContains 'UDP Windows shared header guard' 'stub_udp_windows.h' $udpWindowsHeaderText '#define LOCKWIRE_NATIVE_STUB_UDP_WINDOWS_H'
EnsureTextContains 'UDP Windows shared header constants' 'stub_udp_windows.h' $udpWindowsHeaderText '#define LOCKWIRE_MAX_UDP_HANDLES 32'
EnsureTextContains 'UDP Windows shared header constants' 'stub_udp_windows.h' $udpWindowsHeaderText '#define LOCKWIRE_UDP_WSAETIMEDOUT 10060'
if ($udpWindowsHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "UDP Windows shared header must not declare exported FFI ABI symbols"
}
$udpWindowsHeaderSymbols = ExtractUdpFunctionSymbols $udpWindowsHeaderFile
CompareExactSet 'UDP Windows shared header helper declarations' $expectedUdpWindowsHelperSymbols $udpWindowsHeaderSymbols
$udpWindowsCommonSymbols = ExtractUdpFunctionSymbols (Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_windows_common.c')
CompareExactSet 'UDP Windows common helper definitions' $expectedUdpWindowsHelperSymbols $udpWindowsCommonSymbols

$udpPosixHeaderIncludes = ExtractIncludedHeaders $udpPosixHeaderFile
EnsureRequiredInclude 'UDP POSIX shared header' 'stub_udp_posix.h' $udpPosixHeaderIncludes @('stub_common.h')
$udpPosixHeaderText = Get-Content -Raw -LiteralPath $udpPosixHeaderFile
EnsureTextContains 'UDP POSIX shared header guard' 'stub_udp_posix.h' $udpPosixHeaderText '#ifndef LOCKWIRE_NATIVE_STUB_UDP_POSIX_H'
EnsureTextContains 'UDP POSIX shared header guard' 'stub_udp_posix.h' $udpPosixHeaderText '#define LOCKWIRE_NATIVE_STUB_UDP_POSIX_H'
EnsureTextContains 'UDP POSIX shared header constants' 'stub_udp_posix.h' $udpPosixHeaderText '#define LOCKWIRE_MAX_UDP_HANDLES 32'
if ($udpPosixHeaderText.Contains('MOONBIT_FFI_EXPORT')) {
  Fail "UDP POSIX shared header must not declare exported FFI ABI symbols"
}
$udpPosixHeaderSymbols = ExtractUdpFunctionSymbols $udpPosixHeaderFile
CompareExactSet 'UDP POSIX shared header helper declarations' $expectedUdpPosixHelperSymbols $udpPosixHeaderSymbols
$udpPosixCommonSymbols = ExtractUdpFunctionSymbols (Join-Path $RepoRoot 'lockwire\driver\native\stub_udp_posix_common.c')
CompareExactSet 'UDP POSIX common helper definitions' $expectedUdpPosixHelperSymbols $udpPosixCommonSymbols

Write-Output "PASS native stub catalog matches moon.pkg native-stub files ($($pkgFiles.Count) C files, $($pkgNativeFfiFiles.Count) native FFI files, $($pkgFallbackFfiFiles.Count) fallback FFI files), capability ledger entries ($($capabilityLedgerEntries.Count) files, $helperOnlyCount helper-only, $fallbackMirrorCount fallback mirrors) align with C exports/native+fallback wrappers, and common status/handle/bytes, split clock Windows/POSIX/unsupported gates, pcap helper/writer, FramePool helper/lifecycle/state/io, Npcap phase boundaries/native shim targets/fallback wrappers, raw socket, plus UDP ABI symbol mirrors/responsibility matrices/platform gates/header guards/fallback lockdowns are aligned."
