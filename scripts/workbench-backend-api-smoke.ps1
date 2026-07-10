param(
  [int]$Port = 8787,
  [string]$HostName = "127.0.0.1",
  [string]$OutDir = "_build\workbench-backend-api-smoke",
  [int]$RequestTimeoutSec = 2
)

$ErrorActionPreference = "Stop"

$root = (Resolve-Path -LiteralPath ".").Path
$resolvedOutDir = Join-Path $root $OutDir
New-Item -ItemType Directory -Force -Path $resolvedOutDir | Out-Null

$stdout = Join-Path $resolvedOutDir "server.stdout.log"
$stderr = Join-Path $resolvedOutDir "server.stderr.log"
$summary = Join-Path $resolvedOutDir "summary.txt"
foreach ($path in @($stdout, $stderr, $summary)) {
  if (Test-Path -LiteralPath $path) {
    Remove-Item -LiteralPath $path -Force
  }
}

$vcvars = "C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"
$buildCommand = "moon build --target native isoproject\workbench_backend"
if (Test-Path -LiteralPath $vcvars) {
  $buildCommand = "call `"$vcvars`" >nul && $buildCommand"
}
& cmd.exe /d /s /c $buildCommand
if ($LASTEXITCODE -ne 0) {
  throw "Failed to build workbench backend; exit=$LASTEXITCODE"
}

$backendExe = Join-Path $root "_build\native\debug\build\afate\isoproject\workbench_backend\workbench_backend.exe"
if (-not (Test-Path -LiteralPath $backendExe)) {
  throw "Workbench backend executable not found after build: $backendExe"
}

$process = Start-Process `
  -FilePath $backendExe `
  -ArgumentList @("--host", $HostName, "--port", $Port) `
  -RedirectStandardOutput $stdout `
  -RedirectStandardError $stderr `
  -WindowStyle Hidden `
  -PassThru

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

  if ($RootProcess -ne $null -and -not $RootProcess.HasExited) {
    Stop-Process -Id $RootProcess.Id -Force
    if (-not $RootProcess.WaitForExit(5000)) {
      throw "Timed out stopping workbench backend PID $($RootProcess.Id)"
    }
  }

  $released = $false
  for ($i = 0; $i -lt 20; $i++) {
    if (-not (Test-WorkbenchListener -Address $Address -Port $Port)) {
      $released = $true
      break
    }
    Start-Sleep -Milliseconds 100
  }
  if (-not $released) {
    throw "Workbench backend listener still accepts connections on ${Address}:$Port after server cleanup"
  }
}

function Invoke-WorkbenchEndpoint {
  param(
    [string]$Method,
    [string]$Path,
    [int]$ExpectedStatus,
    [string]$ExpectedText
  )

  $uri = "http://${HostName}:$Port$Path"
  $response = $null
  try {
    $response = Invoke-WebRequest -UseBasicParsing -Method $Method -Uri $uri -Proxy $null -TimeoutSec $RequestTimeoutSec
    $status = [int]$response.StatusCode
    $content = [string]$response.Content
  } catch {
    if ($_.Exception.Response -eq $null) {
      throw
    }
    $response = $_.Exception.Response
    $status = [int]$response.StatusCode
    $reader = [System.IO.StreamReader]::new($response.GetResponseStream())
    try {
      $content = $reader.ReadToEnd()
    } finally {
      $reader.Dispose()
    }
  }

  if ($status -ne $ExpectedStatus) {
    throw "Expected $Method $Path to return $ExpectedStatus, got $status"
  }
  if ($content -notlike "*$ExpectedText*") {
    throw "Expected $Method $Path body to contain '$ExpectedText'"
  }
  return "endpoint method=$Method path=$Path status=$status match=$ExpectedText"
}

try {
  $baseUri = "http://${HostName}:$Port/api/workbench/plan"
  $ready = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($process.HasExited) {
      throw "workbench backend exited before API smoke; see $stderr"
    }
    try {
      Invoke-WebRequest -UseBasicParsing -Method Get -Uri $baseUri -Proxy $null -TimeoutSec $RequestTimeoutSec | Out-Null
      $ready = $true
      break
    } catch {
      Start-Sleep -Milliseconds 250
    }
  }
  if (-not $ready) {
    throw "workbench backend did not become ready on $baseUri"
  }

  $lines = @()
  $lines += "schema=isoproject.workbench-backend-api-smoke.v1 status=running host=$HostName port=$Port"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/" -ExpectedStatus 200 -ExpectedText "IsoProject Workbench"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/workbench.js" -ExpectedStatus 200 -ExpectedText "/api/project/tree"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/workbench/plan" -ExpectedStatus 200 -ExpectedText "server_executes_live_io_now=false"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/interfaces" -ExpectedStatus 200 -ExpectedText "server_opens_nic_now=false"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/project/tree" -ExpectedStatus 200 -ExpectedText "isoproject.workbench.project-tree.v1"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/tasks" -ExpectedStatus 200 -ExpectedText '"runtime_status":"not-observed"'
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/workbench/live-route" -ExpectedStatus 403 -ExpectedText "status=refused"
} finally {
  Stop-WorkbenchServer -RootProcess $process -Address $HostName -Port $Port
}

$lines += "schema=isoproject.workbench-backend-api-smoke.v1 status=PASS host=$HostName port=$Port server_stopped=true"
$lines | Set-Content -LiteralPath $summary -Encoding UTF8
$lines
