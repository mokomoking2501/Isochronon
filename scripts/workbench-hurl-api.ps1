param(
  [int]$Port = 8831,
  [string]$HostName = "127.0.0.1",
  [string]$OutDir = "_build\workbench-hurl-api",
  [int]$RequestTimeoutSec = 5
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path -LiteralPath ".").Path
$resolvedOutDir = [System.IO.Path]::GetFullPath((Join-Path $root $OutDir))
if (-not $resolvedOutDir.StartsWith($root, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "Refusing to write Hurl artifacts outside the workspace: $resolvedOutDir"
}
New-Item -ItemType Directory -Force -Path $resolvedOutDir | Out-Null

$stdout = Join-Path $resolvedOutDir "server.stdout.log"
$stderr = Join-Path $resolvedOutDir "server.stderr.log"
$hurlLog = Join-Path $resolvedOutDir "hurl.log"
$summary = Join-Path $resolvedOutDir "summary.txt"
$oversizedBody = Join-Path $resolvedOutDir "oversized-project.txt"
foreach ($path in @($stdout, $stderr, $hurlLog, $summary, $oversizedBody)) {
  if (Test-Path -LiteralPath $path) {
    Remove-Item -LiteralPath $path -Force
  }
}
[System.IO.File]::WriteAllText(
  $oversizedBody,
  ("x" * 65537),
  [System.Text.UTF8Encoding]::new($false)
)
$hurl = Get-Command hurl -ErrorAction SilentlyContinue
if ($null -eq $hurl) {
  throw "hurl is required for the workbench API gate"
}

$vcvars = "C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"
$buildCommand = "moon build --target js --release isoproject_workbench_frontend\app && moon build --target native isoproject\workbench_backend"
if (Test-Path -LiteralPath $vcvars) {
  $buildCommand = "call `"$vcvars`" >nul && $buildCommand"
}
Write-Host "hurl-gate phase=build package=isoproject/workbench_backend"
& cmd.exe /d /s /c $buildCommand
if ($LASTEXITCODE -ne 0) {
  throw "Failed to build workbench backend; exit=$LASTEXITCODE"
}

$backendExe = Join-Path $root "_build\native\debug\build\mokomoking2501\isoproject\workbench_backend\workbench_backend.exe"
if (-not (Test-Path -LiteralPath $backendExe)) {
  throw "Workbench backend executable not found after build: $backendExe"
}

function Test-WorkbenchListener {
  param(
    [string]$Address,
    [int]$Port,
    [int]$TimeoutMs = 250
  )

  $client = [System.Net.Sockets.TcpClient]::new()
  try {
    $connect = $client.ConnectAsync($Address, $Port)
    if (-not $connect.Wait($TimeoutMs)) {
      return $false
    }
    return $client.Connected
  } catch {
    return $false
  } finally {
    $client.Dispose()
  }
}

function Stop-WorkbenchServer {
  param(
    [System.Diagnostics.Process]$RootProcess,
    [string]$Address,
    [int]$Port
  )

  if ($null -ne $RootProcess -and -not $RootProcess.HasExited) {
    Stop-Process -Id $RootProcess.Id -Force
    if (-not $RootProcess.WaitForExit(5000)) {
      throw "Timed out stopping workbench backend PID $($RootProcess.Id)"
    }
  }
  for ($index = 0; $index -lt 20; $index++) {
    if (-not (Test-WorkbenchListener -Address $Address -Port $Port)) {
      return
    }
    Start-Sleep -Milliseconds 100
  }
  throw "Workbench backend listener still accepts connections on ${Address}:$Port after cleanup"
}

if (Test-WorkbenchListener -Address $HostName -Port $Port) {
  throw "Refusing to start Hurl gate because ${HostName}:$Port is already in use"
}

$process = Start-Process `
  -FilePath $backendExe `
  -ArgumentList @("--host", $HostName, "--port", $Port) `
  -RedirectStandardOutput $stdout `
  -RedirectStandardError $stderr `
  -WindowStyle Hidden `
  -PassThru

$status = "FAIL"
try {
  $readyUri = "http://${HostName}:$Port/api/workbench/plan"
  $ready = $false
  for ($index = 0; $index -lt 40; $index++) {
    if ($process.HasExited) {
      throw "Workbench backend exited before Hurl gate; see $stderr"
    }
    try {
      Invoke-WebRequest `
        -UseBasicParsing `
        -Method Get `
        -Uri $readyUri `
        -Proxy $null `
        -TimeoutSec $RequestTimeoutSec | Out-Null
      $ready = $true
      break
    } catch {
      Start-Sleep -Milliseconds 250
    }
  }
  if (-not $ready) {
    throw "Workbench backend did not become ready on $readyUri"
  }

  $hurlFile = Join-Path $root "isoproject\workbench_backend\api.hurl"
  $baseUrl = "http://${HostName}:$Port"
  Write-Host "hurl-gate phase=test file=isoproject/workbench_backend/api.hurl base_url=$baseUrl"
  $previousErrorActionPreference = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  $hurlOutput = & $hurl.Source `
    --test `
    --jobs 1 `
    --no-output `
    --no-proxy $HostName `
    --connect-timeout $RequestTimeoutSec `
    --max-time $RequestTimeoutSec `
    --file-root $resolvedOutDir `
    --variable "base_url=$baseUrl" `
    $hurlFile 2>&1
  $hurlExit = $LASTEXITCODE
  $ErrorActionPreference = $previousErrorActionPreference
  @($hurlOutput) | Set-Content -LiteralPath $hurlLog -Encoding UTF8
  if ($hurlExit -ne 0) {
    @($hurlOutput) | ForEach-Object { Write-Host $_ }
    throw "Hurl API gate failed; exit=$hurlExit log=$hurlLog"
  }
  $status = "PASS"
} finally {
  Write-Host "hurl-gate phase=cleanup host=$HostName port=$Port pid=$($process.Id)"
  Stop-WorkbenchServer -RootProcess $process -Address $HostName -Port $Port
}

$summaryLines = @(
  "schema=isoproject.workbench-hurl-api.v1 status=$status",
  "host=$HostName port=$Port server_stopped=true",
  "hurl_file=isoproject/workbench_backend/api.hurl",
  "frontend_asset=single-gzip-bundle content_encoding=gzip cache_control=no-cache vary=Accept-Encoding obsolete_contract_route=404",
  "status_codes=200,202,400,403,404,409,413,422",
  "project_revisions=1,2 project_validation=revision-bound,declarations-15,bindings-13,issues-0 capability_matrix=revision-bound,devices-2,declared-2,issues-0 contract_requirements=revision-bound,bindings-1,requirements-4,issues-0,mismatch-preview-422,mismatch-activate-422 protocol_sessions=revision-bound,sessions-1,roles-2,edges-4,projections-2,local-steps-8,conformance-evaluated-false,issues-0,mismatch-preview-422,mismatch-activate-422 protocol_runtime_catalog=schema-v4,manifest-registry,project-binding,revision-bound,manifests-1,providers-1,bindings-1,mappings-1,rules-9,evaluators-2,stale-digest-preview-422,explicit-endpoints,initial-not-observed,stop-reset,activation-reset,no-live report_gate=empty,invalid-json,validation-error,not-ready,stale-context,invalid-query,not-found artifact_gate=empty,invalid-json,validation-error,not-found,reset import_gate=invalid-json,unsupported-schema live_evidence_claim=false"
)
$summaryLines | Set-Content -LiteralPath $summary -Encoding UTF8
$summaryLines
