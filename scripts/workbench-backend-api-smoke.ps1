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
$servedContractJs = Join-Path $resolvedOutDir "workbench-contract.js"
$servedBehaviorJs = Join-Path $resolvedOutDir "workbench.js"
$typedBuilderScript = Join-Path $resolvedOutDir "typed-builder-check.js"
foreach ($path in @($stdout, $stderr, $summary, $servedContractJs, $servedBehaviorJs, $typedBuilderScript)) {
  if (Test-Path -LiteralPath $path) {
    Remove-Item -LiteralPath $path -Force
  }
}

$vcvars = "C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"
$buildCommand = "moon build --target js --release isoproject_workbench_frontend\app && moon build --target native isoproject\workbench_backend"
if (Test-Path -LiteralPath $vcvars) {
  $buildCommand = "call `"$vcvars`" >nul && $buildCommand"
}
Write-Host "smoke phase=build package=isoproject/workbench_backend"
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

  if ($null -ne $RootProcess -and -not $RootProcess.HasExited) {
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
    [string[]]$ExpectedText,
    [string]$Body = "",
    [string]$ContentType = ""
  )

  $uri = "http://${HostName}:$Port$Path"
  Write-Host "smoke request method=$Method path=$Path expected=$ExpectedStatus"
  $request = @{
    UseBasicParsing = $true
    Method = $Method
    Uri = $uri
    Proxy = $null
    TimeoutSec = $RequestTimeoutSec
  }
  if ($Body.Length -gt 0) {
    $request.Body = $Body
    $request.ContentType = $ContentType
  }
  try {
    $response = Invoke-WebRequest @request
    $status = [int]$response.StatusCode
    $content = [string]$response.Content
  } catch {
    if ($null -eq $_.Exception.Response) {
      throw
    }
    $response = $_.Exception.Response
    $status = [int]$response.StatusCode
    $responseStream = $response.GetResponseStream()
    if ($responseStream.CanTimeout) {
      $responseStream.ReadTimeout = $RequestTimeoutSec * 1000
    }
    $reader = [System.IO.StreamReader]::new($responseStream)
    try {
      $content = $reader.ReadToEnd()
    } finally {
      $reader.Dispose()
    }
  }

  if ($status -ne $ExpectedStatus) {
    throw "Expected $Method $Path to return $ExpectedStatus, got $status"
  }
  foreach ($text in $ExpectedText) {
    if ($content -notlike "*$text*") {
      throw "Expected $Method $Path body to contain '$text'"
    }
  }
  Write-Host "smoke response method=$Method path=$Path status=$status"
  return "endpoint method=$Method path=$Path status=$status match=$($ExpectedText -join ',')"
}

function Invoke-WorkbenchStalledPreview {
  param(
    [ValidateSet("content-length", "chunked")]
    [string]$Transfer,
    [int]$ByteCount
  )

  Write-Host "smoke request method=Post path=/api/project/document/preview transfer=$Transfer bytes=$ByteCount stalled=true expected=413"
  $client = [System.Net.Sockets.TcpClient]::new()
  try {
    $client.NoDelay = $true
    $client.Connect($HostName, $Port)
    $stream = $client.GetStream()
    $stream.ReadTimeout = $RequestTimeoutSec * 1000
    $stream.WriteTimeout = $RequestTimeoutSec * 1000
    if ($Transfer -eq "content-length") {
      $requestText = "POST /api/project/document/preview HTTP/1.1`r`nHost: ${HostName}:$Port`r`nContent-Length: $ByteCount`r`nContent-Type: text/plain; charset=utf-8`r`nConnection: keep-alive`r`n`r`n"
      $requestBytes = [System.Text.Encoding]::ASCII.GetBytes($requestText)
      $stream.Write($requestBytes, 0, $requestBytes.Length)
      # The body is deliberately omitted. Header-only rejection must not drain it.
    } else {
      $requestText = "POST /api/project/document/preview HTTP/1.1`r`nHost: ${HostName}:$Port`r`nTransfer-Encoding: chunked`r`nContent-Type: text/plain; charset=utf-8`r`nConnection: keep-alive`r`n`r`n$($ByteCount.ToString('X'))`r`n"
      $requestBytes = [System.Text.Encoding]::ASCII.GetBytes($requestText)
      $payload = [System.Text.Encoding]::ASCII.GetBytes("x" * $ByteCount)
      $suffix = [System.Text.Encoding]::ASCII.GetBytes("`r`n")
      $stream.Write($requestBytes, 0, $requestBytes.Length)
      $stream.Write($payload, 0, $payload.Length)
      $stream.Write($suffix, 0, $suffix.Length)
      # The terminating zero-size chunk is deliberately omitted.
    }
    $stream.Flush()
    $reader = [System.IO.StreamReader]::new(
      $stream,
      [System.Text.Encoding]::ASCII,
      $false,
      4096,
      $true
    )
    try {
      $rawResponse = $reader.ReadToEnd()
    } finally {
      $reader.Dispose()
    }
  } finally {
    $client.Dispose()
  }

  $expectedCountText = '"input_byte_count":' + $ByteCount
  if ($rawResponse -notmatch '^HTTP/1\.[01] 413 ' -or $rawResponse -notmatch '(?im)^Connection:\s*close\s*$' -or $rawResponse -notlike '*"status":"too-large"*' -or $rawResponse -notlike "*$expectedCountText*") {
    throw "Stalled $Transfer preview bound mismatch: response=$rawResponse"
  }
  Write-Host "smoke response method=Post path=/api/project/document/preview transfer=$Transfer stalled=true status=413 connection_close=true eof=true"
  return "endpoint method=Post path=/api/project/document/preview transfer=$Transfer bytes=$ByteCount stalled=true status=413 bounded_read=true connection_close=true eof=true"
}

function Assert-InterfaceDiscoverySnapshot {
  param(
    [object]$Snapshot,
    [string]$Phase
  )

  if ($Snapshot.schema -ne "isoproject.workbench.npcap-interfaces.v1") {
    throw "Interface discovery $Phase schema mismatch: $($Snapshot.schema)"
  }
  if ([int]$Snapshot.sequence -le 0 -or -not [bool]$Snapshot.enumeration_attempted) {
    throw "Interface discovery $Phase sequence/enumeration mismatch"
  }
  $interfaces = @($Snapshot.interfaces)
  if ([int]$Snapshot.retained_interface_count -ne $interfaces.Count) {
    throw "Interface discovery $Phase retained count mismatch"
  }
  if ([int]$Snapshot.raw_interface_count -ne [int]$Snapshot.retained_interface_count + [int]$Snapshot.dropped_interface_count) {
    throw "Interface discovery $Phase raw count mismatch"
  }
  foreach ($flag in @(
    "server_opens_nic_now",
    "server_executes_live_io_now",
    "device_scan_performed",
    "capture_performed",
    "runtime_observation_verified",
    "live_evidence_claim"
  )) {
    if ([bool]$Snapshot.$flag) {
      throw "Interface discovery $Phase crossed boundary: $flag=true"
    }
  }
  foreach ($interface in $interfaces) {
    if ([string]$interface.name -notlike "\Device\NPF_*") {
      throw "Interface discovery $Phase returned invalid Npcap name: $($interface.name)"
    }
  }
}

function Receive-WorkbenchRunnerStream {
  param(
    [int]$AfterSequence,
    [int]$ProjectRevision,
    [int]$TimeoutMs = 5000
  )

  $client = [System.Net.WebSockets.ClientWebSocket]::new()
  $messages = [System.Collections.Generic.List[string]]::new()
  try {
    $uri = [System.Uri]::new("ws://${HostName}:$Port/api/runtime/runner/stream?after=$AfterSequence&revision=$ProjectRevision")
    Write-Host "smoke websocket phase=connect after=$AfterSequence revision=$ProjectRevision"
    $connect = $client.ConnectAsync($uri, [System.Threading.CancellationToken]::None)
    if (-not $connect.Wait($TimeoutMs)) {
      throw "Timed out connecting runner WebSocket after cursor $AfterSequence"
    }
    while ($true) {
      $buffer = [byte[]]::new(16384)
      $segment = [System.ArraySegment[byte]]::new($buffer)
      $receive = $client.ReceiveAsync($segment, [System.Threading.CancellationToken]::None)
      if (-not $receive.Wait($TimeoutMs)) {
        throw "Timed out receiving runner WebSocket after cursor $AfterSequence"
      }
      $result = $receive.Result
      if ($result.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) {
        break
      }
      if (-not $result.EndOfMessage) {
        throw "Runner WebSocket smoke buffer was too small for one message"
      }
      $messages.Add([System.Text.Encoding]::UTF8.GetString($buffer, 0, $result.Count))
    }
    Write-Host "smoke websocket phase=closed after=$AfterSequence messages=$($messages.Count)"
    return $messages.ToArray()
  } finally {
    $client.Dispose()
  }
}

try {
  Write-Host "smoke phase=ready host=$HostName port=$Port pid=$($process.Id)"
  $readyUri = "http://${HostName}:$Port/api/workbench/plan"
  $ready = $false
  for ($i = 0; $i -lt 40; $i++) {
    if ($process.HasExited) {
      throw "workbench backend exited before API smoke; see $stderr"
    }
    try {
      Invoke-WebRequest -UseBasicParsing -Method Get -Uri $readyUri -Proxy $null -TimeoutSec $RequestTimeoutSec | Out-Null
      $ready = $true
      break
    } catch {
      Start-Sleep -Milliseconds 250
    }
  }
  if (-not $ready) {
    throw "workbench backend did not become ready on $readyUri"
  }

  $lines = @("schema=isoproject.workbench-backend-api-smoke.v1 status=running host=$HostName port=$Port")

  # Browser asset checks complement Hurl with syntax and executed typed builders.
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/" -ExpectedStatus 200 -ExpectedText "IsoProject Workbench"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/workbench-contract.js" -ExpectedStatus 200 -ExpectedText @("IsoProjectWorkbenchApiContract", "IsoProjectWorkbenchApiRequests")
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/workbench.js" -ExpectedStatus 200 -ExpectedText @("method: endpoint.http_method", "endpoint.status_codes.includes(response.status)")
  $node = Get-Command node -ErrorAction SilentlyContinue
  if ($null -eq $node) {
    throw "node is required to validate served workbench JavaScript"
  }
  $contractSource = (Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/workbench-contract.js" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content
  $behaviorSource = (Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/workbench.js" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content
  [System.IO.File]::WriteAllText($servedContractJs, $contractSource, [System.Text.UTF8Encoding]::new($false))
  [System.IO.File]::WriteAllText($servedBehaviorJs, $behaviorSource, [System.Text.UTF8Encoding]::new($false))
  & $node.Source --check $servedContractJs
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench contract JavaScript failed node --check"
  }
  & $node.Source --check $servedBehaviorJs
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench behavior JavaScript failed node --check"
  }
  $typedBuilderCheck = @'
require(process.argv[2]);
const api = globalThis.IsoProjectWorkbenchApiRequests;
const contract = globalThis.IsoProjectWorkbenchApiContract;
const preview = contract.endpoints.find((endpoint) => endpoint.id === "project-preview");
if (!api || contract.endpoint_count !== 25) process.exit(2);
if (!preview || preview.http_method !== "POST" || preview.request_media_type !== "text/plain; charset=utf-8" || !preview.status_codes.includes(413)) process.exit(3);
const project = api.projectActivate(7, "digest");
const runner = api.runnerStart("iso.demo.axis", 3, 42, "nominal", 20);
const live = api.liveAction("windows-npcap", "iface", "iface", true, "out");
if (project.preview_sequence !== 7 || runner.project_revision !== 3 || live.allow_live !== true) process.exit(4);
'@
  [System.IO.File]::WriteAllText($typedBuilderScript, $typedBuilderCheck, [System.Text.UTF8Encoding]::new($false))
  & $node.Source $typedBuilderScript $servedContractJs
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench typed request builders failed runtime validation"
  }
  $lines += "browser-js contract_bundle=node-check behavior=node-check typed_builders=PASS endpoint_count=25 method_media_status=shared"

  # Npcap enumeration is host inventory only; no interface is opened.
  $interfaceUri = "http://${HostName}:$Port/api/interfaces"
  $interfacesInitial = Invoke-RestMethod -Method Get -Uri $interfaceUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesInitial -Phase "initial"
  $interfacesSecondGet = Invoke-RestMethod -Method Get -Uri $interfaceUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesSecondGet -Phase "second-get"
  if ([int]$interfacesSecondGet.sequence -ne [int]$interfacesInitial.sequence) {
    throw "GET /api/interfaces changed sequence"
  }
  $interfacesRefreshed = Invoke-RestMethod -Method Post -Uri "${interfaceUri}/refresh" -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesRefreshed -Phase "refresh"
  if ([int]$interfacesRefreshed.sequence -ne [int]$interfacesInitial.sequence + 1) {
    throw "POST /api/interfaces/refresh did not increment sequence exactly once"
  }
  $observedInterfaces = @($interfacesRefreshed.interfaces)
  $selectedInterface = if ($observedInterfaces.Count -gt 0) { [string]$observedInterfaces[0].name } else { "none" }
  $lines += "interfaces status=$($interfacesRefreshed.status) sequence=$($interfacesRefreshed.sequence) raw=$($interfacesRefreshed.raw_interface_count) retained=$($interfacesRefreshed.retained_interface_count) candidate=$selectedInterface enumeration_attempted=true server_opens_nic_now=false capture_performed=false"

  # These raw TCP cases prove the handler does not wait for request-body EOF.
  $lines += Invoke-WorkbenchStalledPreview -Transfer "content-length" -ByteCount 65537
  $lines += Invoke-WorkbenchStalledPreview -Transfer "chunked" -ByteCount 65537

  # Project revision and runner task teardown are lifecycle concerns that Hurl
  # cannot observe through a single request/response assertion.
  $projectDocumentUri = "http://${HostName}:$Port/api/project/document"
  $projectDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$projectDocument.project_revision -ne 1 -or $projectDocument.summary.project_id -ne "iso.demo.axis") {
    throw "Initial project document mismatch"
  }
  $projectPreview = Invoke-RestMethod -Method Post -Uri "${projectDocumentUri}/preview" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "text/plain; charset=utf-8" -Body $projectDocument.document_text
  if ($projectPreview.status -ne "preview-ready" -or -not $projectPreview.activation_ready) {
    throw "Ready project preview mismatch"
  }
  $activationBody = @{
    preview_sequence = [int]$projectPreview.preview_sequence
    preview_digest = [string]$projectPreview.document_digest
  } | ConvertTo-Json -Compress

  $runnerStartBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 73
    variant = "nominal"
    pace_ms = 80
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"live_evidence_claim":false') -Body $runnerStartBody -ContentType "application/json"
  $runnerDeadline = [DateTime]::UtcNow.AddSeconds(10)
  do {
    Start-Sleep -Milliseconds 100
    $runnerResource = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
    Write-Host "smoke runner phase=poll status=$($runnerResource.status) runtime_sequence=$($runnerResource.runtime_sequence) monitor_sequence=$($runnerResource.monitor_sequence)"
  } while ($runnerResource.status -in @("starting", "running") -and [DateTime]::UtcNow -lt $runnerDeadline)
  if ($runnerResource.status -ne "completed" -or -not $runnerResource.actual_runner_executed) {
    throw "Expected nominal runner completion"
  }
  if ($runnerResource.runtime_sequence -ne 2 -or $runnerResource.monitor_sequence -ne 1) {
    throw "Runner completion sequence mismatch"
  }
  if ($runnerResource.runtime_observation_verified -or $runnerResource.trace_source_verified -or $runnerResource.live_evidence_claim) {
    throw "Runner completion crossed the no-live trust boundary"
  }

  $streamAfter = [int]$runnerResource.session_first_sequence - 1
  $streamA = @(Receive-WorkbenchRunnerStream -AfterSequence $streamAfter -ProjectRevision 1)
  $streamB = @(Receive-WorkbenchRunnerStream -AfterSequence $streamAfter -ProjectRevision 1)
  if ($streamA.Count -lt 10 -or $streamA.Count -ne $streamB.Count) {
    throw "Independent runner WebSocket replay count mismatch: A=$($streamA.Count) B=$($streamB.Count)"
  }
  $eventsA = @($streamA | ForEach-Object { $_ | ConvertFrom-Json })
  $eventsB = @($streamB | ForEach-Object { $_ | ConvertFrom-Json })
  if (($eventsA.stream_sequence -join ",") -ne ($eventsB.stream_sequence -join ",")) {
    throw "Independent runner WebSocket consumers received different sequences"
  }
  if ($eventsA[-1].status -ne "completed" -or $eventsA[-1].live_evidence_claim) {
    throw "Runner WebSocket terminal event mismatch"
  }
  $lines += "websocket path=/api/runtime/runner/stream consumers=2 event_count=$($streamA.Count) terminal=completed sequence_match=true live_evidence_claim=false"

  $runnerRestartBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 75
    variant = "injected-fault"
    pace_ms = 250
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 202 -ExpectedText '"status":"accepted"' -Body $runnerRestartBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 409 -ExpectedText @('"status":"runner-active"', 'deterministic runner is active') -Body $activationBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/stop" -ExpectedStatus 202 -ExpectedText @('"status":"stopped"', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":2', '"runtime_store_reset":true', '"runner_store_reset":true') -Body $activationBody -ContentType "application/json"

  $revisionTwoDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runtimeAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contractsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/contracts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runnerAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$revisionTwoDocument.project_revision -ne 2 -or [int]$runtimeAfterReset.sequence -ne 0 -or [int]$contractsAfterReset.monitor_sequence -ne 0 -or $runnerAfterReset.status -ne "idle" -or [int]$runnerAfterReset.project_revision -ne 2) {
    throw "Project revision 2 reset mismatch"
  }
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner/stream?after=0&revision=1" -ExpectedStatus 409 -ExpectedText @('"status":"project-revision-mismatch"', '"project_revision":2')

  $incompatibleProject = $revisionTwoDocument.document_text | ConvertFrom-Json
  $incompatibleProject.id = "iso.imported.axis"
  $incompatibleProject.tasks[0].id = "slow-cycle"
  foreach ($application in @($incompatibleProject.applications)) {
    $application.task_ids = @($application.task_ids | ForEach-Object { if ($_ -eq "fast-cycle") { "slow-cycle" } else { $_ } })
  }
  $incompatibleText = $incompatibleProject | ConvertTo-Json -Depth 20 -Compress
  $incompatiblePreview = Invoke-RestMethod -Method Post -Uri "${projectDocumentUri}/preview" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "text/plain; charset=utf-8" -Body $incompatibleText
  if ($incompatiblePreview.status -ne "preview-ready" -or $incompatiblePreview.summary.deterministic_runner_compatible) {
    throw "Incompatible project preview mismatch"
  }
  $incompatibleActivationBody = @{
    preview_sequence = [int]$incompatiblePreview.preview_sequence
    preview_digest = [string]$incompatiblePreview.document_digest
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":3') -Body $incompatibleActivationBody -ContentType "application/json"

  $projectTree = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/tree" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $tasks = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/tasks" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runtime = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contracts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/contracts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runner = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($projectTree.project_id -ne "iso.imported.axis" -or $tasks.project_id -ne "iso.imported.axis" -or $runtime.project_id -ne "iso.imported.axis" -or $contracts.project_id -ne "iso.imported.axis" -or $runner.project_id -ne "iso.imported.axis" -or [int]$runner.project_revision -ne 3 -or $runner.compatible_project) {
    throw "Project revision 3 dependent-store reset mismatch"
  }
  $incompatibleRunnerBody = @{
    project_id = "iso.imported.axis"
    project_revision = 3
    seed = 77
    variant = "nominal"
    pace_ms = 20
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'deterministic runner requires exactly the fast-cycle task') -Body $incompatibleRunnerBody -ContentType "application/json"
  $lines += "project-lifecycle revisions=1,2,3 project_ids=iso.demo.axis,iso.imported.axis runner_active_activation=409 stores_reset=true incompatible_runner=422 live_evidence_claim=false"
} finally {
  Write-Host "smoke phase=cleanup host=$HostName port=$Port pid=$($process.Id)"
  Stop-WorkbenchServer -RootProcess $process -Address $HostName -Port $Port
}

$lines += "schema=isoproject.workbench-backend-api-smoke.v1 status=PASS host=$HostName port=$Port server_stopped=true"
$lines | Set-Content -LiteralPath $summary -Encoding UTF8
$lines
