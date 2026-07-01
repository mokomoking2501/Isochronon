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

if ($pkgFiles.Count -eq 0) {
  Fail "moon.pkg native-stub list is empty"
}

if ($catalogFiles.Count -eq 0) {
  Fail "native_stub_module_catalog has no c_files entries"
}

if ((UniqueCount $pkgFiles) -ne $pkgFiles.Count) {
  Fail "moon.pkg native-stub list contains duplicate C files"
}

if ((UniqueCount $catalogFiles) -ne $catalogFiles.Count) {
  Fail "native_stub_module_catalog contains duplicate C files"
}

$missingFromCatalog = @($pkgFiles | Where-Object { $_ -notin $catalogFiles })
$extraInCatalog = @($catalogFiles | Where-Object { $_ -notin $pkgFiles })

if ($missingFromCatalog.Count -gt 0) {
  Fail "catalog is missing moon.pkg native-stub files: $($missingFromCatalog -join ', ')"
}

if ($extraInCatalog.Count -gt 0) {
  Fail "catalog contains C files not listed in moon.pkg native-stub: $($extraInCatalog -join ', ')"
}

Write-Output "PASS native stub catalog matches moon.pkg native-stub files ($($pkgFiles.Count) files)."
