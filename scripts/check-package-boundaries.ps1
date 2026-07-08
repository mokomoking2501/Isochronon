param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

# D77b thinned: keeps `git ls-files` discovery and `moon.pkg` parsing (imports +
# native-stub / native-ffi-target detection) and writes a JSON array of
# descriptors. The boundary rules (lockwire reverse-dependency, deterministic
# purity, wasm runtime separation, provider-harness descriptor-only, lockwire
# core zero-dependency, native-stub/ffi placement) are delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `oracle-check --oracle package-boundaries`.
# Discovery + parsing stay here — the oracle only consumes structured descriptors
# (replaces_git_discovery = replaces_moon_pkg_parsing = false).

$ErrorActionPreference = 'Stop'

function NormalizePath($Path) {
  $Path -replace '\\', '/'
}

function GetTrackedMoonPackages($Root) {
  $paths = @(& git -C $Root ls-files -- '*moon.pkg')

  if ($LASTEXITCODE -ne 0) {
    throw 'git ls-files failed while discovering tracked moon.pkg files'
  }

  @($paths | ForEach-Object { NormalizePath $_ } | Sort-Object)
}

function GetMoonPkgImports($Root, $RelativePath) {
  $path = Join-Path $Root ($RelativePath -replace '/', '\')
  $text = Get-Content -Raw -LiteralPath $path
  $prod = New-Object System.Collections.Generic.List[string]
  $test = New-Object System.Collections.Generic.List[string]
  # Match `import { ... }` optionally followed by `for "..."`; the `for` suffix
  # tells whether this import block is test-only (test deps are not production
  # architecture and are excluded from boundary rules). `for "<target>"`
  # build-conditional blocks are still production imports.
  $blocks = [regex]::Matches(
    $text,
    'import\s*\{(?<body>.*?)\}\s*(?:for\s*"(?<scope>[^"]+)")?',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )

  foreach ($block in $blocks) {
    $quoted = [regex]::Matches($block.Groups['body'].Value, '"(?<id>[^"]+)"')
    $scope = "$($block.Groups['scope'].Value)"
    foreach ($match in $quoted) {
      $id = $match.Groups['id'].Value
      if ($scope -eq 'test') {
        $test.Add($id)
      } else {
        $prod.Add($id)
      }
    }
  }

  [ordered]@{
    imports = @($prod | Select-Object -Unique)
    test_imports = @($test | Select-Object -Unique)
  }
}

function Test-MoonPkgDeclaresNativeStub([string]$Text) {
  [bool]$Text.Contains('"native-stub"')
}

function Test-MoonPkgDeclaresNativeFfiTarget([string]$Text) {
  [bool]($Text -match '"ffi_[^"]+_native\.mbt"\s*:\s*\[\s*"native"\s*\]')
}

$packagePaths = GetTrackedMoonPackages $RepoRoot
$descriptors = @()
foreach ($packagePath in $packagePaths) {
  $fullPath = Join-Path $RepoRoot ($packagePath -replace '/', '\')
  $text = Get-Content -Raw -LiteralPath $fullPath
  $parsed = GetMoonPkgImports $RepoRoot $packagePath
  $descriptors += , ([ordered]@{
    path                        = $packagePath
    imports                     = @($parsed.imports)
    test_imports                = @($parsed.test_imports)
    declares_native_stub        = [bool](Test-MoonPkgDeclaresNativeStub $text)
    declares_native_ffi_target  = [bool](Test-MoonPkgDeclaresNativeFfiTarget $text)
  })
}

$descriptorsPath = Join-Path $env:TEMP ("package-boundary-descriptors-{0}.json" -f [System.Guid]::NewGuid().ToString('N'))
[System.IO.File]::WriteAllText(
  $descriptorsPath,
  (ConvertTo-Json -InputObject $descriptors -Depth 8 -Compress),
  [System.Text.UTF8Encoding]::new($false))

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'package-boundaries',
  '--descriptors-file', $descriptorsPath)
try {
  $oracleOutput = & moon @oracleArgs 2>&1
  $oracleExitCode = $LASTEXITCODE
} finally {
  Remove-Item -LiteralPath $descriptorsPath -Force -ErrorAction SilentlyContinue
}
foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "scanned=$($packagePaths.Count) tracked moon.pkg files"

if ($oracleExitCode -ne 0) {
  Write-Output 'package_boundary_check=FAIL'
  exit 1
}
Write-Output 'package_boundary_check=PASS'
