param(
  [string]$OutDir = '_build\provider-composition-contract',
  [ValidateSet('all')]
  [string]$Provider = 'all',
  [ValidateSet('wasm-gc', 'native', 'js')]
  [string]$Target = 'wasm-gc'
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$resolvedOutDir = if ([System.IO.Path]::IsPathRooted($OutDir)) {
  $OutDir
} else {
  Join-Path $repoRoot $OutDir
}
$consumerRoot = Join-Path $repoRoot 'compat\provider_composition_consumer'
$summaryPath = Join-Path $resolvedOutDir 'provider-composition-contract.json'
$stdoutPath = Join-Path $resolvedOutDir 'provider-composition-contract.stdout.txt'
$stderrPath = Join-Path $resolvedOutDir 'provider-composition-contract.stderr.txt'
New-Item -ItemType Directory -Path $resolvedOutDir -Force | Out-Null

Push-Location $consumerRoot
$savedErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
  & moon run cmd/main --target $Target 1> $stdoutPath 2> $stderrPath
  $exitCode = $LASTEXITCODE
} finally {
  $ErrorActionPreference = $savedErrorActionPreference
  Pop-Location
}

$stdout = if (Test-Path -LiteralPath $stdoutPath) {
  Get-Content -Raw -LiteralPath $stdoutPath
} else {
  ''
}
$digestMatch = [regex]::Match(
  $stdout,
  '(?m)^provider_bundle_catalog_digest=(?<digest>[0-9a-f]{64})\s*$'
)
$moonEcatCompositionDigestMatch = [regex]::Match(
  $stdout,
  '(?m)^moonecat_identity_composition_digest=(?<digest>[0-9a-f]{64})\s*$'
)
$moonEcatManifestDigestMatch = [regex]::Match(
  $stdout,
  '(?m)^moonecat_provider_manifest_digest=(?<digest>[0-9a-f]{64})\s*$'
)
$moonEcatProfileDigestMatch = [regex]::Match(
  $stdout,
  '(?m)^moonecat_selected_profile_digest=(?<digest>[0-9a-f]{64})\s*$'
)
$providerCountMatch = [regex]::Match(
  $stdout,
  '(?m)^provider_count=(?<count>[0-9]+)\s*$'
)
$runnerCountMatch = [regex]::Match(
  $stdout,
  '(?m)^runner_count=(?<count>[0-9]+)\s*$'
)
$operationCountMatch = [regex]::Match(
  $stdout,
  '(?m)^provider_operation_count=(?<count>[0-9]+)\s*$'
)
$providerCount = if ($providerCountMatch.Success) {
  [int]$providerCountMatch.Groups['count'].Value
} else {
  0
}
$runnerCount = if ($runnerCountMatch.Success) {
  [int]$runnerCountMatch.Groups['count'].Value
} else {
  0
}
$operationCount = if ($operationCountMatch.Success) {
  [int]$operationCountMatch.Groups['count'].Value
} else {
  0
}
$passes = $exitCode -eq 0 -and
  $stdout.Contains('provider_composition_contract=PASS') -and
  $digestMatch.Success -and
  $moonEcatCompositionDigestMatch.Success -and
  $moonEcatManifestDigestMatch.Success -and
  $moonEcatProfileDigestMatch.Success -and
  $providerCount -ge 2 -and
  $runnerCount -ge 1 -and
  $operationCount -ge 1 -and
  $stdout.Contains('executes_live_io=false')

$summary = [ordered]@{
  schema = 'isochronon.provider-composition-contract.v2'
  status = if ($passes) { 'provider-composition-ready' } else { 'failed' }
  provider_filter = $Provider
  requested_target = $Target
  provider_count = $providerCount
  capability_count = $runnerCount + $operationCount
  evidence_slot_count = $runnerCount + $operationCount
  runner_count = $runnerCount
  provider_operation_count = $operationCount
  executes_live_io = $false
  may_open_device_now = $false
  manifest_digest = if ($digestMatch.Success) {
    $digestMatch.Groups['digest'].Value
  } else {
    ''
  }
  moonecat_identity_composition_digest = if ($moonEcatCompositionDigestMatch.Success) {
    $moonEcatCompositionDigestMatch.Groups['digest'].Value
  } else {
    ''
  }
  moonecat_provider_manifest_digest = if ($moonEcatManifestDigestMatch.Success) {
    $moonEcatManifestDigestMatch.Groups['digest'].Value
  } else {
    ''
  }
  moonecat_selected_profile_digest = if ($moonEcatProfileDigestMatch.Success) {
    $moonEcatProfileDigestMatch.Groups['digest'].Value
  } else {
    ''
  }
  stdout_path = $stdoutPath
  stderr_path = $stderrPath
  command_exit_code = $exitCode
}
[System.IO.File]::WriteAllText(
  $summaryPath,
  ($summary | ConvertTo-Json -Depth 6),
  [System.Text.UTF8Encoding]::new($false)
)

Write-Output "provider_composition_contract=$(if ($passes) { 'PASS' } else { 'FAIL' })"
Write-Output "status=$($summary.status)"
Write-Output "manifest_path=$summaryPath"
Write-Output "manifest_digest=$($summary.manifest_digest)"
Write-Output "moonecat_identity_composition_digest=$($summary.moonecat_identity_composition_digest)"
Write-Output "moonecat_provider_manifest_digest=$($summary.moonecat_provider_manifest_digest)"
Write-Output "moonecat_selected_profile_digest=$($summary.moonecat_selected_profile_digest)"
Write-Output 'executes_live_io=false'
if (-not $passes) {
  exit 1
}
