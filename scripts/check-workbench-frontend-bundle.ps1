param(
  [string]$OutDir = "_build\workbench-frontend-bundle-check"
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path -LiteralPath ".").Path
$resolvedOutDir = if ([System.IO.Path]::IsPathRooted($OutDir)) {
  [System.IO.Path]::GetFullPath($OutDir)
} else {
  [System.IO.Path]::GetFullPath((Join-Path $repoRoot $OutDir))
}
if (-not $resolvedOutDir.StartsWith($repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "Refusing to write frontend artifacts outside the workspace: $resolvedOutDir"
}
New-Item -ItemType Directory -Force -Path $resolvedOutDir | Out-Null

& moon build --target js --release isoproject_workbench_frontend\app
if ($LASTEXITCODE -ne 0) {
  throw "Frontend JS build failed; exit=$LASTEXITCODE"
}
$frontendInput = Join-Path $repoRoot "_build\js\release\build\mokomoking2501\isoproject_workbench_frontend\app\app.js"
if (-not (Test-Path -LiteralPath $frontendInput)) {
  throw "Frontend JS output not found: $frontendInput"
}

$first = Join-Path $resolvedOutDir "frontend-first.js.gz"
$second = Join-Path $resolvedOutDir "frontend-second.js.gz"
$expanded = Join-Path $resolvedOutDir "frontend.js"

function New-FrontendBundle {
  param([string]$Output)
  & moon run `
    --target-dir _build\workbench-frontend-scripts `
    --target js `
    scripts\build-workbench-frontend.mbtx `
    $frontendInput `
    $Output
  if ($LASTEXITCODE -ne 0) {
    throw "Frontend postprocess failed; exit=$LASTEXITCODE"
  }
}

New-FrontendBundle -Output $first
New-FrontendBundle -Output $second
$firstBytes = [System.IO.File]::ReadAllBytes($first)
$secondBytes = [System.IO.File]::ReadAllBytes($second)
if (-not [System.Linq.Enumerable]::SequenceEqual([byte[]]$firstBytes, [byte[]]$secondBytes)) {
  throw "Repeated frontend generation produced different bytes"
}
if ($firstBytes.Length -lt 10 -or $firstBytes[0] -ne 0x1f -or $firstBytes[1] -ne 0x8b) {
  throw "Frontend artifact is not gzip"
}
if ($firstBytes[4] -ne 0 -or $firstBytes[5] -ne 0 -or $firstBytes[6] -ne 0 -or $firstBytes[7] -ne 0 -or $firstBytes[9] -ne 255) {
  throw "Frontend gzip header is not deterministic"
}

$inputStream = [System.IO.MemoryStream]::new($firstBytes, $false)
$gzipStream = [System.IO.Compression.GZipStream]::new(
  $inputStream,
  [System.IO.Compression.CompressionMode]::Decompress
)
$outputStream = [System.IO.MemoryStream]::new()
try {
  $gzipStream.CopyTo($outputStream)
} finally {
  $gzipStream.Dispose()
  $inputStream.Dispose()
}
$source = [System.Text.Encoding]::UTF8.GetString($outputStream.ToArray())
$outputStream.Dispose()
[System.IO.File]::WriteAllText($expanded, $source, [System.Text.UTF8Encoding]::new($false))

foreach ($token in @(
  "IsochrononWorkbenchTyped",
  "projectDecoder",
  "runDecoder",
  "artifactDecoder",
  "hostDecoder",
  "verificationDecoder",
  "ethercatDecoder",
  "ethercatActionDecoder",
  "ethercatStartGateBuilder",
  "ethercatVerifyBuilder",
  'exact("/api/project"',
  'exact("/api/run?cursor=1"',
  'exact("/api/artifact"',
  'exact("/api/host"',
  'exact("/api/verification"',
  'exact("/api/ethercat"',
  'post("/api/ethercat/action"',
  'id="ethercat-gate"',
  'id="ethercat-verify"',
  'id="ethercat"',
  "response.text()",
  "isochronon.workbench.ethercat-action.v1",
  "isochronon.workbench.start-run.v1",
  "isochronon.workbench.cancel-run.v1"
)) {
  if ($source.IndexOf($token, [System.StringComparison]::Ordinal) -lt 0) {
    throw "Frontend bundle is missing required token: $token"
  }
}
foreach ($obsolete in @(
  "endpoint-manifest",
  "api-contract.v1",
  "response.json()",
  "schema-name",
  "genericDecode",
  "isoproject/workbench_"
)) {
  if ($source.IndexOf($obsolete, [System.StringComparison]::Ordinal) -ge 0) {
    throw "Frontend bundle contains retired surface: $obsolete"
  }
}

$node = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $node) {
  throw "node is required for frontend syntax validation"
}
& $node.Source --check $expanded
if ($LASTEXITCODE -ne 0) {
  throw "Expanded frontend bundle failed node --check"
}

$digest = (Get-FileHash -LiteralPath $first -Algorithm SHA256).Hash.ToLowerInvariant()
Write-Output "schema=isochronon.workbench-frontend-bundle-check.v1 status=PASS"
Write-Output "gzip_bytes=$($firstBytes.Length) gzip_sha256=$digest repeated_bytes_equal=true deterministic_header=true"
Write-Output "typed_concrete_decoders=present raw_response_json=absent endpoint_manifest=absent assurance_projection=scoped"
