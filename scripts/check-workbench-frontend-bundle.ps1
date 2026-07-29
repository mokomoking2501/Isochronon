param(
  [string]$OutDir = "_build\workbench-frontend-bundle-check"
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path -LiteralPath ".").Path
$resolvedOutDir = [System.IO.Path]::GetFullPath((Join-Path $root $OutDir))
if (-not $resolvedOutDir.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "Refusing to write frontend bundle artifacts outside the workspace: $resolvedOutDir"
}
New-Item -ItemType Directory -Force -Path $resolvedOutDir | Out-Null

$frontendInput = Join-Path $root "_build\js\release\build\mokomoking2501\isoproject_workbench_frontend\app\app.js"
$first = Join-Path $resolvedOutDir "frontend-first.js.gz"
$second = Join-Path $resolvedOutDir "frontend-second.js.gz"
$expanded = Join-Path $resolvedOutDir "frontend.js"
foreach ($path in @($first, $second, $expanded)) {
  if (Test-Path -LiteralPath $path) {
    Remove-Item -LiteralPath $path -Force
  }
}

Write-Host "frontend-bundle-check phase=build package=isoproject_workbench_frontend/app"
& moon build --target js --release isoproject_workbench_frontend\app
if ($LASTEXITCODE -ne 0) {
  throw "Failed to build workbench frontend JS; exit=$LASTEXITCODE"
}
if (-not (Test-Path -LiteralPath $frontendInput)) {
  throw "Workbench frontend JS output not found: $frontendInput"
}

function New-WorkbenchFrontendGzip {
  param([string]$Output)
  & moon run `
    --target-dir _build\workbench-frontend-scripts `
    --target js `
    scripts\build-workbench-frontend.mbtx `
    $frontendInput `
    $Output
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to postprocess workbench frontend JS; exit=$LASTEXITCODE"
  }
}

Write-Host "frontend-bundle-check phase=reproducibility"
New-WorkbenchFrontendGzip -Output $first
New-WorkbenchFrontendGzip -Output $second
$firstBytes = [System.IO.File]::ReadAllBytes($first)
$secondBytes = [System.IO.File]::ReadAllBytes($second)
if (-not [System.Linq.Enumerable]::SequenceEqual([byte[]]$firstBytes, [byte[]]$secondBytes)) {
  throw "Repeated frontend gzip generation produced different bytes"
}
if ($firstBytes.Length -lt 10 -or $firstBytes[0] -ne 0x1f -or $firstBytes[1] -ne 0x8b) {
  throw "Frontend artifact is not gzip"
}
if ($firstBytes[4] -ne 0 -or $firstBytes[5] -ne 0 -or $firstBytes[6] -ne 0 -or $firstBytes[7] -ne 0 -or $firstBytes[9] -ne 255) {
  throw "Frontend gzip deterministic header mismatch"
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

$requiredTokens = @(
  "IsoProjectWorkbenchApiContract",
  "IsoProjectWorkbenchApiRequests",
  "IsoProjectWorkbenchApiResponses",
  "workbench frontend document template is incomplete",
  "method: endpoint.http_method",
  "endpoint.status_codes.includes(response.status)",
  "typed response rejected",
  "decodeRunnerFrame",
  'fetchResource("project-libraries")',
  "library-asset-body",
  'fetchResource("project-run-plans")',
  "run-plan-profile-body",
  'fetchResource("project-validation")',
  "validation-binding-body",
  'fetchResource("project-capabilities")',
  "capability-device-body",
  'fetchResource("project-contract-requirements")',
  "contract-requirement-body",
  'fetchResource("project-protocol-sessions")',
  "protocol-edge-body",
  "protocol-projection-body",
  "protocol-local-step-body",
  'fetchResource("runtime-protocols")',
  "protocol-runtime-rule-body",
  "protocol-runtime-manifest-body",
  "protocol-runtime-manifest-issue-body",
  "protocol-runtime-binding-body",
  "protocol-runtime-binding-issue-body",
  "protocol-runtime-plan-body",
  "library-adapter-binding-body",
  "library-manifest-bundle-body",
  "library-manifest-bundle-issue-body",
  "protocol-runtime-bundle",
  "protocol_adapter_binding_id",
  "protocol_provider_slot_id",
  "protocolMonitor.manifest_bundle_asset_id !== runner.protocol_manifest_bundle_asset_id",
  "protocolMonitor.manifest_source_package_id !== runner.protocol_manifest_source_package_id",
  "protocolMonitor.manifest_source_symbol !== runner.protocol_manifest_source_symbol",
  "protocolMonitor.workbench_composition_generation !== runner.workbench_composition_generation",
  "protocolMonitor.manifest_bundle_catalog_digest !== runner.manifest_bundle_catalog_digest",
  "protocolMonitor.manifest_bundle_resolution_digest !== runner.manifest_bundle_resolution_digest",
  "protocol-runtime-epoch-body",
  "protocol-runtime-catalog-issue-body",
  "protocol-runtime-event-body",
  "protocol-runtime-role-body",
  "protocol-runtime-violation-body",
  'apiFetch("project-artifact-import"',
  "window.setInterval(refreshRuntime"
)
foreach ($token in $requiredTokens) {
  if ($source.IndexOf($token, [System.StringComparison]::Ordinal) -lt 0) {
    throw "Expanded frontend bundle is missing token: $token"
  }
}
foreach ($obsolete in @(
  "/workbench-contract.js",
  "/workbench.js",
  "provider.descriptor_path",
  "provider.package_id",
  "provider.live_default_allowed",
  "binding.provider_id"
)) {
  if ($source.IndexOf($obsolete, [System.StringComparison]::Ordinal) -ge 0) {
    throw "Expanded frontend bundle still contains obsolete route: $obsolete"
  }
}
foreach ($rawDecode in @("response.json()", "JSON.parse(message.data)")) {
  if ($source.IndexOf($rawDecode, [System.StringComparison]::Ordinal) -ge 0) {
    throw "Expanded frontend bundle bypasses typed response boundary: $rawDecode"
  }
}

$node = Get-Command node -ErrorAction SilentlyContinue
if ($null -eq $node) {
  throw "node is required for frontend bundle syntax validation"
}
& $node.Source --check $expanded
if ($LASTEXITCODE -ne 0) {
  throw "Expanded frontend bundle failed node --check"
}

$digest = (Get-FileHash -LiteralPath $first -Algorithm SHA256).Hash.ToLowerInvariant()
@(
  "schema=isoproject.workbench-frontend-bundle-check.v1 status=PASS",
  "input=$frontendInput",
  "gzip_bytes=$($firstBytes.Length) gzip_sha256=$digest deterministic_header=true repeated_bytes_equal=true",
  "expanded_bytes=$([System.Text.Encoding]::UTF8.GetByteCount($source)) node_syntax=PASS typed_response_boundary=present raw_state_decode=absent obsolete_routes=absent live_evidence_claim=false"
)
