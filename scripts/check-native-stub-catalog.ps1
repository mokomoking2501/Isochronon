param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

# D77 thinned: this script was 1952 lines of moon.pkg parsing, C source export
# scanning, FFI source/include lattice/platform gate/header guard checks. All
# of that is now owned by the self-contained MoonBit oracle at
# lockwire/test/native_stub_catalog (verified by `moon test` fixtures). This
# wrapper just invokes the oracle and surfaces PASS/FAIL.

$ErrorActionPreference = 'Stop'

# RepoRoot accepted for CLI compatibility; the oracle reads no files (the
# catalog is hardcoded in the owner package). Kept so existing callers that
# pass -RepoRoot still work.
if (-not (Test-Path -LiteralPath $RepoRoot)) {
  throw "RepoRoot not found: $RepoRoot"
}

$oracleArgs = @('run', 'lockwire/test/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'native-stub-catalog')
$oracleOutput = & moon @oracleArgs 2>&1
$oracleExitCode = $LASTEXITCODE

foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

if ($oracleExitCode -ne 0) {
  Write-Output 'stub_catalog_check=FAIL'
  exit 1
}
Write-Output 'stub_catalog_check=PASS'
