param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

# D77b thinned: keeps `git ls-files` discovery and `moon.pkg` parsing (imports +
# native-stub / native-ffi-target detection) and writes a JSON array of
# descriptors. The boundary rules (Lockwire downward-only, deterministic
# purity, profile independence, provider-contract/concrete-provider ownership,
# fieldbus_core removal, IsoProject provider independence, native-stub/ffi
# placement) are delegated to the MoonBit
# oracle at lockwire/test/cmd/main via `oracle-check --oracle package-boundaries`.
# Discovery + parsing stay here — the oracle only consumes structured descriptors
# (replaces_git_discovery = replaces_moon_pkg_parsing = false).

$ErrorActionPreference = 'Stop'

$savedErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$moonInfoOutput = @(& moon info 2>&1)
$moonInfoExitCode = $LASTEXITCODE
$ErrorActionPreference = $savedErrorActionPreference
if ($moonInfoExitCode -ne 0) {
  foreach ($line in $moonInfoOutput) {
    Write-Output $line
  }
  throw 'moon info failed while generating public interface facts'
}

function NormalizePath($Path) {
  $Path -replace '\\', '/'
}

function GetWorkspaceMoonPackages($Root) {
  $paths = @(& git -C $Root ls-files --cached --others --exclude-standard -- '*moon.pkg')

  if ($LASTEXITCODE -ne 0) {
    throw 'git ls-files failed while discovering workspace moon.pkg files'
  }

  @($paths |
    ForEach-Object { NormalizePath $_ } |
    Where-Object {
      Test-Path -LiteralPath (Join-Path $Root ($_ -replace '/', '\')) -PathType Leaf
    } |
    Sort-Object)
}

function GetArchitectureSourcePaths($Root) {
  $paths = @(& git -C $Root ls-files --cached --others --exclude-standard -- lockwire isoproject)

  if ($LASTEXITCODE -ne 0) {
    throw 'git ls-files failed while discovering architecture sources'
  }

  @($paths |
    ForEach-Object { NormalizePath $_ } |
    Where-Object {
      $_ -match '\.mbt$' -and
      (Test-Path -LiteralPath (Join-Path $Root ($_ -replace '/', '\')) -PathType Leaf)
    })
}

function GetUniqueSortedPaths($Paths) {
  @($Paths |
    Where-Object { $_ -ne '' } |
    Select-Object -Unique |
    Sort-Object)
}

function Test-MoonPackageRequiresGeneratedInterface([string]$Text) {
  -not ($Text -match 'pkgtype\s*\(\s*kind\s*:\s*"executable"\s*\)') -and
  -not ($Text -match 'implement\s*:') -and
  -not ($Text -match '"virtual"\s*:')
}

function GetArchitectureInterfaceFacts($Root, $PackagePaths) {
  $facts = @()
  foreach ($packagePath in $PackagePaths) {
    $isLockwire = $packagePath.StartsWith('lockwire/', [System.StringComparison]::OrdinalIgnoreCase) -or
      $packagePath -eq 'lockwire/moon.pkg'
    $isIsoProject = $packagePath.StartsWith('isoproject/', [System.StringComparison]::OrdinalIgnoreCase) -or
      $packagePath -eq 'isoproject/moon.pkg'
    if (-not $isLockwire -and -not $isIsoProject) {
      continue
    }
    $packageFile = Join-Path $Root ($packagePath -replace '/', '\')
    $packageText = Get-Content -Raw -LiteralPath $packageFile
    if (-not (Test-MoonPackageRequiresGeneratedInterface $packageText)) {
      continue
    }
    $packageDir = Split-Path -Parent $packagePath
    $interfacePath = NormalizePath (Join-Path $packageDir 'pkg.generated.mbti')
    $interfaceFile = Join-Path $Root ($interfacePath -replace '/', '\')
    $present = Test-Path -LiteralPath $interfaceFile -PathType Leaf
    $facts += , ([ordered]@{
      path = $interfacePath
      content = if ($present) { [System.IO.File]::ReadAllText($interfaceFile) } else { '' }
      generated_interface_required = $true
      generated_interface_present = [bool]$present
    })
  }
  @($facts)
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
      if ($scope -eq 'test' -or $scope -eq 'wbtest') {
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

$packagePaths = GetWorkspaceMoonPackages $RepoRoot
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

$sourcePaths = GetUniqueSortedPaths @(GetArchitectureSourcePaths $RepoRoot)
$sources = @($sourcePaths | ForEach-Object {
  $fullPath = Join-Path $RepoRoot ($_ -replace '/', '\')
  [ordered]@{
    path = $_
    content = [System.IO.File]::ReadAllText($fullPath)
    generated_interface_required = $false
    generated_interface_present = $true
  }
})
$sources += @(GetArchitectureInterfaceFacts $RepoRoot $packagePaths)
$sourceFactPaths = GetUniqueSortedPaths @($sources | ForEach-Object { $_.path })
$rootInterfaceFact = @($sources | Where-Object { $_.path -eq 'lockwire/pkg.generated.mbti' })
if ($rootInterfaceFact.Count -ne 1) {
  throw "expected exactly one root generated interface fact, found $($rootInterfaceFact.Count)"
}
$rootInterfaceContentLength = "$($rootInterfaceFact[0].content)".Length
$sourcesPath = Join-Path $env:TEMP ("lockwire-production-sources-{0}.json" -f [System.Guid]::NewGuid().ToString('N'))
[System.IO.File]::WriteAllText(
  $sourcesPath,
  (ConvertTo-Json -InputObject $sources -Depth 4 -Compress),
  [System.Text.UTF8Encoding]::new($false))

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'package-boundaries',
  '--descriptors-file', $descriptorsPath,
  '--sources-file', $sourcesPath)
try {
  $oracleOutput = & moon @oracleArgs 2>&1
  $oracleExitCode = $LASTEXITCODE
} finally {
  Remove-Item -LiteralPath $descriptorsPath -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $sourcesPath -Force -ErrorAction SilentlyContinue
}
foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "scanned=$($packagePaths.Count) workspace moon.pkg files"
Write-Output "scanned_sources=$($sourceFactPaths.Count) workspace Lockwire/IsoProject sources and required generated interfaces"
Write-Output "root_generated_interface_content_length=$rootInterfaceContentLength"

if ($oracleExitCode -ne 0) {
  Write-Output 'package_boundary_check=FAIL'
  exit 1
}
Write-Output 'package_boundary_check=PASS'
