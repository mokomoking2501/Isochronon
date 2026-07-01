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
  [regex]::Matches($nativeStubMatch.Groups['body'].Value, '"(?<file>[^"]+\.c)"') |
    ForEach-Object { $_.Groups['file'].Value }
)

$catalogFiles = @(
  [regex]::Matches($catalogText, 'c_files:\s*\[\s*"(?<file>[^"]+\.c)"\s*\]') |
    ForEach-Object { $_.Groups['file'].Value }
)

$pkgNativeFfiFiles = @(
  [regex]::Matches($pkgText, '"(?<file>ffi_[^"]+_native\.mbt)"\s*:\s*\[\s*"native"\s*\]') |
    ForEach-Object { $_.Groups['file'].Value }
)

$pkgFallbackFfiFiles = @(
  [regex]::Matches($pkgText, '"(?<file>ffi_[^"]+_fallback\.mbt)"\s*:\s*\[\s*"not"\s*,\s*"native"\s*\]') |
    ForEach-Object { $_.Groups['file'].Value }
)

$catalogNativeFfiFiles = @(
  [regex]::Matches($catalogText, 'native_ffi_files:\s*\[\s*"(?<file>[^"]+\.mbt)"\s*\]') |
    ForEach-Object { $_.Groups['file'].Value } |
    Select-Object -Unique
)

$catalogFallbackFfiFiles = @(
  [regex]::Matches($catalogText, 'fallback_ffi_files:\s*\[\s*"(?<file>[^"]+\.mbt)"\s*\]') |
    ForEach-Object { $_.Groups['file'].Value } |
    Select-Object -Unique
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

if ((UniqueCount $pkgFiles) -ne $pkgFiles.Count) {
  Fail "moon.pkg native-stub list contains duplicate C files"
}

if ((UniqueCount $catalogFiles) -ne $catalogFiles.Count) {
  Fail "native_stub_module_catalog contains duplicate C files"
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

Write-Output "PASS native stub catalog matches moon.pkg native-stub files ($($pkgFiles.Count) C files, $($pkgNativeFfiFiles.Count) native FFI files, $($pkgFallbackFfiFiles.Count) fallback FFI files)."
