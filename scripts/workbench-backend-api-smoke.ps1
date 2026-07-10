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
    [string[]]$ExpectedText,
    [string]$Body = "",
    [string]$ContentType = ""
  )

  $uri = "http://${HostName}:$Port$Path"
  Write-Host "smoke request method=$Method path=$Path expected=$ExpectedStatus"
  $response = $null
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
    if ($_.Exception.Response -eq $null) {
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

function Invoke-WorkbenchChunkedPreview {
  param(
    [int]$ByteCount
  )

  $uri = "http://${HostName}:$Port/api/project/document/preview"
  Write-Host "smoke request method=Post path=/api/project/document/preview transfer=chunked bytes=$ByteCount expected=413"
  $request = [System.Net.HttpWebRequest]::Create($uri)
  $request.Method = "POST"
  $request.ContentType = "text/plain; charset=utf-8"
  $request.SendChunked = $true
  $request.AllowWriteStreamBuffering = $false
  $request.Proxy = $null
  $request.Timeout = $RequestTimeoutSec * 1000
  $request.ReadWriteTimeout = $RequestTimeoutSec * 1000
  $chunk = [System.Text.Encoding]::ASCII.GetBytes("x" * 4096)
  $stream = $request.GetRequestStream()
  try {
    $remaining = $ByteCount
    while ($remaining -gt 0) {
      $count = [Math]::Min($remaining, $chunk.Length)
      $stream.Write($chunk, 0, $count)
      $remaining -= $count
    }
  } finally {
    $stream.Dispose()
  }
  $response = $null
  try {
    $response = $request.GetResponse()
  } catch [System.Net.WebException] {
    $response = $_.Exception.Response
    if ($response -eq $null) {
      throw
    }
  }
  try {
    $status = [int]$response.StatusCode
    $reader = [System.IO.StreamReader]::new($response.GetResponseStream())
    try {
      $content = $reader.ReadToEnd()
    } finally {
      $reader.Dispose()
    }
  } finally {
    $response.Dispose()
  }
  if ($status -ne 413 -or $content -notlike '*"status":"too-large"*' -or $content -notlike '*"input_byte_count":65537*') {
    throw "Chunked preview bound mismatch: status=$status body=$content"
  }
  Write-Host "smoke response method=Post path=/api/project/document/preview transfer=chunked status=413"
  return "endpoint method=Post path=/api/project/document/preview transfer=chunked bytes=$ByteCount status=413 bounded_read=true"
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
  if ([int]$Snapshot.dropped_interface_count -ne [int]$Snapshot.invalid_interface_count + [int]$Snapshot.duplicate_interface_count + [int]$Snapshot.truncated_interface_count) {
    throw "Interface discovery $Phase dropped count mismatch"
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
  if ($Snapshot.status -eq "available" -and $interfaces.Count -eq 0) {
    throw "Interface discovery $Phase reported available without candidates"
  }
  if ($Snapshot.status -ne "available" -and $interfaces.Count -ne 0) {
    throw "Interface discovery $Phase retained candidates in status $($Snapshot.status)"
  }
}

function Receive-WorkbenchRunnerStream {
  param(
    [int]$AfterSequence,
    [int]$ProjectRevision = 1,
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
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/interfaces" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.npcap-interfaces.v1"', '"server_opens_nic_now":false', '"capture_performed":false')
  $interfaceUri = "http://${HostName}:$Port/api/interfaces"
  Write-Host "smoke interfaces phase=get-initial"
  $interfacesInitial = Invoke-RestMethod -Method Get -Uri $interfaceUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesInitial -Phase "initial"
  $interfacesSecondGet = Invoke-RestMethod -Method Get -Uri $interfaceUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesSecondGet -Phase "second-get"
  if ([int]$interfacesSecondGet.sequence -ne [int]$interfacesInitial.sequence) {
    throw "GET /api/interfaces changed sequence from $($interfacesInitial.sequence) to $($interfacesSecondGet.sequence)"
  }
  Write-Host "smoke interfaces phase=refresh previous_sequence=$($interfacesInitial.sequence)"
  $interfacesRefreshed = Invoke-RestMethod -Method Post -Uri "${interfaceUri}/refresh" -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesRefreshed -Phase "refresh"
  if ([int]$interfacesRefreshed.sequence -ne [int]$interfacesInitial.sequence + 1) {
    throw "POST /api/interfaces/refresh did not increment sequence exactly once"
  }
  $interfacesCurrent = Invoke-RestMethod -Method Get -Uri $interfaceUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  Assert-InterfaceDiscoverySnapshot -Snapshot $interfacesCurrent -Phase "current"
  if ([int]$interfacesCurrent.sequence -ne [int]$interfacesRefreshed.sequence) {
    throw "GET /api/interfaces did not preserve refreshed sequence"
  }
  $observedInterfaces = @($interfacesCurrent.interfaces)
  $selectedInterface = if ($observedInterfaces.Count -gt 0) { [string]$observedInterfaces[0].name } else { "\Device\NPF_{E5C5_SMOKE_UNOBSERVED}" }
  $selectedInterfaceObserved = $observedInterfaces.Count -gt 0
  $interfaceSelectionSummary = if ($selectedInterfaceObserved) { "candidate=$selectedInterface" } else { "candidate=none action_fixture=$selectedInterface" }
  $lines += "interfaces status=$($interfacesCurrent.status) sequence=$($interfacesCurrent.sequence) raw=$($interfacesCurrent.raw_interface_count) retained=$($interfacesCurrent.retained_interface_count) $interfaceSelectionSummary enumeration_attempted=true server_opens_nic_now=false capture_performed=false"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/project/tree" -ExpectedStatus 200 -ExpectedText "isoproject.workbench.project-tree.v1"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/tasks" -ExpectedStatus 200 -ExpectedText '"runtime_status":"not-observed"'
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.runtime-resources.v1"', '"sequence":0', '"runtime_observation_verified":false', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/snapshot" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.runtime-snapshot.v1"', '"sequence":0', '"not_observed_count":1', '"runtime_observation_verified":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/diagnostics" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.runtime-diagnostics.v1"', '"event_count":0', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/evidence" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.runtime-evidence.v1"', '"artifact_count":0', '"verified_count":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/contracts" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.contract-monitor.v1"', '"status":"not-observed"', '"object_count":4', '"binding_count":5', '"trace_source_verified":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.runner.v1"', '"status":"idle"', '"actual_runner_executed":false', '"runtime_observation_verified":false', '"trace_source_verified":false', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/project/document" -ExpectedStatus 200 -ExpectedText @('"schema":"isoproject.workbench.project-document.v1"', '"project_revision":1', '"lint_status":"pass"', '"server_opens_nic_now":false')
  $projectDocumentUri = "http://${HostName}:$Port/api/project/document"
  $projectDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($projectDocument.summary.project_id -ne "iso.demo.axis" -or -not $projectDocument.summary.deterministic_runner_compatible) {
    throw "Initial project document summary mismatch"
  }
  $lintInvalidProject = $projectDocument.document_text | ConvertFrom-Json
  $lintInvalidProject.tasks[0].runtime_profile_id = "missing-profile"
  $lintInvalidText = $lintInvalidProject | ConvertTo-Json -Depth 20 -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/preview" -ExpectedStatus 400 -ExpectedText @('"status":"parse-error"', '"activation_ready":false') -Body "{" -ContentType "text/plain; charset=utf-8"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/preview" -ExpectedStatus 422 -ExpectedText @('"status":"lint-invalid"', '"activation_ready":false', 'unknown-runtime-profile') -Body $lintInvalidText -ContentType "text/plain; charset=utf-8"
  $oversizedProjectText = "x" * 65537
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/preview" -ExpectedStatus 413 -ExpectedText @('"status":"too-large"', 'document-too-large', '"input_byte_count":65537') -Body $oversizedProjectText -ContentType "text/plain; charset=utf-8"
  $lines += Invoke-WorkbenchChunkedPreview -ByteCount 65537
  Write-Host "smoke project-document phase=preview-ready"
  $projectPreview = Invoke-RestMethod -Method Post -Uri "${projectDocumentUri}/preview" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "text/plain; charset=utf-8" -Body $projectDocument.document_text
  if ($projectPreview.status -ne "preview-ready" -or -not $projectPreview.activation_ready -or [int]$projectPreview.base_project_revision -ne 1) {
    throw "Ready project preview mismatch"
  }
  $activationBody = @{
    preview_sequence = [int]$projectPreview.preview_sequence
    preview_digest = [string]$projectPreview.document_digest
  } | ConvertTo-Json -Compress
  $mismatchedActivationBody = @{
    preview_sequence = [int]$projectPreview.preview_sequence
    preview_digest = "wrong-digest"
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 400 -ExpectedText @('"status":"invalid-json"', '"project_revision":1') -Body "{" -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 409 -ExpectedText @('"status":"stale-preview"', 'latest preview') -Body $mismatchedActivationBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner/stream?after=0&revision=0" -ExpectedStatus 409 -ExpectedText @('"status":"project-revision-mismatch"', '"project_revision":1')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/workbench/live-route" -ExpectedStatus 403 -ExpectedText "status=refused"

  $runtimeInvalidSourceBody = @{
    project_id = "iso.demo.axis"
    source_id = "api-smoke-runner"
    source_kind = "simulation"
    source_session_id = "api-smoke-session"
    source_status = "connected"
    sequence = 1
    observed_at_ns = "1000000"
    tasks = @(
      @{
        task_id = "fast-cycle"
        status = "not-observed"
        cycle_count = 0
        last_period_ns = $null
        max_jitter_ns = $null
        deadline_miss_count = 0
        observation_age_ns = $null
        error_message = ""
      }
    )
    diagnostics = @()
    artifacts = @()
  } | ConvertTo-Json -Depth 8 -Compress
  $runtimeReadyBody = @{
    project_id = "iso.demo.axis"
    source_id = "api-smoke-runner"
    source_kind = "simulation"
    source_session_id = "api-smoke-session"
    source_status = "connected"
    sequence = 1
    observed_at_ns = "1000000"
    tasks = @(
      @{
        task_id = "fast-cycle"
        status = "running"
        cycle_count = 64
        last_period_ns = "1000000"
        max_jitter_ns = "900"
        deadline_miss_count = 1
        observation_age_ns = "2500"
        error_message = ""
      }
    )
    diagnostics = @(
      @{
        id = "api-smoke-diag"
        severity = "warning"
        code = "deadline-near"
        task_id = "fast-cycle"
        message = "runner reports reduced deadline margin"
        observed_at_ns = "999000"
      }
    )
    artifacts = @(
      @{
        id = "api-smoke-trace"
        kind = "trace"
        status = "reported"
        route = "_build/runtime/api-smoke-trace.json"
        sha256 = ""
        blocker_id = ""
      },
      @{
        id = "api-smoke-pcap"
        kind = "pcap"
        status = "blocked"
        route = ""
        sha256 = ""
        blocker_id = "E5V-WORKBENCH-LIVE-EVIDENCE"
      }
    )
  } | ConvertTo-Json -Depth 8 -Compress

  $contractEvent = {
    param(
      [int]$EventId,
      [string]$Label,
      [string]$Direction,
      [string]$NodeId = "controller",
      [string]$VtimeNs = "0",
      [string]$RawNs = "0",
      [Nullable[int]]$PayloadDigest = $null,
      [Nullable[int]]$ParentId = $null
    )
    @{
      event_id = $EventId
      parent_id = $ParentId
      vtime_ns = $VtimeNs
      clock_domain = "sim"
      raw_ns = $RawNs
      node_id = $NodeId
      medium_id = "trace"
      channel_id = $null
      direction = $Direction
      payload_digest = $PayloadDigest
      rng_step = $EventId
      seed = 42
      backend = "sim-native"
      label = $Label
    }
  }
  $contractReadyRequest = @{
    project_id = "iso.demo.axis"
    asset_id = "axis-object-contracts"
    source_id = "api-smoke-runner"
    source_session_id = "api-smoke-session"
    runtime_sequence = 1
    monitor_sequence = 1
    observed_at_ns = "1000000"
    events = @(
      & $contractEvent 1 "axis.lifecycle.enable" "tx"
      & $contractEvent 2 "axis.statusword.ack" "rx" "controller" "100" "100" 10 1
      & $contractEvent 3 "axis.target_position.command" "tx" "controller" "200" "200" 123 2
      & $contractEvent 4 "axis.actual_position.signal" "rx" "controller" "300" "300" 120 3
    )
    timeout_actions = @()
  } | ConvertTo-Json -Depth 10 -Compress
  $contractViolationRequest = @{
    project_id = "iso.demo.axis"
    asset_id = "axis-object-contracts"
    source_id = "api-smoke-runner"
    source_session_id = "api-smoke-session"
    runtime_sequence = 1
    monitor_sequence = 2
    observed_at_ns = "2000000"
    events = @(
      & $contractEvent 9 "axis.target_position.command" "tx" "remote" "0" "2000001" 1000001
    )
    timeout_actions = @(
      @{
        object_id = "axis.target_position"
        trigger_event_id = 9
        action = "hold_last"
      }
    )
  } | ConvertTo-Json -Depth 10 -Compress

  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/contracts/observations" -ExpectedStatus 400 -ExpectedText @('"status":"invalid-json"', '"trace_source_verified":false') -Body "{" -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/contracts/observations" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'runtime snapshot has not been observed') -Body $contractReadyRequest -ContentType "application/json"

  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/observations" -ExpectedStatus 400 -ExpectedText @('"status":"invalid-json"', '"runtime_observation_verified":false') -Body "{" -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/observations" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'connected-source-has-not-observed-task') -Body $runtimeInvalidSourceBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/observations" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"current_sequence":1', '"runner_reported":true', '"live_evidence_claim":false') -Body $runtimeReadyBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime" -ExpectedStatus 200 -ExpectedText @('"sequence":1', '"running_count":1', '"event_count":1', '"artifact_count":2', '"verified_count":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/snapshot" -ExpectedStatus 200 -ExpectedText @('"sequence":1', '"running_count":1', '"cycle_count":64', '"runtime_observation_verified":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/diagnostics" -ExpectedStatus 200 -ExpectedText @('"event_count":1', '"code":"deadline-near"', '"verified":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/evidence" -ExpectedStatus 200 -ExpectedText @('"artifact_count":2', '"reported_count":1', '"blocked_count":1', '"verified_count":0')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/contracts/observations" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"current_monitor_sequence":1', '"evaluation_performed":true', '"trace_source_verified":false') -Body $contractReadyRequest -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/contracts" -ExpectedStatus 200 -ExpectedText @('"status":"pass"', '"monitor_sequence":1', '"covered_object_count":4', '"violation_count":0', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/contracts/observations" -ExpectedStatus 409 -ExpectedText @('"status":"stale-sequence"', '"current_monitor_sequence":1') -Body $contractReadyRequest -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/contracts/observations" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"current_monitor_sequence":2', '"evaluation_performed":true') -Body $contractViolationRequest -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/contracts" -ExpectedStatus 200 -ExpectedText @('"status":"fail"', '"monitor_sequence":2', '"violation_count":4', '"timeout_action_matched_count":1', '"trace_source_verified":false')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/observations" -ExpectedStatus 409 -ExpectedText @('"status":"stale-sequence"', '"current_sequence":1') -Body $runtimeReadyBody -ContentType "application/json"

  $invalidBody = "{"
  $noLiveBody = @{
    adapter = "windows-npcap"
    interface_name = ""
    confirm_interface_name = ""
    allow_live = $false
    artifact_dir = "_build/isoproject-workbench"
  } | ConvertTo-Json -Compress
  $missingInterfaceBody = @{
    adapter = "windows-npcap"
    interface_name = ""
    confirm_interface_name = ""
    allow_live = $true
    artifact_dir = "_build/isoproject-workbench"
  } | ConvertTo-Json -Compress
  $mismatchBody = @{
    adapter = "windows-npcap"
    interface_name = "\Device\NPF_{E5C2_SMOKE}"
    confirm_interface_name = "\Device\NPF_{WRONG}"
    allow_live = $true
    artifact_dir = "_build/isoproject-workbench"
  } | ConvertTo-Json -Compress
  $readyBody = @{
    adapter = "windows-npcap"
    interface_name = $selectedInterface
    confirm_interface_name = $selectedInterface
    allow_live = $true
    artifact_dir = "_build/isoproject-workbench"
  } | ConvertTo-Json -Compress

  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/provider/profinet/scan" -ExpectedStatus 400 -ExpectedText '"status":"invalid-json"' -Body $invalidBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/provider/profinet/scan" -ExpectedStatus 403 -ExpectedText @('"status":"refused"', '"server_opens_nic_now":false') -Body $noLiveBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/live" -ExpectedStatus 422 -ExpectedText @('"status":"blocked"', '"gate_status":"blocked-missing-interface"') -Body $missingInterfaceBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/diagnostics/capture" -ExpectedStatus 422 -ExpectedText @('"status":"blocked"', '"gate_status":"blocked-interface-confirmation"') -Body $mismatchBody -ContentType "application/json"
  foreach ($path in @(
    "/api/provider/profinet/scan",
    "/api/provider/moonecat/scan",
    "/api/commissioning/live",
    "/api/diagnostics/capture"
  )) {
    $expectedObserved = if ($selectedInterfaceObserved) { '"interfaces_observed":true' } else { '"interfaces_observed":false' }
    $lines += Invoke-WorkbenchEndpoint -Method Post -Path $path -ExpectedStatus 202 -ExpectedText @('"status":"handoff-ready"', '"command_handoff_ready":true', $expectedObserved, '"server_opens_nic_now":false', '"live_evidence_claim":false') -Body $readyBody -ContentType "application/json"
  }

  $runtimeDisconnectBody = @{
    project_id = "iso.demo.axis"
    source_id = "api-smoke-runner"
    source_kind = "simulation"
    source_session_id = "api-smoke-session"
    source_status = "disconnected"
    sequence = 2
    observed_at_ns = "3000000"
    tasks = @(
      @{
        task_id = "fast-cycle"
        status = "not-observed"
        cycle_count = 0
        last_period_ns = $null
        max_jitter_ns = $null
        deadline_miss_count = 0
        observation_age_ns = $null
        error_message = ""
      }
    )
    diagnostics = @()
    artifacts = @()
  } | ConvertTo-Json -Depth 8 -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/observations" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"current_sequence":2') -Body $runtimeDisconnectBody -ContentType "application/json"

  $runnerInvalidBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = -1
    variant = "unknown"
    pace_ms = 0
  } | ConvertTo-Json -Compress
  $runnerStartBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 73
    variant = "nominal"
    pace_ms = 80
  } | ConvertTo-Json -Compress
  $runnerConflictBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 74
    variant = "stale-command"
    pace_ms = 80
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 400 -ExpectedText @('"status":"invalid-json"', '"live_evidence_claim":false') -Body "{" -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'seed must be non-negative', 'variant is not supported', 'pace_ms must be in 1..1000') -Body $runnerInvalidBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"actual_runner_executed":false', '"runtime_observation_verified":false', '"trace_source_verified":false') -Body $runnerStartBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 409 -ExpectedText @('"status":"session-conflict"', 'runner session is already starting or running') -Body $runnerConflictBody -ContentType "application/json"

  $runnerResource = $null
  $runnerDeadline = [DateTime]::UtcNow.AddSeconds(10)
  do {
    Start-Sleep -Milliseconds 100
    $runnerResource = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
    Write-Host "smoke runner phase=poll status=$($runnerResource.status) runtime_sequence=$($runnerResource.runtime_sequence) monitor_sequence=$($runnerResource.monitor_sequence)"
  } while ($runnerResource.status -in @("starting", "running") -and [DateTime]::UtcNow -lt $runnerDeadline)
  if ($runnerResource.status -ne "completed") {
    throw "Expected nominal runner to complete, got $($runnerResource.status): $($runnerResource.scenario_failure_reason)"
  }
  if (-not $runnerResource.actual_runner_executed -or $runnerResource.scenario_conformance_status -ne "pass" -or $runnerResource.project_contract_status -ne "pass") {
    throw "Runner completion did not preserve actual/scenario/project verdicts"
  }
  if ($runnerResource.runtime_sequence -ne 4 -or $runnerResource.monitor_sequence -ne 3) {
    throw "Runner completion sequence mismatch: runtime=$($runnerResource.runtime_sequence) monitor=$($runnerResource.monitor_sequence)"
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
    throw "Independent runner WebSocket consumers received different stream sequences"
  }
  if ($eventsA[-1].status -ne "completed" -or $eventsA[-1].live_evidence_claim) {
    throw "Runner WebSocket terminal event or trust boundary mismatch"
  }
  $lines += "websocket path=/api/runtime/runner/stream consumers=2 event_count=$($streamA.Count) terminal=completed sequence_match=true live_evidence_claim=false"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/stop" -ExpectedStatus 200 -ExpectedText @('"status":"not-running"', 'runner session is not active')

  $runnerRestartBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 75
    variant = "injected-fault"
    pace_ms = 250
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"session_sequence":2') -Body $runnerRestartBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 409 -ExpectedText @('"status":"runner-active"', 'deterministic runner is active') -Body $activationBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/stop" -ExpectedStatus 202 -ExpectedText @('"status":"stopped"', '"session_sequence":2', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner" -ExpectedStatus 200 -ExpectedText @('"status":"stopped"', '"session_sequence":2', '"live_evidence_claim":false')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":2', '"runtime_store_reset":true', '"runner_store_reset":true') -Body $activationBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime" -ExpectedStatus 200 -ExpectedText @('"sequence":0', '"not_observed_count":1', '"artifact_count":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/contracts" -ExpectedStatus 200 -ExpectedText @('"status":"not-observed"', '"monitor_sequence":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner" -ExpectedStatus 200 -ExpectedText @('"status":"idle"', '"project_revision":2', '"session_sequence":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner/stream?after=0&revision=1" -ExpectedStatus 409 -ExpectedText @('"status":"project-revision-mismatch"', '"project_revision":2')
  $staleRevisionRunnerBody = @{
    project_id = "iso.demo.axis"
    project_revision = 1
    seed = 76
    variant = "nominal"
    pace_ms = 20
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'project_revision does not match') -Body $staleRevisionRunnerBody -ContentType "application/json"

  $revisionTwoDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  $incompatibleProject = $revisionTwoDocument.document_text | ConvertFrom-Json
  $incompatibleProject.id = "iso.imported.axis"
  $incompatibleProject.tasks[0].id = "slow-cycle"
  foreach ($application in @($incompatibleProject.applications)) {
    $application.task_ids = @($application.task_ids | ForEach-Object { if ($_ -eq "fast-cycle") { "slow-cycle" } else { $_ } })
  }
  $incompatibleText = $incompatibleProject | ConvertTo-Json -Depth 20 -Compress
  $incompatiblePreview = Invoke-RestMethod -Method Post -Uri "${projectDocumentUri}/preview" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "text/plain; charset=utf-8" -Body $incompatibleText
  if ($incompatiblePreview.status -ne "preview-ready" -or $incompatiblePreview.summary.deterministic_runner_compatible) {
    throw "Incompatible project preview did not expose runner compatibility"
  }
  $incompatibleActivationBody = @{
    preview_sequence = [int]$incompatiblePreview.preview_sequence
    preview_digest = [string]$incompatiblePreview.document_digest
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":3') -Body $incompatibleActivationBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/project/tree" -ExpectedStatus 200 -ExpectedText @('"project_id":"iso.imported.axis"', '"status":"ok"')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/tasks" -ExpectedStatus 200 -ExpectedText @('"project_id":"iso.imported.axis"', '"id":"slow-cycle"')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime" -ExpectedStatus 200 -ExpectedText @('"project_id":"iso.imported.axis"', '"sequence":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/contracts" -ExpectedStatus 200 -ExpectedText @('"project_id":"iso.imported.axis"', '"monitor_sequence":0')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner" -ExpectedStatus 200 -ExpectedText @('"project_id":"iso.imported.axis"', '"project_revision":3', '"compatible_project":false', '"status":"idle"')
  $incompatibleRunnerBody = @{
    project_id = "iso.imported.axis"
    project_revision = 3
    seed = 77
    variant = "nominal"
    pace_ms = 20
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'deterministic runner requires exactly the fast-cycle task') -Body $incompatibleRunnerBody -ContentType "application/json"
  $lines += "project-document revisions=1,2,3 project_ids=iso.demo.axis,iso.imported.axis preview_parse=400 preview_lint=422 preview_size=413 stale=409 runner_conflict=409 stores_reset=true incompatible_runner=422 live_evidence_claim=false"
} finally {
  Write-Host "smoke phase=cleanup host=$HostName port=$Port pid=$($process.Id)"
  Stop-WorkbenchServer -RootProcess $process -Address $HostName -Port $Port
}

$lines += "schema=isoproject.workbench-backend-api-smoke.v1 status=PASS host=$HostName port=$Port server_stopped=true"
$lines | Set-Content -LiteralPath $summary -Encoding UTF8
$lines
