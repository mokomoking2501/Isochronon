param(
  [int]$Port = 8976,
  [string]$OutDir = "_build\workbench-server-lifecycle",
  [ValidateSet("none", "ar7vf-fixed")]
  [string]$EvidenceSnapshot = "none",
  [ValidateSet("default", "moonecat-full-run-verification", "moonecat-full-run-native-verification")]
  [string]$Composition = "default",
  [string]$HurlFile = "workbench_server\cmd\main\api.hurl",
  [string[]]$ExtraServerArgument = @()
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path -LiteralPath ".").Path
$resolvedOutDir = [System.IO.Path]::GetFullPath((Join-Path $repoRoot $OutDir))
if (-not $resolvedOutDir.StartsWith($repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "Refusing to write lifecycle artifacts outside the workspace: $resolvedOutDir"
}
New-Item -ItemType Directory -Force -Path $resolvedOutDir | Out-Null

& moon build --target js --release isoproject_workbench_frontend\app
if ($LASTEXITCODE -ne 0) { throw "Frontend build failed; exit=$LASTEXITCODE" }
& moon build --target native --release workbench_server\cmd\main
if ($LASTEXITCODE -ne 0) { throw "Server build failed; exit=$LASTEXITCODE" }

$serverExe = Join-Path $repoRoot "_build\native\release\build\mokomoking2501\workbench_server\cmd\main\main.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
  throw "Workbench server executable not found: $serverExe"
}
$stdout = Join-Path $resolvedOutDir "server.stdout.log"
$stderr = Join-Path $resolvedOutDir "server.stderr.log"
$hostEvidencePath = Join-Path $resolvedOutDir "host-evidence.json"
$summaryPath = Join-Path $resolvedOutDir "summary.txt"
foreach ($path in @($stdout, $stderr, $hostEvidencePath, $summaryPath)) {
  if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
}

$serverArguments = @(
  "--host", "127.0.0.1", "--port", "$Port",
  "--evidence-snapshot", $EvidenceSnapshot,
  "--composition", $Composition
) + $ExtraServerArgument
$server = Start-Process `
  -FilePath $serverExe `
  -ArgumentList $serverArguments `
  -RedirectStandardOutput $stdout `
  -RedirectStandardError $stderr `
  -WindowStyle Hidden `
  -PassThru
$baseUrl = "http://127.0.0.1:$Port"
$hostEvidence = $null
$hostEvidenceJson = $null
try {
  $ready = $false
  for ($attempt = 0; $attempt -lt 80; $attempt++) {
    if ($server.HasExited) {
      throw "Workbench server exited early with code $($server.ExitCode)"
    }
    try {
      $response = Invoke-WebRequest -Uri "$baseUrl/api/host" -UseBasicParsing -TimeoutSec 1
      if ($response.StatusCode -eq 200) {
        $hostEvidenceJson = $response.Content
        $hostEvidence = $hostEvidenceJson | ConvertFrom-Json -ErrorAction Stop
        $ready = $true
        break
      }
    } catch {
      Start-Sleep -Milliseconds 100
    }
  }
  if (-not $ready) { throw "Workbench server did not become ready" }
  if ($hostEvidence.schema -ne "isochronon.workbench.host.v2") {
    throw "Workbench host evidence schema mismatch: $($hostEvidence.schema)"
  }
  if ($hostEvidence.service -ne "workbench-server" -or $hostEvidence.listener_bound -ne $true) {
    throw "Workbench host evidence did not describe the bound server"
  }
  $expectedHostFields = @(
    "schema", "service", "composition_generation", "composition_digest",
    "provider_catalog_digest", "provider_count", "backend_count", "providers",
    "listener_bound"
  )
  $actualHostFields = @($hostEvidence.PSObject.Properties.Name)
  if ($actualHostFields.Count -ne $expectedHostFields.Count) {
    throw "Workbench host contract field count mismatch"
  }
  foreach ($expectedField in $expectedHostFields) {
    if ($actualHostFields -notcontains $expectedField) {
      throw "Workbench host contract missing field: $expectedField"
    }
  }
  [System.IO.File]::WriteAllText(
    $hostEvidencePath,
    $hostEvidenceJson,
    [System.Text.UTF8Encoding]::new($false)
  )

  $hurl = Get-Command hurl -ErrorAction SilentlyContinue
  if ($null -eq $hurl) { throw "hurl is required for Workbench lifecycle validation" }
  & $hurl.Source --test --variable "base_url=$baseUrl" $HurlFile
  if ($LASTEXITCODE -ne 0) { throw "Workbench Hurl suite failed; exit=$LASTEXITCODE" }

  $bundleCheckDir = Join-Path $resolvedOutDir "bundle"
  & (Join-Path $repoRoot "scripts\check-workbench-frontend-bundle.ps1") -OutDir $bundleCheckDir
  if ($LASTEXITCODE -ne 0) { throw "Frontend bundle gate failed; exit=$LASTEXITCODE" }
  $expanded = Join-Path $bundleCheckDir "frontend.js"
  $node = Get-Command node -ErrorAction SilentlyContinue
  if ($null -eq $node) { throw "node is required for typed client validation" }
  & $node.Source scripts\check-workbench-typed-client.mjs $expanded $baseUrl $Composition
  if ($LASTEXITCODE -ne 0) { throw "Typed client validation failed; exit=$LASTEXITCODE" }
} finally {
  if (-not $server.HasExited) {
    Stop-Process -Id $server.Id -Force
    $server.WaitForExit()
  }
}

Start-Sleep -Milliseconds 200
$listener = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($null -ne $listener) {
  throw "Workbench server listener remains on port $Port"
}
$summaryLines = @(
  "schema=isochronon.workbench-server-lifecycle.v1 status=PASS port=$Port server_stopped=true evidence_snapshot=$EvidenceSnapshot composition=$Composition",
  "hurl=PASS typed_client=PASS frontend_bundle=PASS host_composition=PASS assurance_projection=scoped"
)
[System.IO.File]::WriteAllText(
  $summaryPath,
  ($summaryLines -join [Environment]::NewLine) + [Environment]::NewLine,
  [System.Text.UTF8Encoding]::new($false)
)
$summaryLines | Write-Output
