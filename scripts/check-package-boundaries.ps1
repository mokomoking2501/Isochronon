param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'

function Fail($Messages) {
  foreach ($message in $Messages) {
    [Console]::Error.WriteLine($message)
  }
  exit 1
}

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
  $imports = New-Object System.Collections.Generic.List[string]
  $blocks = [regex]::Matches(
    $text,
    'import\s*\{(?<body>.*?)\}',
    [System.Text.RegularExpressions.RegexOptions]::Singleline
  )

  foreach ($block in $blocks) {
    $quoted = [regex]::Matches($block.Groups['body'].Value, '"(?<id>[^"]+)"')
    foreach ($match in $quoted) {
      $imports.Add($match.Groups['id'].Value)
    }
  }

  [PSCustomObject]@{
    Path = $RelativePath
    Imports = @($imports | Select-Object -Unique)
  }
}

function StartsWithAny($Value, $Prefixes) {
  foreach ($prefix in $Prefixes) {
    if ($Value.StartsWith($prefix)) {
      return $true
    }
  }
  return $false
}

function AddPrefixRuleViolations(
  [System.Collections.Generic.List[string]]$Failures,
  [string]$Rule,
  $Packages,
  [scriptblock]$PackageFilter,
  [string[]]$ForbiddenPrefixes,
  [string[]]$AllowedImports = @()
) {
  foreach ($package in $Packages) {
    if (-not (& $PackageFilter $package.Path)) {
      continue
    }

    foreach ($import in $package.Imports) {
      if ($import -in $AllowedImports) {
        continue
      }

      if (StartsWithAny $import $ForbiddenPrefixes) {
        $Failures.Add("${Rule}: $($package.Path) imports forbidden package $import")
      }
    }
  }
}

function AddPatternRuleViolations(
  [System.Collections.Generic.List[string]]$Failures,
  [string]$Rule,
  $Packages,
  [scriptblock]$PackageFilter,
  [string[]]$ForbiddenPatterns
) {
  foreach ($package in $Packages) {
    if (-not (& $PackageFilter $package.Path)) {
      continue
    }

    foreach ($import in $package.Imports) {
      foreach ($pattern in $ForbiddenPatterns) {
        if ($import -match $pattern) {
          $Failures.Add("${Rule}: $($package.Path) imports forbidden package $import")
        }
      }
    }
  }
}

function IsFieldbusHarnessPackage($Path) {
  $Path -like 'fieldbus_core/*_harness/moon.pkg'
}

$packagePaths = GetTrackedMoonPackages $RepoRoot
$packages = @($packagePaths | ForEach-Object { GetMoonPkgImports $RepoRoot $_ })
$failures = New-Object System.Collections.Generic.List[string]

$realOnlyLockwirePrefixes = @(
  'afate/lockwire/driver/native',
  'afate/lockwire/os',
  'afate/lockwire/hal',
  'afate/lockwire/reactor'
)

$providerPrefixes = @(
  'afate/fieldbus_core',
  'Afate2023/profinet_master',
  'mokomoking2501/MoonECAT',
  'afate/concord',
  'afate/isocontract'
)

$deterministicLockwirePackages = @(
  'lockwire/fault/moon.pkg',
  'lockwire/observe/moon.pkg',
  'lockwire/resource/moon.pkg',
  'lockwire/scenario/moon.pkg',
  'lockwire/sim/moon.pkg',
  'lockwire/trace/moon.pkg'
)

AddPrefixRuleViolations `
  $failures `
  'lockwire-reverse-dependency' `
  $packages `
  { param($path) $path.StartsWith('lockwire/') } `
  $providerPrefixes

AddPrefixRuleViolations `
  $failures `
  'deterministic-lockwire-no-real-runtime' `
  $packages `
  { param($path) $path -in $deterministicLockwirePackages } `
  @($realOnlyLockwirePrefixes + @('afate/lockwire/driver') + $providerPrefixes)

AddPrefixRuleViolations `
  $failures `
  'wasm-profile-no-live-runtime' `
  $packages `
  { param($path) $path -eq 'lockwire/wasm/moon.pkg' } `
  @($realOnlyLockwirePrefixes + @('afate/lockwire/driver') + $providerPrefixes)

AddPatternRuleViolations `
  $failures `
  'wasm-profile-no-zenoh-runtime' `
  $packages `
  { param($path) $path -eq 'lockwire/wasm/moon.pkg' } `
  @('(?i)zenoh')

AddPrefixRuleViolations `
  $failures `
  'fieldbus-protocol-no-os-capability-source' `
  $packages `
  { param($path) $path.StartsWith('fieldbus_core/') -and -not (IsFieldbusHarnessPackage $path) } `
  @($realOnlyLockwirePrefixes + @('afate/lockwire/driver'))

AddPrefixRuleViolations `
  $failures `
  'provider-harness-descriptor-only' `
  $packages `
  { param($path) IsFieldbusHarnessPackage $path } `
  @($realOnlyLockwirePrefixes + $providerPrefixes)

$corePackage = $packages | Where-Object { $_.Path -eq 'lockwire/core/moon.pkg' } | Select-Object -First 1
if ($null -ne $corePackage -and $corePackage.Imports.Count -gt 0) {
  $failures.Add(
    "lockwire-core-zero-dependency: lockwire/core/moon.pkg imports $($corePackage.Imports -join ', ')"
  )
}

foreach ($packagePath in $packagePaths) {
  $fullPath = Join-Path $RepoRoot ($packagePath -replace '/', '\')
  $text = Get-Content -Raw -LiteralPath $fullPath

  if ($text.Contains('"native-stub"') -and $packagePath -ne 'lockwire/driver/native/moon.pkg') {
    $failures.Add("native-stub-placement: $packagePath declares native-stub outside lockwire/driver/native")
  }

  if ($text -match '"ffi_[^"]+_native\.mbt"\s*:\s*\[\s*"native"\s*\]' -and
      $packagePath -ne 'lockwire/driver/native/moon.pkg') {
    $failures.Add("native-ffi-target-placement: $packagePath declares native FFI target outside lockwire/driver/native")
  }
}

if ($failures.Count -gt 0) {
  Fail $failures
}

Write-Output "PASS package boundary audit scanned $($packages.Count) tracked moon.pkg files."
