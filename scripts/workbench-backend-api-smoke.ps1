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
$servedFrontendJs = Join-Path $resolvedOutDir "frontend.js"
$typedBuilderScript = Join-Path $resolvedOutDir "typed-builder-check.js"
$typedStreamScript = Join-Path $resolvedOutDir "typed-stream-check.js"
$typedStreamFrames = Join-Path $resolvedOutDir "typed-stream-frames.json"
foreach ($path in @($stdout, $stderr, $summary, $servedFrontendJs, $typedBuilderScript, $typedStreamScript, $typedStreamFrames)) {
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

$backendExe = Join-Path $root "_build\native\debug\build\mokomoking2501\isoproject\workbench_backend\workbench_backend.exe"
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

function Invoke-WorkbenchStalledBoundedRequest {
  param(
    [ValidateSet("content-length", "chunked")]
    [string]$Transfer,
    [int]$ByteCount,
    [string]$Path,
    [string]$ContentType,
    [string[]]$ExpectedText
  )

  Write-Host "smoke request method=Post path=$Path transfer=$Transfer bytes=$ByteCount stalled=true expected=413"
  $client = [System.Net.Sockets.TcpClient]::new()
  try {
    $client.NoDelay = $true
    $client.Connect($HostName, $Port)
    $stream = $client.GetStream()
    $stream.ReadTimeout = $RequestTimeoutSec * 1000
    $stream.WriteTimeout = $RequestTimeoutSec * 1000
    if ($Transfer -eq "content-length") {
      $requestText = "POST $Path HTTP/1.1`r`nHost: ${HostName}:$Port`r`nContent-Length: $ByteCount`r`nContent-Type: $ContentType`r`nConnection: keep-alive`r`n`r`n"
      $requestBytes = [System.Text.Encoding]::ASCII.GetBytes($requestText)
      $stream.Write($requestBytes, 0, $requestBytes.Length)
      # The body is deliberately omitted. Header-only rejection must not drain it.
    } else {
      $requestText = "POST $Path HTTP/1.1`r`nHost: ${HostName}:$Port`r`nTransfer-Encoding: chunked`r`nContent-Type: $ContentType`r`nConnection: keep-alive`r`n`r`n$($ByteCount.ToString('X'))`r`n"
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

  if ($rawResponse -notmatch '^HTTP/1\.[01] 413 ' -or $rawResponse -notmatch '(?im)^Connection:\s*close\s*$') {
    throw "Stalled $Transfer bound mismatch for ${Path}: response=$rawResponse"
  }
  foreach ($text in $ExpectedText) {
    if ($rawResponse -notlike "*$text*") {
      throw "Stalled $Transfer bound response for $Path did not contain '$text'"
    }
  }
  Write-Host "smoke response method=Post path=$Path transfer=$Transfer stalled=true status=413 connection_close=true eof=true"
  return "endpoint method=Post path=$Path transfer=$Transfer bytes=$ByteCount stalled=true status=413 bounded_read=true connection_close=true eof=true"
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
      $messageStream = [System.IO.MemoryStream]::new()
      $closed = $false
      try {
        do {
          $buffer = [byte[]]::new(16384)
          $segment = [System.ArraySegment[byte]]::new($buffer)
          $receive = $client.ReceiveAsync($segment, [System.Threading.CancellationToken]::None)
          if (-not $receive.Wait($TimeoutMs)) {
            throw "Timed out receiving runner WebSocket after cursor $AfterSequence"
          }
          $result = $receive.Result
          if ($result.MessageType -eq [System.Net.WebSockets.WebSocketMessageType]::Close) {
            $closed = $true
            break
          }
          $messageStream.Write($buffer, 0, $result.Count)
          if ($messageStream.Length -gt 1048576) {
            throw "Runner WebSocket smoke message exceeded the 1 MiB inspection bound"
          }
        } while (-not $result.EndOfMessage)
        if (-not $closed) {
          $messages.Add(
            [System.Text.Encoding]::UTF8.GetString($messageStream.ToArray())
          )
        }
      } finally {
        $messageStream.Dispose()
      }
      if ($closed) {
        break
      }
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
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/" -ExpectedStatus 200 -ExpectedText @("IsoProject Workbench", 'id="workbench-root"', 'src="/frontend.js"')
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/workbench-contract.js" -ExpectedStatus 404 -ExpectedText "status=not-found"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/frontend.js" -ExpectedStatus 200 -ExpectedText @("IsoProjectWorkbenchApiContract", "IsoProjectWorkbenchApiRequests", "IsoProjectWorkbenchApiResponses", "method: endpoint.http_method", "endpoint.status_codes.includes(response.status)", "typed response rejected", "decodeRunnerFrame")
  $node = Get-Command node -ErrorAction SilentlyContinue
  if ($null -eq $node) {
    throw "node is required to validate served workbench JavaScript"
  }
  $frontendResponse = Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/frontend.js" -Headers @{ "Accept-Encoding" = "gzip" } -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($frontendResponse.Headers["Content-Encoding"] -ne "gzip" -or $frontendResponse.Headers["Vary"] -notcontains "Accept-Encoding" -or $frontendResponse.Headers["Cache-Control"] -ne "no-cache") {
    throw "Served workbench frontend gzip/cache/Vary headers mismatch"
  }
  $frontendSource = $frontendResponse.Content
  if ($frontendSource.IndexOf("/workbench-contract.js", [System.StringComparison]::Ordinal) -ge 0 -or $frontendSource.IndexOf("/workbench.js", [System.StringComparison]::Ordinal) -ge 0) {
    throw "Served workbench frontend still contains obsolete script routes"
  }
  [System.IO.File]::WriteAllText($servedFrontendJs, $frontendSource, [System.Text.UTF8Encoding]::new($false))
  & $node.Source --check $servedFrontendJs
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench frontend JavaScript failed node --check"
  }
  $typedBuilderCheck = @'
require(process.argv[2]);
const api = globalThis.IsoProjectWorkbenchApiRequests;
const responses = globalThis.IsoProjectWorkbenchApiResponses;
const contract = globalThis.IsoProjectWorkbenchApiContract;
const guards = globalThis.IsoProjectWorkbenchOperationGuards;
const baseUrl = process.argv[3];
const preview = contract.endpoints.find((endpoint) => endpoint.id === "project-preview");
const artifactImport = contract.endpoints.find((endpoint) => endpoint.id === "project-artifact-import");
const reportGenerate = contract.endpoints.find((endpoint) => endpoint.id === "commissioning-report-generate");
const artifactGenerate = contract.endpoints.find((endpoint) => endpoint.id === "commissioning-artifact-generate");
const projectLibraries = contract.endpoints.find((endpoint) => endpoint.id === "project-libraries");
const projectRunPlans = contract.endpoints.find((endpoint) => endpoint.id === "project-run-plans");
const projectValidation = contract.endpoints.find((endpoint) => endpoint.id === "project-validation");
const projectCapabilities = contract.endpoints.find((endpoint) => endpoint.id === "project-capabilities");
const projectContractRequirements = contract.endpoints.find((endpoint) => endpoint.id === "project-contract-requirements");
const projectProtocolSessions = contract.endpoints.find((endpoint) => endpoint.id === "project-protocol-sessions");
if (!api || !responses || typeof responses.decode !== "function" || !guards || contract.endpoint_count !== 40) process.exit(2);
const manifestText = JSON.stringify(contract);
const acceptedManifest = responses.decode("workbench-contract", 200, manifestText);
if (!acceptedManifest.accepted || !acceptedManifest.state_write_allowed || JSON.parse(acceptedManifest.canonical_json).endpoint_count !== 40) process.exit(20);
if (responses.decode("workbench-contract", 201, manifestText).accepted) process.exit(21);
if (responses.decode("workbench-contract", 200, "{}").accepted) process.exit(22);
if (responses.decode("workbench-contract", 200, JSON.stringify({ ...contract, server_opens_nic_now: true })).accepted) process.exit(23);
if (!preview || preview.http_method !== "POST" || preview.request_media_type !== "text/plain; charset=utf-8" || !preview.status_codes.includes(413)) process.exit(3);
if (!artifactImport || artifactImport.http_method !== "POST" || artifactImport.request_media_type !== "application/json" || !artifactImport.status_codes.includes(200) || !artifactImport.status_codes.includes(409)) process.exit(18);
if (!reportGenerate || !reportGenerate.status_codes.includes(201)) process.exit(4);
if (!artifactGenerate || !artifactGenerate.status_codes.includes(201) || !artifactGenerate.status_codes.includes(413)) process.exit(5);
if (!projectLibraries || projectLibraries.http_method !== "GET" || projectLibraries.path !== "/api/project/libraries" || !projectLibraries.status_codes.includes(200)) process.exit(24);
if (!projectRunPlans || projectRunPlans.http_method !== "GET" || projectRunPlans.path !== "/api/project/run-plans" || !projectRunPlans.status_codes.includes(200)) process.exit(25);
if (!projectValidation || projectValidation.http_method !== "GET" || projectValidation.path !== "/api/project/validation" || !projectValidation.status_codes.includes(200)) process.exit(26);
if (!projectCapabilities || projectCapabilities.http_method !== "GET" || projectCapabilities.path !== "/api/project/capabilities" || !projectCapabilities.status_codes.includes(200)) process.exit(27);
if (!projectContractRequirements || projectContractRequirements.http_method !== "GET" || projectContractRequirements.path !== "/api/project/contract-requirements" || !projectContractRequirements.status_codes.includes(200)) process.exit(28);
if (!projectProtocolSessions || projectProtocolSessions.http_method !== "GET" || projectProtocolSessions.path !== "/api/project/protocol-sessions" || !projectProtocolSessions.status_codes.includes(200)) process.exit(29);
const project = api.projectActivate(7, "digest");
const runner = api.runnerStart("iso.demo.axis", 3, 42, "nominal", 20);
const live = api.liveAction("windows-npcap", "iface", "iface", true, "out");
const report = api.commissioningReportGenerate("iso.demo.axis", 3, "session-3");
const artifact = api.offlineArtifactBundleGenerate("iso.demo.axis", 3, 2, "session-3", "report-digest-2");
if (project.preview_sequence !== 7 || runner.project_revision !== 3 || live.allow_live !== true || report.source_session_id !== "session-3" || artifact.report_digest !== "report-digest-2") process.exit(6);
if (!guards.epochCurrent(3, 3) || guards.epochCurrent(4, 3)) process.exit(7);
const expectedReport = { project_revision: 3, report_sequence: 1, runner_session_id: "session-3", report_digest: "digest-3" };
if (!guards.reportCurrent(3, 3, { ...expectedReport }, expectedReport)) process.exit(8);
if (guards.reportCurrent(4, 3, { ...expectedReport }, expectedReport)) process.exit(9);
if (guards.reportCurrent(3, 3, { ...expectedReport, report_digest: "replacement" }, expectedReport)) process.exit(10);
const expectedArtifact = { project_revision: 3, bundle_sequence: 1, report_sequence: 2, source_session_id: "session-3", bundle_integrity_digest: "bundle-digest-1" };
if (!guards.artifactCurrent(3, 3, { ...expectedArtifact }, expectedArtifact)) process.exit(11);
if (guards.artifactCurrent(4, 3, { ...expectedArtifact }, expectedArtifact)) process.exit(12);
if (guards.artifactCurrent(3, 3, { ...expectedArtifact, bundle_sequence: 2 }, expectedArtifact)) process.exit(13);
async function verifyAwaitRace() {
  let resolveBody;
  const delayedBody = new Promise((resolve) => { resolveBody = resolve; });
  let epoch = 3;
  let currentReport = { ...expectedReport };
  const pending = delayedBody.then(() => guards.reportCurrent(epoch, 3, currentReport, expectedReport));
  epoch = 4;
  currentReport = { ...expectedReport, project_revision: 4, report_digest: "digest-4" };
  resolveBody();
  if (await pending) process.exit(14);
}
async function verifyReportReplacementRace() {
  let resolveResponse;
  const delayedResponse = new Promise((resolve) => { resolveResponse = resolve; });
  let currentReport = { ...expectedReport };
  const pending = delayedResponse.then(() => guards.reportCurrent(3, 3, currentReport, expectedReport));
  currentReport = { ...expectedReport, report_sequence: 2, report_digest: "digest-4" };
  resolveResponse();
  if (await pending) process.exit(15);
}
async function verifyRefreshRejectionRace() {
  let rejectRefresh;
  const delayedRefresh = new Promise((_, reject) => { rejectRefresh = reject; });
  let epoch = 3;
  const pending = delayedRefresh.catch(() => guards.epochCurrent(epoch, 3));
  epoch = 4;
  rejectRefresh(new Error("stale refresh"));
  if (await pending) process.exit(16);
}
async function verifyImportAwaitRace() {
  let resolveImport;
  const delayedImport = new Promise((resolve) => { resolveImport = resolve; });
  let epoch = 3;
  const pending = delayedImport.then(() => guards.epochCurrent(epoch, 3));
  epoch = 4;
  resolveImport();
  if (await pending) process.exit(19);
}
async function verifyServedTypedResponses() {
  const fixtures = [
    ["workbench-contract", "/api/workbench/contract"],
    ["interfaces", "/api/interfaces"],
    ["project-document", "/api/project/document"],
    ["project-tree", "/api/project/tree"],
    ["project-libraries", "/api/project/libraries"],
    ["project-run-plans", "/api/project/run-plans"],
    ["project-validation", "/api/project/validation"],
    ["project-capabilities", "/api/project/capabilities"],
    ["project-contract-requirements", "/api/project/contract-requirements"],
    ["project-protocol-sessions", "/api/project/protocol-sessions"],
    ["tasks", "/api/tasks"],
    ["runtime-resources", "/api/runtime"],
    ["runtime-snapshot", "/api/runtime/snapshot"],
    ["runtime-diagnostics", "/api/runtime/diagnostics"],
    ["runtime-evidence", "/api/runtime/evidence"],
    ["runtime-contracts", "/api/runtime/contracts"],
    ["runtime-protocols", "/api/runtime/protocols"],
    ["runtime-runner", "/api/runtime/runner"],
    ["commissioning-reports", "/api/commissioning/reports"],
    ["commissioning-artifacts", "/api/commissioning/artifacts"],
  ];
  for (const [endpointId, path] of fixtures) {
    const response = await fetch(baseUrl + path);
    const decoded = responses.decode(endpointId, response.status, await response.text());
    if (!decoded.accepted || !decoded.state_write_allowed || !decoded.canonical_json) throw new Error(`typed response rejected for ${endpointId}`);
  }
  const documentResponse = await fetch(baseUrl + "/api/project/document");
  const document = JSON.parse((responses.decode("project-document", documentResponse.status, await documentResponse.text())).canonical_json);
  const actions = [
    ["interfaces-refresh", "/api/interfaces/refresh", undefined, undefined],
    ["project-preview", "/api/project/document/preview", document.document_text, "text/plain; charset=utf-8"],
    ["project-artifact-import", "/api/project/document/import-artifact", "{", "application/json"],
    ["project-activate", "/api/project/document/activate", "{", "application/json"],
    ["runtime-runner-start", "/api/runtime/runner/start", "{", "application/json"],
    ["runtime-runner-stop", "/api/runtime/runner/stop", undefined, undefined],
    ["runtime-observations", "/api/runtime/observations", "{", "application/json"],
    ["runtime-contract-observations", "/api/runtime/contracts/observations", "{", "application/json"],
    ["commissioning-report-generate", "/api/commissioning/reports", "{", "application/json"],
    ["commissioning-artifact-generate", "/api/commissioning/artifacts", "{", "application/json"],
    ["commissioning-artifact-verify", "/api/commissioning/artifacts/verify", "{", "application/json"],
    ["profinet-scan", "/api/provider/profinet/scan", "{", "application/json"],
    ["moonecat-scan", "/api/provider/moonecat/scan", "{", "application/json"],
    ["live-commissioning", "/api/commissioning/live", "{", "application/json"],
    ["diagnostics-capture", "/api/diagnostics/capture", "{", "application/json"],
  ];
  for (const [endpointId, path, body, contentType] of actions) {
    const headers = contentType ? { "Content-Type": contentType } : undefined;
    const response = await fetch(baseUrl + path, { method: "POST", headers, body });
    const decoded = responses.decode(endpointId, response.status, await response.text());
    if (!decoded.accepted || !decoded.state_write_allowed || !decoded.canonical_json) throw new Error(`typed action response rejected for ${endpointId}`);
  }
  const attachmentErrors = [
    ["commissioning-report-export", "/api/commissioning/reports/export"],
    ["commissioning-artifact-export", "/api/commissioning/artifacts/export"],
  ];
  for (const [endpointId, path] of attachmentErrors) {
    const response = await fetch(baseUrl + path);
    const decoded = responses.decode(endpointId, response.status, await response.text());
    if (!decoded.accepted || decoded.state_write_allowed || !decoded.canonical_json) throw new Error(`typed attachment error rejected for ${endpointId}`);
  }
}
Promise.all([verifyAwaitRace(), verifyReportReplacementRace(), verifyRefreshRejectionRace(), verifyImportAwaitRace(), verifyServedTypedResponses()]).catch(() => process.exit(17));
'@
  [System.IO.File]::WriteAllText($typedBuilderScript, $typedBuilderCheck, [System.Text.UTF8Encoding]::new($false))
  & $node.Source $typedBuilderScript $servedFrontendJs "http://${HostName}:$Port"
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench typed request builders failed runtime validation"
  }
  $lines += "browser-js single_frontend_bundle=node-check gzip=true cache=no-cache vary=Accept-Encoding obsolete_routes=absent typed_builders=PASS typed_response_decoder=PASS served_state_responses=20 served_action_responses=15 typed_attachment_errors=2 malformed_rejected=true undeclared_status_rejected=true no_live_flip_rejected=true operation_guards=PASS await_race=PASS report_replacement_race=PASS refresh_rejection_race=PASS import_await_race=PASS endpoint_count=40 method_media_status=shared report_builder=PASS artifact_builder=PASS library_registry=PASS run_plan=PASS project_validation=PASS capability_matrix=PASS contract_requirements=PASS protocol_sessions=PASS protocol_projection_plan=PASS protocol_runtime_monitor=PASS"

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
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "content-length" -ByteCount 65537 -Path "/api/project/document/preview" -ContentType "text/plain; charset=utf-8" -ExpectedText @('"status":"too-large"', '"input_byte_count":65537')
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "chunked" -ByteCount 65537 -Path "/api/project/document/preview" -ContentType "text/plain; charset=utf-8" -ExpectedText @('"status":"too-large"', '"input_byte_count":65537')
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "content-length" -ByteCount 262145 -Path "/api/commissioning/artifacts/verify" -ContentType "application/json" -ExpectedText @('"status":"too-large"', '"integrity_verified":false')
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "chunked" -ByteCount 262145 -Path "/api/commissioning/artifacts/verify" -ContentType "application/json" -ExpectedText @('"status":"too-large"', '"integrity_verified":false')
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "content-length" -ByteCount 262145 -Path "/api/project/document/import-artifact" -ContentType "application/json" -ExpectedText @('"status":"too-large"', '"detached_integrity_verified":false')
  $lines += Invoke-WorkbenchStalledBoundedRequest -Transfer "chunked" -ByteCount 262145 -Path "/api/project/document/import-artifact" -ContentType "application/json" -ExpectedText @('"status":"too-large"', '"detached_integrity_verified":false')

  # Project revision and runner task teardown are lifecycle concerns that Hurl
  # cannot observe through a single request/response assertion.
  $projectDocumentUri = "http://${HostName}:$Port/api/project/document"
  $projectDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$projectDocument.project_revision -ne 1 -or $projectDocument.summary.project_id -ne "iso.demo.axis" -or [int]$projectDocument.summary.protocol_adapter_binding_count -ne 1 -or [int]$projectDocument.summary.valid_protocol_adapter_binding_count -ne 1 -or [int]$projectDocument.summary.protocol_adapter_binding_issue_count -ne 0 -or $projectDocument.summary.protocol_adapter_binding_digest.Length -eq 0) {
    throw "Initial project document mismatch"
  }
  if ([int]$projectDocument.workbench_composition_generation -ne 1 -or $projectDocument.manifest_bundle_catalog_digest.Length -eq 0 -or $projectDocument.manifest_bundle_resolution_digest.Length -eq 0) {
    throw "Initial project document composition provenance mismatch"
  }
  $librariesInitial = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($librariesInitial.status -ne "valid" -or [int]$librariesInitial.provider_slot_count -ne 3 -or [int]$librariesInitial.protocol_adapter_binding_count -ne 1 -or [int]$librariesInitial.valid_protocol_adapter_binding_count -ne 1 -or [int]$librariesInitial.invalid_protocol_adapter_binding_count -ne 0 -or @($librariesInitial.protocol_adapter_bindings).Count -ne 1 -or $librariesInitial.protocol_adapter_bindings[0].id -ne "axis-control-cia402-runtime-adapter" -or $librariesInitial.protocol_adapter_bindings[0].provider_slot_id -ne "cia402-scenario-provider") {
    throw "Project library adapter binding declaration mismatch"
  }
  if ($librariesInitial.manifest_bundle_status -ne "valid" -or [int]$librariesInitial.workbench_composition_generation -ne 1 -or $librariesInitial.manifest_bundle_catalog_digest -ne $projectDocument.manifest_bundle_catalog_digest -or $librariesInitial.manifest_bundle_resolution_digest -ne $projectDocument.manifest_bundle_resolution_digest -or [int]$librariesInitial.manifest_bundle_asset_count -ne 1 -or [int]$librariesInitial.selected_manifest_bundle_asset_count -ne 1 -or @($librariesInitial.manifest_bundle_assets).Count -ne 1 -or @($librariesInitial.manifest_bundle_selections).Count -ne 1 -or ($librariesInitial.manifest_bundle_assets[0].PSObject.Properties.Name -contains "text")) {
    throw "Project library manifest bundle selection mismatch"
  }
  $contractRequirementsInitial = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($contractRequirementsInitial.project_id -ne "iso.demo.axis" -or [int]$contractRequirementsInitial.project_revision -ne 1 -or $contractRequirementsInitial.status -ne "valid" -or [int]$contractRequirementsInitial.assessment.object_set_binding_count -ne 1 -or [int]$contractRequirementsInitial.assessment.resolved_registry_count -ne 1 -or [int]$contractRequirementsInitial.assessment.requirement_count -ne 4 -or [int]$contractRequirementsInitial.assessment.compatible_requirement_count -ne 4 -or [int]$contractRequirementsInitial.assessment.issue_count -ne 0 -or $contractRequirementsInitial.assessment.capability_observed -or $contractRequirementsInitial.assessment.capability_verified -or $contractRequirementsInitial.server_opens_nic_now -or $contractRequirementsInitial.live_evidence_claim) {
    throw "Object Contract requirements revision 1 mismatch"
  }
  $protocolSessionsInitial = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($protocolSessionsInitial.project_id -ne "iso.demo.axis" -or [int]$protocolSessionsInitial.project_revision -ne 1 -or $protocolSessionsInitial.status -ne "valid" -or [int]$protocolSessionsInitial.assessment.session_binding_count -ne 1 -or [int]$protocolSessionsInitial.assessment.resolved_session_count -ne 1 -or [int]$protocolSessionsInitial.assessment.declared_role_count -ne 2 -or [int]$protocolSessionsInitial.assessment.resolved_role_count -ne 2 -or [int]$protocolSessionsInitial.assessment.message_edge_count -ne 4 -or [int]$protocolSessionsInitial.assessment.compatible_edge_count -ne 4 -or [int]$protocolSessionsInitial.assessment.issue_count -ne 0 -or $protocolSessionsInitial.assessment.capability_observed -or $protocolSessionsInitial.assessment.capability_verified -or $protocolSessionsInitial.assessment.protocol_executed -or $protocolSessionsInitial.server_opens_nic_now -or $protocolSessionsInitial.live_evidence_claim) {
    throw "Protocol Contract sessions revision 1 mismatch"
  }
  $controllerProjection = @($protocolSessionsInitial.assessment.projections | Where-Object { $_.role -eq "controller" })
  if ([int]$protocolSessionsInitial.assessment.projection_count -ne 2 -or [int]$protocolSessionsInitial.assessment.ready_projection_count -ne 2 -or [int]$protocolSessionsInitial.assessment.projected_step_count -ne 8 -or [int]$protocolSessionsInitial.assessment.monitor_ready_step_count -ne 8 -or -not $protocolSessionsInitial.assessment.projection_generated -or $protocolSessionsInitial.assessment.monitor_executed -or $protocolSessionsInitial.assessment.trace_source_verified -or $controllerProjection.Count -ne 1 -or $controllerProjection[0].trace_node_id -ne "cell-0") {
    throw "Protocol projection monitor plan revision 1 mismatch"
  }
  $protocolMonitorInitial = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($protocolMonitorInitial.schema -ne "isoproject.workbench.protocol-monitor.v5" -or $protocolMonitorInitial.project_id -ne "iso.demo.axis" -or [int]$protocolMonitorInitial.project_revision -ne 1 -or $protocolMonitorInitial.catalog_status -ne "valid" -or [int]$protocolMonitorInitial.project_session_count -ne 1 -or [int]$protocolMonitorInitial.catalog_mapping_count -ne 1 -or [int]$protocolMonitorInitial.ready_mapping_count -ne 1 -or [int]$protocolMonitorInitial.catalog_mapping_rule_count -ne 9 -or [int]$protocolMonitorInitial.catalog_issue_count -ne 0 -or $protocolMonitorInitial.mapping_id -ne "axis-control-cia402-axis-authority" -or $protocolMonitorInitial.application_id -ne "axis-control" -or $protocolMonitorInitial.asset_id -ne "cia402-enable-fault-reset" -or $protocolMonitorInitial.protocol_id -ne "AxisAuthority" -or $protocolMonitorInitial.trace_source_id -ne "cia402-deterministic-runner" -or $protocolMonitorInitial.status -ne "not-observed" -or -not $protocolMonitorInitial.static_plan_ready -or [int]$protocolMonitorInitial.session_count -ne 1 -or [int]$protocolMonitorInitial.expected_global_edge_count -ne 4 -or [int]$protocolMonitorInitial.projection_count -ne 2 -or [int]$protocolMonitorInitial.ready_projection_count -ne 2 -or [int]$protocolMonitorInitial.mapping_rule_count -ne 9 -or [int]$protocolMonitorInitial.monitor_count -ne 2 -or [int]$protocolMonitorInitial.monitor_sequence -ne 0 -or @($protocolMonitorInitial.mapping_plans).Count -ne 1 -or $protocolMonitorInitial.mapping_plans[0].status -ne "ready" -or @($protocolMonitorInitial.session_epochs).Count -ne 1 -or $protocolMonitorInitial.session_epochs[0].status -ne "not-observed" -or $protocolMonitorInitial.evaluation_performed -or $protocolMonitorInitial.protocol_executed -or $protocolMonitorInitial.trace_source_verified -or $protocolMonitorInitial.provider_runtime_verified -or $protocolMonitorInitial.server_opens_nic_now -or $protocolMonitorInitial.live_evidence_claim) {
    throw "Protocol runtime monitor revision 1 initial state mismatch"
  }
  if ($protocolMonitorInitial.adapter_manifest_registry_status -ne "valid" -or $protocolMonitorInitial.adapter_manifest_registry_digest.Length -eq 0 -or [int]$protocolMonitorInitial.adapter_manifest_count -ne 1 -or [int]$protocolMonitorInitial.valid_adapter_manifest_count -ne 1 -or [int]$protocolMonitorInitial.invalid_adapter_manifest_count -ne 0 -or [int]$protocolMonitorInitial.adapter_manifest_provider_count -ne 1 -or [int]$protocolMonitorInitial.adapter_manifest_issue_count -ne 0 -or @($protocolMonitorInitial.adapter_manifests).Count -ne 1 -or $protocolMonitorInitial.adapter_manifests[0].manifest_id -ne "cia402-deterministic-runtime-adapter" -or $protocolMonitorInitial.adapter_manifests[0].provider_id -ne "mokomoking2501/fieldbus_core/cia402_scenario_loop" -or $protocolMonitorInitial.adapter_manifests[0].declared_digest -ne $protocolMonitorInitial.adapter_manifests[0].canonical_digest -or $protocolMonitorInitial.manifest_id -ne $protocolMonitorInitial.adapter_manifests[0].manifest_id -or $protocolMonitorInitial.manifest_provider_id -ne $protocolMonitorInitial.adapter_manifests[0].provider_id -or $protocolMonitorInitial.manifest_digest -ne $protocolMonitorInitial.adapter_manifests[0].canonical_digest -or $protocolMonitorInitial.mapping_plans[0].manifest_digest -ne $protocolMonitorInitial.manifest_digest -or $protocolMonitorInitial.session_epochs[0].manifest_digest -ne $protocolMonitorInitial.manifest_digest) {
    throw "Protocol adapter manifest registry revision 1 mismatch"
  }
  if ($protocolMonitorInitial.adapter_binding_digest.Length -eq 0 -or [int]$protocolMonitorInitial.adapter_binding_count -ne 1 -or [int]$protocolMonitorInitial.valid_adapter_binding_count -ne 1 -or [int]$protocolMonitorInitial.invalid_adapter_binding_count -ne 0 -or [int]$protocolMonitorInitial.adapter_binding_issue_count -ne 0 -or @($protocolMonitorInitial.adapter_bindings).Count -ne 1 -or $protocolMonitorInitial.adapter_bindings[0].id -ne "axis-control-cia402-runtime-adapter" -or $protocolMonitorInitial.adapter_bindings[0].mapping_id -ne "axis-control-cia402-axis-authority" -or $protocolMonitorInitial.adapter_bindings[0].manifest_digest -ne $protocolMonitorInitial.manifest_digest) {
    throw "Protocol adapter project binding revision 1 mismatch"
  }
  if ($protocolMonitorInitial.project_binding_id -ne "axis-control-cia402-runtime-adapter" -or $protocolMonitorInitial.provider_slot_id -ne "cia402-scenario-provider" -or $protocolMonitorInitial.mapping_plans[0].project_binding_id -ne $protocolMonitorInitial.project_binding_id -or $protocolMonitorInitial.mapping_plans[0].provider_slot_id -ne $protocolMonitorInitial.provider_slot_id -or $protocolMonitorInitial.session_epochs[0].project_binding_id -ne $protocolMonitorInitial.project_binding_id -or $protocolMonitorInitial.session_epochs[0].provider_slot_id -ne $protocolMonitorInitial.provider_slot_id) {
    throw "Protocol adapter binding provenance revision 1 mismatch"
  }
  if ($protocolMonitorInitial.manifest_bundle_status -ne "valid" -or [int]$protocolMonitorInitial.workbench_composition_generation -ne 1 -or $protocolMonitorInitial.manifest_bundle_catalog_digest -ne $projectDocument.manifest_bundle_catalog_digest -or $protocolMonitorInitial.manifest_bundle_resolution_digest -ne $projectDocument.manifest_bundle_resolution_digest -or $protocolMonitorInitial.manifest_bundle_asset_id -ne "cia402-deterministic-runtime-adapter-manifest" -or $protocolMonitorInitial.manifest_source_package_id -ne "mokomoking2501/fieldbus_core/cia402_scenario_loop" -or $protocolMonitorInitial.manifest_source_symbol -ne "cia402_protocol_runtime_adapter_manifest_asset") {
    throw "Protocol manifest bundle provenance revision 1 mismatch"
  }
  $staleBindingDocument = $projectDocument.document_text.Replace("1916893670832332974:4829", "stale-manifest-digest")
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/preview" -ExpectedStatus 422 -ExpectedText @('"status":"lint-invalid"', 'stale-project-adapter-manifest-digest', '"activation_ready":false') -Body $staleBindingDocument -ContentType "text/plain; charset=utf-8"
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
    Write-Host "smoke runner phase=poll status=$($runnerResource.status) runtime_sequence=$($runnerResource.runtime_sequence) monitor_sequence=$($runnerResource.monitor_sequence) protocol_monitor_sequence=$($runnerResource.protocol_monitor_sequence)"
  } while ($runnerResource.status -in @("starting", "running") -and [DateTime]::UtcNow -lt $runnerDeadline)
  if ($runnerResource.status -ne "completed" -or -not $runnerResource.actual_runner_executed) {
    throw "Expected nominal runner completion"
  }
  if ($runnerResource.runtime_sequence -ne 2 -or $runnerResource.monitor_sequence -ne 1 -or $runnerResource.protocol_monitor_sequence -ne 1) {
    throw "Runner completion sequence mismatch"
  }
  if ($runnerResource.project_protocol_status -ne "pass" -or $runnerResource.protocol_mapping_id -ne "axis-control-cia402-axis-authority" -or $runnerResource.protocol_application_id -ne "axis-control" -or $runnerResource.protocol_asset_id -ne "cia402-enable-fault-reset" -or $runnerResource.protocol_trace_source_id -ne "cia402-deterministic-runner" -or [int]$runnerResource.project_protocol_violation_count -ne 0 -or [int]$runnerResource.protocol_mapping_gap_count -ne 0) {
    throw "Runner protocol verdict mismatch"
  }
  if ($runnerResource.protocol_manifest_id -ne "cia402-deterministic-runtime-adapter" -or $runnerResource.protocol_manifest_provider_id -ne "mokomoking2501/fieldbus_core/cia402_scenario_loop" -or $runnerResource.protocol_manifest_digest -ne $protocolMonitorInitial.manifest_digest) {
    throw "Runner protocol manifest provenance mismatch"
  }
  if ($runnerResource.protocol_adapter_binding_id -ne "axis-control-cia402-runtime-adapter" -or $runnerResource.protocol_provider_slot_id -ne "cia402-scenario-provider") {
    throw "Runner protocol adapter binding provenance mismatch"
  }
  if ($runnerResource.protocol_manifest_bundle_asset_id -ne $protocolMonitorInitial.manifest_bundle_asset_id -or $runnerResource.protocol_manifest_source_package_id -ne $protocolMonitorInitial.manifest_source_package_id -or $runnerResource.protocol_manifest_source_symbol -ne $protocolMonitorInitial.manifest_source_symbol -or [int]$runnerResource.workbench_composition_generation -ne 1 -or $runnerResource.manifest_bundle_catalog_digest -ne $protocolMonitorInitial.manifest_bundle_catalog_digest -or $runnerResource.manifest_bundle_resolution_digest -ne $protocolMonitorInitial.manifest_bundle_resolution_digest) {
    throw "Runner manifest bundle provenance mismatch"
  }
  if ($runnerResource.runtime_observation_verified -or $runnerResource.trace_source_verified -or $runnerResource.live_evidence_claim) {
    throw "Runner completion crossed the no-live trust boundary"
  }
  $protocolMonitorCompleted = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($protocolMonitorCompleted.status -ne "pass" -or $protocolMonitorCompleted.catalog_status -ne "valid" -or $protocolMonitorCompleted.mapping_id -ne $runnerResource.protocol_mapping_id -or $protocolMonitorCompleted.application_id -ne $runnerResource.protocol_application_id -or $protocolMonitorCompleted.asset_id -ne $runnerResource.protocol_asset_id -or $protocolMonitorCompleted.trace_source_id -ne $runnerResource.protocol_trace_source_id -or $protocolMonitorCompleted.source_id -ne "cia402-deterministic-runner" -or $protocolMonitorCompleted.source_session_id -ne $runnerResource.source_session_id -or [int]$protocolMonitorCompleted.runtime_sequence -ne [int]$runnerResource.runtime_sequence -or [int]$protocolMonitorCompleted.monitor_sequence -ne [int]$runnerResource.protocol_monitor_sequence -or [int]$protocolMonitorCompleted.source_event_count -ne 8 -or [int]$protocolMonitorCompleted.classified_source_event_count -ne 8 -or [int]$protocolMonitorCompleted.exchange_source_event_count -ne 4 -or [int]$protocolMonitorCompleted.covered_global_edge_count -ne 4 -or [int]$protocolMonitorCompleted.missing_global_edge_count -ne 0 -or [int]$protocolMonitorCompleted.duplicate_global_edge_count -ne 0 -or [int]$protocolMonitorCompleted.terminal_source_event_count -ne 1 -or [int]$protocolMonitorCompleted.ignored_source_event_count -ne 3 -or [int]$protocolMonitorCompleted.recovery_source_event_count -ne 2 -or [int]$protocolMonitorCompleted.mapping_gap_count -ne 0 -or [int]$protocolMonitorCompleted.exchange_projected_observation_count -ne 8 -or [int]$protocolMonitorCompleted.terminal_projected_observation_count -ne 2 -or [int]$protocolMonitorCompleted.monitor_count -ne 2 -or [int]$protocolMonitorCompleted.passing_monitor_count -ne 2 -or [int]$protocolMonitorCompleted.failing_monitor_count -ne 0 -or [int]$protocolMonitorCompleted.violation_count -ne 0 -or $protocolMonitorCompleted.session_epochs[0].status -ne "pass" -or [int]$protocolMonitorCompleted.session_epochs[0].monitor_sequence -ne 1 -or -not $protocolMonitorCompleted.evaluation_performed -or -not $protocolMonitorCompleted.protocol_executed -or $protocolMonitorCompleted.trace_source_verified -or $protocolMonitorCompleted.provider_runtime_verified -or $protocolMonitorCompleted.live_evidence_claim) {
    throw "Protocol runtime monitor nominal evaluation mismatch"
  }
  if ($protocolMonitorCompleted.manifest_id -ne $runnerResource.protocol_manifest_id -or $protocolMonitorCompleted.manifest_provider_id -ne $runnerResource.protocol_manifest_provider_id -or $protocolMonitorCompleted.manifest_digest -ne $runnerResource.protocol_manifest_digest -or $protocolMonitorCompleted.session_epochs[0].manifest_digest -ne $runnerResource.protocol_manifest_digest) {
    throw "Protocol runtime monitor manifest provenance mismatch"
  }
  if ($protocolMonitorCompleted.project_binding_id -ne $runnerResource.protocol_adapter_binding_id -or $protocolMonitorCompleted.provider_slot_id -ne $runnerResource.protocol_provider_slot_id -or $protocolMonitorCompleted.session_epochs[0].project_binding_id -ne $runnerResource.protocol_adapter_binding_id -or $protocolMonitorCompleted.session_epochs[0].provider_slot_id -ne $runnerResource.protocol_provider_slot_id) {
    throw "Protocol runtime monitor adapter binding provenance mismatch"
  }

  $reportBody = @{
    project_id = [string]$runnerResource.project_id
    project_revision = [int]$runnerResource.project_revision
    source_session_id = [string]$runnerResource.source_session_id
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/reports" -ExpectedStatus 201 -ExpectedText @('"status":"created"', '"report_count":1', '"offline-pass"', '"commissioning_complete":false', '"live_evidence_claim":false') -Body $reportBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/reports" -ExpectedStatus 200 -ExpectedText @('"status":"idempotent"', '"report_count":1') -Body $reportBody -ContentType "application/json"
  $reportCollection = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($reportCollection.status -ne "available" -or [int]$reportCollection.report_count -ne 1 -or [int]$reportCollection.current.report_sequence -ne 1 -or $reportCollection.current.report_digest.Length -eq 0) {
    throw "Commissioning report collection mismatch"
  }
  if ($reportCollection.current.runtime_observation_verified -or $reportCollection.current.trace_source_verified -or $reportCollection.current.commissioning_complete -or $reportCollection.current.live_evidence_claim) {
    throw "Commissioning report crossed the offline trust boundary"
  }
  if ($reportCollection.current.project_protocol_status -ne "pass" -or $reportCollection.current.protocol_mapping_id -ne "axis-control-cia402-axis-authority" -or $reportCollection.current.protocol_application_id -ne "axis-control" -or $reportCollection.current.protocol_asset_id -ne "cia402-enable-fault-reset" -or $reportCollection.current.protocol_trace_source_id -ne "cia402-deterministic-runner" -or [int]$reportCollection.current.protocol_monitor_sequence -ne 1 -or [int]$reportCollection.current.protocol_monitor_count -ne 2 -or [int]$reportCollection.current.protocol_passing_monitor_count -ne 2 -or [int]$reportCollection.current.project_protocol_violation_count -ne 0 -or [int]$reportCollection.current.protocol_mapping_gap_count -ne 0) {
    throw "Commissioning report protocol verdict mismatch"
  }
  if ($reportCollection.current.protocol_manifest_id -ne $runnerResource.protocol_manifest_id -or $reportCollection.current.protocol_manifest_provider_id -ne $runnerResource.protocol_manifest_provider_id -or $reportCollection.current.protocol_manifest_digest -ne $runnerResource.protocol_manifest_digest) {
    throw "Commissioning report protocol manifest provenance mismatch"
  }
  if ($reportCollection.current.protocol_adapter_binding_id -ne $runnerResource.protocol_adapter_binding_id -or $reportCollection.current.protocol_provider_slot_id -ne $runnerResource.protocol_provider_slot_id -or $reportCollection.reports[0].protocol_adapter_binding_id -ne $runnerResource.protocol_adapter_binding_id -or $reportCollection.reports[0].protocol_provider_slot_id -ne $runnerResource.protocol_provider_slot_id) {
    throw "Commissioning report protocol adapter binding provenance mismatch"
  }
  if ($reportCollection.current.protocol_manifest_bundle_asset_id -ne $runnerResource.protocol_manifest_bundle_asset_id -or $reportCollection.current.protocol_manifest_source_package_id -ne $runnerResource.protocol_manifest_source_package_id -or $reportCollection.current.protocol_manifest_source_symbol -ne $runnerResource.protocol_manifest_source_symbol -or [int]$reportCollection.current.workbench_composition_generation -ne 1 -or $reportCollection.current.manifest_bundle_catalog_digest -ne $runnerResource.manifest_bundle_catalog_digest -or $reportCollection.current.manifest_bundle_resolution_digest -ne $runnerResource.manifest_bundle_resolution_digest) {
    throw "Commissioning report manifest bundle provenance mismatch"
  }
  $reportExportSession = [Uri]::EscapeDataString([string]$reportCollection.current.runner_session_id)
  $reportExportPath = "/api/commissioning/reports/export?project_revision=$([int]$reportCollection.current.project_revision)&sequence=$([int]$reportCollection.current.report_sequence)&source_session_id=$reportExportSession"
  $reportExportResponse = Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port$reportExportPath" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $reportDisposition = [string]$reportExportResponse.Headers["Content-Disposition"]
  if ([int]$reportExportResponse.StatusCode -ne 200 -or $reportDisposition -notlike 'attachment; filename="isoproject-commissioning-report-1.json"') {
    throw "Commissioning report export response header mismatch"
  }
  $reportExport = $reportExportResponse.Content | ConvertFrom-Json
  if ($reportExport.schema -ne "isoproject.workbench.commissioning-report-export.v2" -or $reportExport.report.report_digest -ne $reportCollection.current.report_digest -or $reportExport.base_commissioning_report_text -notlike "*schema=isoproject.commissioning-report.v1*" -or $reportExport.base_commissioning_report_text -notlike "*no_live_io=true*" -or $reportExport.live_evidence_claim) {
    throw "Commissioning report export payload mismatch"
  }
  $lines += "commissioning-report create=201 idempotent=200 reports=1 sequence=1 digest=$($reportCollection.current.report_digest) attachment=true offline_pass=true protocol_status=pass protocol_manifest=cia402-deterministic-runtime-adapter protocol_mapping=axis-control-cia402-axis-authority protocol_monitor_sequence=1 protocol_monitors=2 protocol_violations=0 protocol_mapping_gaps=0 commissioning_complete=false live_evidence_claim=false"

  $artifactBody = @{
    project_id = [string]$reportCollection.current.project_id
    project_revision = [int]$reportCollection.current.project_revision
    report_sequence = [int]$reportCollection.current.report_sequence
    source_session_id = [string]$reportCollection.current.runner_session_id
    report_digest = [string]$reportCollection.current.report_digest
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts" -ExpectedStatus 201 -ExpectedText @('"status":"created"', '"bundle_sequence":1', '"member_count":3', '"integrity_verified":true', '"live_evidence_claim":false') -Body $artifactBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts" -ExpectedStatus 200 -ExpectedText @('"status":"idempotent"', '"bundle_sequence":1') -Body $artifactBody -ContentType "application/json"
  $artifactResource = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($artifactResource.status -ne "available" -or [int]$artifactResource.bundle_sequence -ne 1 -or [int]$artifactResource.member_count -ne 3 -or -not $artifactResource.integrity_verified -or $artifactResource.bundle_integrity_digest.Length -eq 0) {
    throw "Offline artifact bundle resource mismatch"
  }
  if ($artifactResource.runtime_observation_verified -or $artifactResource.trace_source_verified -or $artifactResource.commissioning_complete -or $artifactResource.live_evidence_claim) {
    throw "Offline artifact bundle crossed the no-live boundary"
  }
  $artifactExportSession = [Uri]::EscapeDataString([string]$artifactResource.source_session_id)
  $artifactExportDigest = [Uri]::EscapeDataString([string]$artifactResource.bundle_integrity_digest)
  $artifactExportPath = "/api/commissioning/artifacts/export?project_revision=$([int]$artifactResource.project_revision)&report_sequence=$([int]$artifactResource.report_sequence)&source_session_id=$artifactExportSession&bundle_integrity_digest=$artifactExportDigest"
  $artifactExportResponse = Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port$artifactExportPath" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $artifactDisposition = [string]$artifactExportResponse.Headers["Content-Disposition"]
  if ([int]$artifactExportResponse.StatusCode -ne 200 -or $artifactDisposition -notlike 'attachment; filename="isoproject-offline-artifacts-r1-report-1.json"') {
    throw "Offline artifact bundle export response header mismatch"
  }
  $artifactExportText = [string]$artifactExportResponse.Content
  $artifactExport = $artifactExportText | ConvertFrom-Json
  if ($artifactExport.schema -ne "isoproject.workbench.offline-artifact-bundle.v2" -or [int]$artifactExport.manifest.member_count -ne 3 -or $artifactExport.manifest.bundle_integrity_digest -ne $artifactResource.bundle_integrity_digest -or $artifactExport.manifest.commissioning_complete -or $artifactExport.live_evidence_claim) {
    throw "Offline artifact bundle export payload mismatch"
  }
  $freshPort = $Port + 1
  $freshStdout = Join-Path $resolvedOutDir "fresh-backend.stdout.log"
  $freshStderr = Join-Path $resolvedOutDir "fresh-backend.stderr.log"
  foreach ($path in @($freshStdout, $freshStderr)) {
    if (Test-Path -LiteralPath $path) {
      Remove-Item -LiteralPath $path -Force
    }
  }
  $freshProcess = Start-Process `
    -FilePath $backendExe `
    -ArgumentList @("--host", $HostName, "--port", $freshPort) `
    -RedirectStandardOutput $freshStdout `
    -RedirectStandardError $freshStderr `
    -WindowStyle Hidden `
    -PassThru
  try {
    $freshDeadline = [DateTime]::UtcNow.AddSeconds(10)
    while (-not (Test-WorkbenchListener -Address $HostName -Port $freshPort) -and [DateTime]::UtcNow -lt $freshDeadline) {
      if ($freshProcess.HasExited) {
        throw "Fresh backend exited before detached import; exit=$($freshProcess.ExitCode)"
      }
      Start-Sleep -Milliseconds 50
    }
    if (-not (Test-WorkbenchListener -Address $HostName -Port $freshPort)) {
      throw "Fresh backend did not listen on ${HostName}:$freshPort"
    }
    $freshImport = Invoke-RestMethod -Method Post -Uri "http://${HostName}:$freshPort/api/project/document/import-artifact" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "application/json" -Body $artifactExportText
    $freshDocument = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$freshPort/api/project/document" -Proxy $null -TimeoutSec $RequestTimeoutSec
    $freshReports = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$freshPort/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
    $freshArtifacts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$freshPort/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
    if ($freshImport.status -ne "import-preview-ready" -or -not $freshImport.detached_integrity_verified -or -not $freshImport.source_context_current -or [int]$freshImport.source_project_revision -ne 1 -or [int]$freshImport.active_project_revision -ne 1 -or -not $freshImport.preview.activation_ready -or [int]$freshDocument.project_revision -ne 1 -or [int]$freshReports.report_count -ne 0 -or $freshArtifacts.status -ne "empty") {
      throw "Fresh backend detached artifact import mismatch"
    }
    $lines += "offline-artifact fresh_backend port=$freshPort source_revision=1 active_revision=1 source_context_current=true preview_only=true reports=empty artifacts=empty live_evidence_claim=false"
  } finally {
    Stop-WorkbenchServer -RootProcess $freshProcess -Address $HostName -Port $freshPort
  }
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts/verify" -ExpectedStatus 200 -ExpectedText @('"status":"verified"', '"integrity_verified":true', '"bundle_sequence":1', '"live_evidence_claim":false') -Body $artifactExportText -ContentType "application/json"
  $tamperedArtifact = $artifactExportText | ConvertFrom-Json
  $tamperedArtifact.payload.run_test_plan_text = [string]$tamperedArtifact.payload.run_test_plan_text + "tampered`n"
  $tamperedArtifactText = $tamperedArtifact | ConvertTo-Json -Depth 40 -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts/verify" -ExpectedStatus 422 -ExpectedText @('"status":"tampered"', '"integrity_verified":false', 'integrity digest mismatch') -Body $tamperedArtifactText -ContentType "application/json"
  $artifactAfterTamper = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($artifactAfterTamper.bundle_integrity_digest -ne $artifactResource.bundle_integrity_digest -or [int]$artifactAfterTamper.bundle_sequence -ne 1) {
    throw "Tampered artifact verify mutated current bundle state"
  }
  $lines += "offline-artifact create=201 idempotent=200 members=3 bundle_sequence=1 attachment=true verify=200 tampered=422 non_mutating=true live_evidence_claim=false"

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
  if ($eventsA[-1].status -ne "completed" -or $eventsA[-1].protocol_mapping_id -ne "axis-control-cia402-axis-authority" -or $eventsA[-1].protocol_application_id -ne "axis-control" -or $eventsA[-1].protocol_asset_id -ne "cia402-enable-fault-reset" -or $eventsA[-1].protocol_trace_source_id -ne "cia402-deterministic-runner" -or $eventsA[-1].live_evidence_claim) {
    throw "Runner WebSocket terminal event mismatch"
  }
  if ($eventsA[-1].protocol_manifest_id -ne $runnerResource.protocol_manifest_id -or $eventsA[-1].protocol_manifest_provider_id -ne $runnerResource.protocol_manifest_provider_id -or $eventsA[-1].protocol_manifest_digest -ne $runnerResource.protocol_manifest_digest) {
    throw "Runner WebSocket terminal manifest provenance mismatch"
  }
  if ($eventsA[-1].protocol_adapter_binding_id -ne $runnerResource.protocol_adapter_binding_id -or $eventsA[-1].protocol_provider_slot_id -ne $runnerResource.protocol_provider_slot_id) {
    throw "Runner WebSocket terminal adapter binding provenance mismatch"
  }
  $typedStreamJson = @($streamA) | ConvertTo-Json -Compress
  [System.IO.File]::WriteAllText($typedStreamFrames, $typedStreamJson, [System.Text.UTF8Encoding]::new($false))
  $typedStreamCheck = @'
require(process.argv[2]);
const fs = require("node:fs");
const frames = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
const responses = globalThis.IsoProjectWorkbenchApiResponses;
if (!responses || !Array.isArray(frames) || frames.length === 0) process.exit(2);
for (const frame of frames) {
  const decoded = responses.decode("runtime-runner-stream", 101, frame);
  if (!decoded.accepted || !decoded.state_write_allowed || !decoded.canonical_json) process.exit(3);
  const value = JSON.parse(decoded.canonical_json);
  if (value.runtime_observation_verified || value.trace_source_verified || value.live_evidence_claim) process.exit(4);
}
'@
  [System.IO.File]::WriteAllText($typedStreamScript, $typedStreamCheck, [System.Text.UTF8Encoding]::new($false))
  & $node.Source $typedStreamScript $servedFrontendJs $typedStreamFrames
  if ($LASTEXITCODE -ne 0) {
    throw "Served workbench typed WebSocket decoder failed runtime validation"
  }
  $lines += "websocket path=/api/runtime/runner/stream consumers=2 event_count=$($streamA.Count) terminal=completed sequence_match=true typed_response_decoder=PASS live_evidence_claim=false"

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
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":2', '"runtime_store_reset":true', '"runner_store_reset":true', '"report_store_reset":true', '"artifact_bundle_store_reset":true') -Body $activationBody -ContentType "application/json"

  $revisionTwoDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  $librariesAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runPlansAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/run-plans" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $validationAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/validation" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $capabilitiesAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/capabilities" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contractRequirementsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $protocolSessionsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runtimeAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contractsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/contracts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $protocolMonitorAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runnerAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $reportsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $artifactsAfterReset = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$revisionTwoDocument.project_revision -ne 2 -or [int]$revisionTwoDocument.summary.protocol_adapter_binding_count -ne 1 -or $librariesAfterReset.project_id -ne "iso.demo.axis" -or [int]$librariesAfterReset.project_revision -ne 2 -or -not $librariesAfterReset.declaration_valid -or [int]$librariesAfterReset.asset_count -ne 5 -or [int]$librariesAfterReset.provider_slot_count -ne 3 -or [int]$librariesAfterReset.protocol_adapter_binding_count -ne 1 -or $librariesAfterReset.workspace_package_verified -or $librariesAfterReset.provider_runtime_verified -or $runPlansAfterReset.project_id -ne "iso.demo.axis" -or [int]$runPlansAfterReset.project_revision -ne 2 -or -not $runPlansAfterReset.plan_generated -or -not $runPlansAfterReset.declaration_valid -or [int]$runPlansAfterReset.profile_count -ne 2 -or [int]$runPlansAfterReset.artifact_count -ne 9 -or $runPlansAfterReset.runtime_executed -or $runPlansAfterReset.provider_connected -or [int]$runtimeAfterReset.sequence -ne 0 -or [int]$contractsAfterReset.monitor_sequence -ne 0 -or $protocolMonitorAfterReset.project_id -ne "iso.demo.axis" -or [int]$protocolMonitorAfterReset.project_revision -ne 2 -or $protocolMonitorAfterReset.status -ne "not-observed" -or [int]$protocolMonitorAfterReset.monitor_sequence -ne 0 -or -not $protocolMonitorAfterReset.static_plan_ready -or $protocolMonitorAfterReset.evaluation_performed -or $protocolMonitorAfterReset.protocol_executed -or $runnerAfterReset.status -ne "idle" -or [int]$runnerAfterReset.project_revision -ne 2 -or [int]$reportsAfterReset.project_revision -ne 2 -or [int]$reportsAfterReset.report_count -ne 0 -or [int]$artifactsAfterReset.project_revision -ne 2 -or $artifactsAfterReset.status -ne "empty" -or [int]$artifactsAfterReset.bundle_sequence -ne 0) {
    throw "Project revision 2 reset mismatch"
  }
  if ($protocolMonitorAfterReset.schema -ne "isoproject.workbench.protocol-monitor.v5" -or $protocolMonitorAfterReset.adapter_manifest_registry_status -ne "valid" -or [int]$protocolMonitorAfterReset.adapter_manifest_count -ne 1 -or [int]$protocolMonitorAfterReset.adapter_binding_count -ne 1 -or [int]$protocolMonitorAfterReset.adapter_binding_issue_count -ne 0 -or $protocolMonitorAfterReset.manifest_id -ne "cia402-deterministic-runtime-adapter" -or $protocolMonitorAfterReset.catalog_status -ne "valid" -or [int]$protocolMonitorAfterReset.catalog_mapping_count -ne 1 -or [int]$protocolMonitorAfterReset.ready_mapping_count -ne 1 -or $protocolMonitorAfterReset.mapping_id -ne "axis-control-cia402-axis-authority" -or $protocolMonitorAfterReset.mapping_plans[0].source_session_prefix -ne "cia402-project-2-session-" -or $protocolMonitorAfterReset.session_epochs[0].status -ne "not-observed") {
    throw "Protocol runtime catalog revision 2 reset mismatch"
  }
  if ($protocolMonitorAfterReset.project_binding_id -ne "axis-control-cia402-runtime-adapter" -or $protocolMonitorAfterReset.provider_slot_id -ne "cia402-scenario-provider" -or $protocolMonitorAfterReset.mapping_plans[0].project_binding_id -ne $protocolMonitorAfterReset.project_binding_id -or $protocolMonitorAfterReset.session_epochs[0].project_binding_id -ne $protocolMonitorAfterReset.project_binding_id) {
    throw "Protocol adapter binding provenance revision 2 reset mismatch"
  }
  if ($runPlansAfterReset.object_contract_status -ne "valid" -or [int]$runPlansAfterReset.object_contract_binding_count -ne 1 -or [int]$runPlansAfterReset.object_contract_requirement_count -ne 4 -or [int]$runPlansAfterReset.compatible_object_contract_requirement_count -ne 4 -or [int]$runPlansAfterReset.object_contract_issue_count -ne 0) {
    throw "Run plan Object Contract summary revision 2 mismatch"
  }
  if ($runPlansAfterReset.protocol_session_status -ne "valid" -or [int]$runPlansAfterReset.protocol_session_binding_count -ne 1 -or [int]$runPlansAfterReset.protocol_session_role_count -ne 2 -or [int]$runPlansAfterReset.protocol_session_edge_count -ne 4 -or [int]$runPlansAfterReset.compatible_protocol_edge_count -ne 4 -or [int]$runPlansAfterReset.protocol_session_issue_count -ne 0) {
    throw "Run plan Protocol Contract summary revision 2 mismatch"
  }
  if ([int]$runPlansAfterReset.protocol_projection_count -ne 2 -or [int]$runPlansAfterReset.ready_protocol_projection_count -ne 2 -or [int]$runPlansAfterReset.protocol_projected_step_count -ne 8 -or [int]$runPlansAfterReset.protocol_monitor_ready_step_count -ne 8) {
    throw "Run plan protocol projection summary revision 2 mismatch"
  }
  if ($validationAfterReset.project_id -ne "iso.demo.axis" -or [int]$validationAfterReset.project_revision -ne 2 -or $validationAfterReset.status -ne "valid" -or [int]$validationAfterReset.declaration_count -ne 15 -or [int]$validationAfterReset.binding_count -ne 13 -or [int]$validationAfterReset.resolved_binding_count -ne 13 -or [int]$validationAfterReset.issue_count -ne 0 -or $validationAfterReset.source_files_verified -or $validationAfterReset.provider_runtime_verified -or $validationAfterReset.runtime_observation_verified -or $validationAfterReset.server_opens_nic_now -or $validationAfterReset.live_evidence_claim) {
    throw "Project validation revision 2 mismatch"
  }
  if ($capabilitiesAfterReset.project_id -ne "iso.demo.axis" -or [int]$capabilitiesAfterReset.project_revision -ne 2 -or $capabilitiesAfterReset.status -ne "valid" -or [int]$capabilitiesAfterReset.device_count -ne 2 -or [int]$capabilitiesAfterReset.declared_capability_count -ne 2 -or [int]$capabilitiesAfterReset.strong_e2_count -ne 2 -or [int]$capabilitiesAfterReset.issue_count -ne 0 -or $capabilitiesAfterReset.capability_observed -or $capabilitiesAfterReset.capability_verified -or $capabilitiesAfterReset.server_opens_nic_now -or $capabilitiesAfterReset.live_evidence_claim) {
    throw "Capability matrix revision 2 mismatch"
  }
  if ($contractRequirementsAfterReset.project_id -ne "iso.demo.axis" -or [int]$contractRequirementsAfterReset.project_revision -ne 2 -or $contractRequirementsAfterReset.status -ne "valid" -or [int]$contractRequirementsAfterReset.assessment.object_set_binding_count -ne 1 -or [int]$contractRequirementsAfterReset.assessment.resolved_registry_count -ne 1 -or [int]$contractRequirementsAfterReset.assessment.requirement_count -ne 4 -or [int]$contractRequirementsAfterReset.assessment.compatible_requirement_count -ne 4 -or [int]$contractRequirementsAfterReset.assessment.issue_count -ne 0 -or $contractRequirementsAfterReset.assessment.capability_observed -or $contractRequirementsAfterReset.assessment.capability_verified -or $contractRequirementsAfterReset.server_opens_nic_now -or $contractRequirementsAfterReset.live_evidence_claim) {
    throw "Object Contract requirements revision 2 mismatch"
  }
  if ($protocolSessionsAfterReset.project_id -ne "iso.demo.axis" -or [int]$protocolSessionsAfterReset.project_revision -ne 2 -or $protocolSessionsAfterReset.status -ne "valid" -or [int]$protocolSessionsAfterReset.assessment.session_binding_count -ne 1 -or [int]$protocolSessionsAfterReset.assessment.declared_role_count -ne 2 -or [int]$protocolSessionsAfterReset.assessment.message_edge_count -ne 4 -or [int]$protocolSessionsAfterReset.assessment.compatible_edge_count -ne 4 -or [int]$protocolSessionsAfterReset.assessment.issue_count -ne 0 -or $protocolSessionsAfterReset.assessment.capability_verified -or $protocolSessionsAfterReset.assessment.protocol_executed -or $protocolSessionsAfterReset.server_opens_nic_now -or $protocolSessionsAfterReset.live_evidence_claim) {
    throw "Protocol Contract sessions revision 2 mismatch"
  }
  if ([int]$protocolSessionsAfterReset.assessment.projection_count -ne 2 -or [int]$protocolSessionsAfterReset.assessment.ready_projection_count -ne 2 -or [int]$protocolSessionsAfterReset.assessment.projected_step_count -ne 8 -or [int]$protocolSessionsAfterReset.assessment.monitor_ready_step_count -ne 8 -or -not $protocolSessionsAfterReset.assessment.projection_generated -or $protocolSessionsAfterReset.assessment.monitor_executed -or $protocolSessionsAfterReset.assessment.trace_source_verified) {
    throw "Protocol projection monitor plan revision 2 mismatch"
  }
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path $reportExportPath -ExpectedStatus 409 -ExpectedText @('"status":"stale-context"', '"report_sequence":1')
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts" -ExpectedStatus 409 -ExpectedText @('"status":"stale-context"', 'active project revision') -Body $artifactBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path $artifactExportPath -ExpectedStatus 409 -ExpectedText '"status":"stale-context"'
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts/verify" -ExpectedStatus 409 -ExpectedText @('"status":"stale-context"', '"project_revision":1', '"integrity_verified":false') -Body $artifactExportText -ContentType "application/json"
  $lines += "offline-artifact reset_window revision=2 old_report_export=409 old_generate=409 old_export=409 old_verify=409 current=empty"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path "/api/runtime/runner/stream?after=0&revision=1" -ExpectedStatus 409 -ExpectedText @('"status":"project-revision-mismatch"', '"project_revision":2')

  $revisionTwoRunnerStartBody = @{
    project_id = "iso.demo.axis"
    project_revision = 2
    seed = 76
    variant = "nominal"
    pace_ms = 1
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 202 -ExpectedText @('"status":"accepted"', '"project_revision":2') -Body $revisionTwoRunnerStartBody -ContentType "application/json"
  $revisionTwoRunnerDeadline = [DateTime]::UtcNow.AddSeconds(10)
  do {
    Start-Sleep -Milliseconds 50
    $revisionTwoRunner = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
  } while ($revisionTwoRunner.status -in @("starting", "running") -and [DateTime]::UtcNow -lt $revisionTwoRunnerDeadline)
  if ($revisionTwoRunner.status -ne "completed" -or -not $revisionTwoRunner.actual_runner_executed -or [int]$revisionTwoRunner.project_revision -ne 2) {
    throw "Expected revision 2 nominal runner completion"
  }
  $revisionTwoReportBody = @{
    project_id = [string]$revisionTwoRunner.project_id
    project_revision = [int]$revisionTwoRunner.project_revision
    source_session_id = [string]$revisionTwoRunner.source_session_id
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/reports" -ExpectedStatus 201 -ExpectedText @('"status":"created"', '"project_revision":2', '"report_sequence":1') -Body $revisionTwoReportBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path $reportExportPath -ExpectedStatus 409 -ExpectedText @('"status":"stale-context"', '"report_sequence":1')
  $revisionTwoReports = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionTwoExportSession = [Uri]::EscapeDataString([string]$revisionTwoReports.current.runner_session_id)
  $revisionTwoExportPath = "/api/commissioning/reports/export?project_revision=2&sequence=1&source_session_id=$revisionTwoExportSession"
  $revisionTwoExport = Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port$revisionTwoExportPath" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$revisionTwoExport.StatusCode -ne 200) {
    throw "Expected revision 2 commissioning report export"
  }
  $lines += "commissioning-report revision_collision old_revision=1 new_revision=2 sequence=1 old_context=409 new_context=200"

  $revisionTwoArtifactBody = @{
    project_id = [string]$revisionTwoReports.current.project_id
    project_revision = [int]$revisionTwoReports.current.project_revision
    report_sequence = [int]$revisionTwoReports.current.report_sequence
    source_session_id = [string]$revisionTwoReports.current.runner_session_id
    report_digest = [string]$revisionTwoReports.current.report_digest
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts" -ExpectedStatus 201 -ExpectedText @('"status":"created"', '"project_revision":2', '"bundle_sequence":1') -Body $revisionTwoArtifactBody -ContentType "application/json"
  $lines += Invoke-WorkbenchEndpoint -Method Get -Path $artifactExportPath -ExpectedStatus 409 -ExpectedText '"status":"stale-context"'
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/commissioning/artifacts/verify" -ExpectedStatus 409 -ExpectedText @('"status":"stale-context"', '"project_revision":1', '"integrity_verified":false') -Body $artifactExportText -ContentType "application/json"
  $revisionTwoArtifacts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionTwoArtifactSession = [Uri]::EscapeDataString([string]$revisionTwoArtifacts.source_session_id)
  $revisionTwoArtifactDigest = [Uri]::EscapeDataString([string]$revisionTwoArtifacts.bundle_integrity_digest)
  $revisionTwoArtifactPath = "/api/commissioning/artifacts/export?project_revision=2&report_sequence=1&source_session_id=$revisionTwoArtifactSession&bundle_integrity_digest=$revisionTwoArtifactDigest"
  $revisionTwoArtifactExport = Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port$revisionTwoArtifactPath" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$revisionTwoArtifactExport.StatusCode -ne 200) {
    throw "Expected revision 2 offline artifact bundle export"
  }
  $lines += "offline-artifact revision_collision old_revision=1 new_revision=2 bundle_sequence=1 old_export=409 old_verify=409 new_export=200"

  $artifactImportUri = "http://${HostName}:$Port/api/project/document/import-artifact"
  $documentBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $librariesBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runPlansBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/run-plans" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $validationBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/validation" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $capabilitiesBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/capabilities" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $contractRequirementsBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $protocolSessionsBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $protocolMonitorBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runtimeBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runnerBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $reportsBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $artifactsBeforeImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $detachedImport = Invoke-RestMethod -Method Post -Uri $artifactImportUri -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "application/json" -Body $artifactExportText
  if ($detachedImport.schema -ne "isoproject.workbench.offline-artifact-import.v2" -or $detachedImport.status -ne "import-preview-ready" -or -not $detachedImport.detached_integrity_verified -or $detachedImport.source_context_current -or [int]$detachedImport.source_project_revision -ne 1 -or [int]$detachedImport.active_project_revision -ne 2 -or -not $detachedImport.preview.activation_ready -or [int]$detachedImport.preview.base_project_revision -ne 2) {
    throw "Detached revision 1 artifact import into revision 2 mismatch"
  }
  if ([int]$detachedImport.source_workbench_composition_generation -ne 1 -or $detachedImport.source_manifest_bundle_catalog_digest -ne $protocolMonitorInitial.manifest_bundle_catalog_digest -or $detachedImport.source_manifest_bundle_resolution_digest -ne $protocolMonitorInitial.manifest_bundle_resolution_digest -or [int]$detachedImport.preview.workbench_composition_generation -ne 1 -or $detachedImport.preview.manifest_bundle_catalog_digest -ne $detachedImport.source_manifest_bundle_catalog_digest -or $detachedImport.preview.manifest_bundle_resolution_digest -ne $detachedImport.source_manifest_bundle_resolution_digest) {
    throw "Detached artifact manifest bundle provenance mismatch"
  }
  $documentAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $librariesAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runPlansAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/run-plans" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $validationAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/validation" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $capabilitiesAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/capabilities" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $contractRequirementsAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $protocolSessionsAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $protocolMonitorAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runtimeAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $runnerAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $reportsAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  $artifactsAfterImportText = [string]((Invoke-WebRequest -UseBasicParsing -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec).Content)
  if ($documentAfterImportText -cne $documentBeforeImportText -or $librariesAfterImportText -cne $librariesBeforeImportText -or $runPlansAfterImportText -cne $runPlansBeforeImportText -or $validationAfterImportText -cne $validationBeforeImportText -or $capabilitiesAfterImportText -cne $capabilitiesBeforeImportText -or $contractRequirementsAfterImportText -cne $contractRequirementsBeforeImportText -or $protocolSessionsAfterImportText -cne $protocolSessionsBeforeImportText -or $protocolMonitorAfterImportText -cne $protocolMonitorBeforeImportText -or $runtimeAfterImportText -cne $runtimeBeforeImportText -or $runnerAfterImportText -cne $runnerBeforeImportText -or $reportsAfterImportText -cne $reportsBeforeImportText -or $artifactsAfterImportText -cne $artifactsBeforeImportText) {
    throw "Detached artifact import mutated active project/library/run-plan/validation/capability/contract-requirement/protocol-session/protocol-monitor/runtime/runner/report/artifact state"
  }
  $detachedActivationBody = @{
    preview_sequence = [int]$detachedImport.preview.preview_sequence
    preview_digest = [string]$detachedImport.preview.document_digest
  } | ConvertTo-Json -Compress
  $manualReplacement = Invoke-RestMethod -Method Post -Uri "${projectDocumentUri}/preview" -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "text/plain; charset=utf-8" -Body ([string]$revisionTwoDocument.document_text)
  if ($manualReplacement.status -ne "preview-ready" -or [int]$manualReplacement.preview_sequence -le [int]$detachedImport.preview.preview_sequence) {
    throw "Manual project preview did not replace detached import preview"
  }
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 409 -ExpectedText @('"status":"stale-preview"', '"project_revision":2') -Body $detachedActivationBody -ContentType "application/json"
  $detachedImportAgain = Invoke-RestMethod -Method Post -Uri $artifactImportUri -Proxy $null -TimeoutSec $RequestTimeoutSec -ContentType "application/json" -Body $artifactExportText
  if ($detachedImportAgain.status -ne "import-preview-ready" -or [int]$detachedImportAgain.preview.preview_sequence -le [int]$manualReplacement.preview_sequence) {
    throw "Repeated detached artifact import did not become the latest preview"
  }
  $detachedActivationAgainBody = @{
    preview_sequence = [int]$detachedImportAgain.preview.preview_sequence
    preview_digest = [string]$detachedImportAgain.preview.document_digest
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":3', '"report_store_reset":true', '"artifact_bundle_store_reset":true') -Body $detachedActivationAgainBody -ContentType "application/json"
  $revisionThreeDocument = Invoke-RestMethod -Method Get -Uri $projectDocumentUri -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeLibraries = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeRunPlans = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/run-plans" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeValidation = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/validation" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeCapabilities = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/capabilities" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeContractRequirements = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeProtocolSessions = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeProtocolMonitor = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeReports = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $revisionThreeArtifacts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ([int]$revisionThreeDocument.project_revision -ne 3 -or $revisionThreeDocument.summary.project_id -ne "iso.demo.axis" -or $revisionThreeLibraries.project_id -ne "iso.demo.axis" -or [int]$revisionThreeLibraries.project_revision -ne 3 -or [int]$revisionThreeLibraries.asset_count -ne 5 -or $revisionThreeRunPlans.project_id -ne "iso.demo.axis" -or [int]$revisionThreeRunPlans.project_revision -ne 3 -or [int]$revisionThreeRunPlans.profile_count -ne 2 -or [int]$revisionThreeRunPlans.artifact_count -ne 9 -or $revisionThreeRunPlans.runtime_executed -or [int]$revisionThreeReports.report_count -ne 0 -or [int]$revisionThreeReports.project_revision -ne 3 -or $revisionThreeArtifacts.status -ne "empty" -or [int]$revisionThreeArtifacts.project_revision -ne 3) {
    throw "Explicit activation after detached import did not reset revision 3 stores"
  }
  if ($revisionThreeRunPlans.object_contract_status -ne "valid" -or [int]$revisionThreeRunPlans.object_contract_binding_count -ne 1 -or [int]$revisionThreeRunPlans.object_contract_requirement_count -ne 4 -or [int]$revisionThreeRunPlans.object_contract_issue_count -ne 0) {
    throw "Run plan Object Contract summary revision 3 mismatch"
  }
  if ($revisionThreeRunPlans.protocol_session_status -ne "valid" -or [int]$revisionThreeRunPlans.protocol_session_binding_count -ne 1 -or [int]$revisionThreeRunPlans.protocol_session_role_count -ne 2 -or [int]$revisionThreeRunPlans.protocol_session_edge_count -ne 4 -or [int]$revisionThreeRunPlans.compatible_protocol_edge_count -ne 4 -or [int]$revisionThreeRunPlans.protocol_session_issue_count -ne 0) {
    throw "Run plan Protocol Contract summary revision 3 mismatch"
  }
  if ([int]$revisionThreeRunPlans.protocol_projection_count -ne 2 -or [int]$revisionThreeRunPlans.ready_protocol_projection_count -ne 2 -or [int]$revisionThreeRunPlans.protocol_projected_step_count -ne 8 -or [int]$revisionThreeRunPlans.protocol_monitor_ready_step_count -ne 8) {
    throw "Run plan protocol projection summary revision 3 mismatch"
  }
  if ($revisionThreeValidation.project_id -ne "iso.demo.axis" -or [int]$revisionThreeValidation.project_revision -ne 3 -or [int]$revisionThreeValidation.declaration_count -ne 15 -or [int]$revisionThreeValidation.binding_count -ne 13 -or [int]$revisionThreeValidation.unresolved_binding_count -ne 0 -or [int]$revisionThreeValidation.issue_count -ne 0 -or $revisionThreeValidation.provider_runtime_verified -or $revisionThreeValidation.server_opens_nic_now) {
    throw "Project validation revision 3 mismatch"
  }
  if ($revisionThreeCapabilities.project_id -ne "iso.demo.axis" -or [int]$revisionThreeCapabilities.project_revision -ne 3 -or [int]$revisionThreeCapabilities.declared_capability_count -ne 2 -or [int]$revisionThreeCapabilities.issue_count -ne 0 -or $revisionThreeCapabilities.capability_verified -or $revisionThreeCapabilities.live_evidence_claim) {
    throw "Capability matrix revision 3 mismatch"
  }
  if ($revisionThreeContractRequirements.project_id -ne "iso.demo.axis" -or [int]$revisionThreeContractRequirements.project_revision -ne 3 -or [int]$revisionThreeContractRequirements.assessment.requirement_count -ne 4 -or [int]$revisionThreeContractRequirements.assessment.compatible_requirement_count -ne 4 -or [int]$revisionThreeContractRequirements.assessment.issue_count -ne 0 -or $revisionThreeContractRequirements.assessment.capability_verified -or $revisionThreeContractRequirements.live_evidence_claim) {
    throw "Object Contract requirements revision 3 mismatch"
  }
  if ($revisionThreeProtocolSessions.project_id -ne "iso.demo.axis" -or [int]$revisionThreeProtocolSessions.project_revision -ne 3 -or [int]$revisionThreeProtocolSessions.assessment.session_binding_count -ne 1 -or [int]$revisionThreeProtocolSessions.assessment.declared_role_count -ne 2 -or [int]$revisionThreeProtocolSessions.assessment.message_edge_count -ne 4 -or [int]$revisionThreeProtocolSessions.assessment.compatible_edge_count -ne 4 -or [int]$revisionThreeProtocolSessions.assessment.issue_count -ne 0 -or $revisionThreeProtocolSessions.assessment.capability_verified -or $revisionThreeProtocolSessions.assessment.protocol_executed -or $revisionThreeProtocolSessions.live_evidence_claim) {
    throw "Protocol Contract sessions revision 3 mismatch"
  }
  if ([int]$revisionThreeProtocolSessions.assessment.projection_count -ne 2 -or [int]$revisionThreeProtocolSessions.assessment.ready_projection_count -ne 2 -or [int]$revisionThreeProtocolSessions.assessment.projected_step_count -ne 8 -or [int]$revisionThreeProtocolSessions.assessment.monitor_ready_step_count -ne 8 -or -not $revisionThreeProtocolSessions.assessment.projection_generated -or $revisionThreeProtocolSessions.assessment.monitor_executed -or $revisionThreeProtocolSessions.assessment.trace_source_verified) {
    throw "Protocol projection monitor plan revision 3 mismatch"
  }
  if ($revisionThreeProtocolMonitor.project_id -ne "iso.demo.axis" -or [int]$revisionThreeProtocolMonitor.project_revision -ne 3 -or $revisionThreeProtocolMonitor.catalog_status -ne "valid" -or [int]$revisionThreeProtocolMonitor.catalog_mapping_count -ne 1 -or $revisionThreeProtocolMonitor.mapping_id -ne "axis-control-cia402-axis-authority" -or $revisionThreeProtocolMonitor.mapping_plans[0].source_session_prefix -ne "cia402-project-3-session-" -or $revisionThreeProtocolMonitor.session_epochs[0].status -ne "not-observed" -or $revisionThreeProtocolMonitor.status -ne "not-observed" -or -not $revisionThreeProtocolMonitor.static_plan_ready -or [int]$revisionThreeProtocolMonitor.mapping_rule_count -ne 9 -or [int]$revisionThreeProtocolMonitor.monitor_count -ne 2 -or [int]$revisionThreeProtocolMonitor.monitor_sequence -ne 0 -or $revisionThreeProtocolMonitor.evaluation_performed -or $revisionThreeProtocolMonitor.protocol_executed -or $revisionThreeProtocolMonitor.live_evidence_claim) {
    throw "Protocol runtime monitor revision 3 mismatch"
  }
  if ($revisionThreeProtocolMonitor.adapter_manifest_registry_status -ne "valid" -or [int]$revisionThreeProtocolMonitor.adapter_manifest_count -ne 1 -or $revisionThreeProtocolMonitor.manifest_id -ne "cia402-deterministic-runtime-adapter" -or $revisionThreeProtocolMonitor.manifest_digest -ne $protocolMonitorInitial.manifest_digest) {
    throw "Protocol adapter manifest revision 3 mismatch"
  }
  $lines += "offline-artifact import source_revision=1 active_revision=2 detached_integrity=true source_context_current=false active_project_library_run_plan_validation_capability_contract_requirement_protocol_session_protocol_monitor_runtime_runner_report_artifact_canonical_json_unchanged=true manual_preview_replacement=409 explicit_activation_revision=3 stores_reset=true live_evidence_claim=false"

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
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/project/document/activate" -ExpectedStatus 202 -ExpectedText @('"status":"activated"', '"project_revision":4') -Body $incompatibleActivationBody -ContentType "application/json"

  $projectTree = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/tree" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $libraries = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/libraries" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runPlans = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/run-plans" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $validation = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/validation" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $capabilities = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/capabilities" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contractRequirements = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/contract-requirements" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $protocolSessions = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/project/protocol-sessions" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $tasks = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/tasks" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runtime = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $contracts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/contracts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $protocolMonitor = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/protocols" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $runner = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/runtime/runner" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $reports = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/reports" -Proxy $null -TimeoutSec $RequestTimeoutSec
  $artifacts = Invoke-RestMethod -Method Get -Uri "http://${HostName}:$Port/api/commissioning/artifacts" -Proxy $null -TimeoutSec $RequestTimeoutSec
  if ($projectTree.project_id -ne "iso.imported.axis" -or $libraries.project_id -ne "iso.imported.axis" -or [int]$libraries.project_revision -ne 4 -or -not $libraries.declaration_valid -or [int]$libraries.package_count -ne 4 -or [int]$libraries.application_usage_count -ne 4 -or $libraries.workspace_package_verified -or $libraries.symbol_link_verified -or $libraries.provider_runtime_verified -or $runPlans.project_id -ne "iso.imported.axis" -or [int]$runPlans.project_revision -ne 4 -or [int]$runPlans.profile_count -ne 2 -or [int]$runPlans.task_binding_count -ne 1 -or [int]$runPlans.artifact_count -ne 9 -or $runPlans.runtime_executed -or $runPlans.provider_connected -or $tasks.project_id -ne "iso.imported.axis" -or $runtime.project_id -ne "iso.imported.axis" -or $contracts.project_id -ne "iso.imported.axis" -or $protocolMonitor.project_id -ne "iso.imported.axis" -or [int]$protocolMonitor.project_revision -ne 4 -or $runner.project_id -ne "iso.imported.axis" -or [int]$runner.project_revision -ne 4 -or $runner.compatible_project -or $reports.project_id -ne "iso.imported.axis" -or [int]$reports.project_revision -ne 4 -or [int]$reports.report_count -ne 0 -or $artifacts.project_id -ne "iso.imported.axis" -or [int]$artifacts.project_revision -ne 4 -or $artifacts.status -ne "empty") {
    throw "Project revision 4 dependent-store reset mismatch"
  }
  if ($runPlans.object_contract_status -ne "valid" -or [int]$runPlans.object_contract_binding_count -ne 1 -or [int]$runPlans.object_contract_requirement_count -ne 4 -or [int]$runPlans.object_contract_issue_count -ne 0) {
    throw "Run plan Object Contract summary revision 4 mismatch"
  }
  if ($runPlans.protocol_session_status -ne "valid" -or [int]$runPlans.protocol_session_binding_count -ne 1 -or [int]$runPlans.protocol_session_role_count -ne 2 -or [int]$runPlans.protocol_session_edge_count -ne 4 -or [int]$runPlans.compatible_protocol_edge_count -ne 4 -or [int]$runPlans.protocol_session_issue_count -ne 0) {
    throw "Run plan Protocol Contract summary revision 4 mismatch"
  }
  if ([int]$runPlans.protocol_projection_count -ne 2 -or [int]$runPlans.ready_protocol_projection_count -ne 2 -or [int]$runPlans.protocol_projected_step_count -ne 8 -or [int]$runPlans.protocol_monitor_ready_step_count -ne 8) {
    throw "Run plan protocol projection summary revision 4 mismatch"
  }
  if ($validation.project_id -ne "iso.imported.axis" -or [int]$validation.project_revision -ne 4 -or $validation.status -ne "valid" -or [int]$validation.declaration_count -ne 15 -or [int]$validation.binding_count -ne 13 -or [int]$validation.resolved_binding_count -ne 13 -or [int]$validation.issue_count -ne 0 -or $validation.source_files_verified -or $validation.provider_runtime_verified -or $validation.runtime_observation_verified -or $validation.server_opens_nic_now -or $validation.live_evidence_claim) {
    throw "Project validation revision 4 mismatch"
  }
  if ($capabilities.project_id -ne "iso.imported.axis" -or [int]$capabilities.project_revision -ne 4 -or $capabilities.status -ne "valid" -or [int]$capabilities.device_count -ne 2 -or [int]$capabilities.declared_capability_count -ne 2 -or [int]$capabilities.strong_e2_count -ne 2 -or [int]$capabilities.issue_count -ne 0 -or $capabilities.capability_observed -or $capabilities.capability_verified -or $capabilities.server_opens_nic_now -or $capabilities.live_evidence_claim) {
    throw "Capability matrix revision 4 mismatch"
  }
  if ($contractRequirements.project_id -ne "iso.imported.axis" -or [int]$contractRequirements.project_revision -ne 4 -or $contractRequirements.status -ne "valid" -or [int]$contractRequirements.assessment.object_set_binding_count -ne 1 -or [int]$contractRequirements.assessment.resolved_registry_count -ne 1 -or [int]$contractRequirements.assessment.requirement_count -ne 4 -or [int]$contractRequirements.assessment.compatible_requirement_count -ne 4 -or [int]$contractRequirements.assessment.issue_count -ne 0 -or $contractRequirements.assessment.capability_observed -or $contractRequirements.assessment.capability_verified -or $contractRequirements.server_opens_nic_now -or $contractRequirements.live_evidence_claim) {
    throw "Object Contract requirements revision 4 mismatch"
  }
  if ($protocolSessions.project_id -ne "iso.imported.axis" -or [int]$protocolSessions.project_revision -ne 4 -or $protocolSessions.status -ne "valid" -or [int]$protocolSessions.assessment.session_binding_count -ne 1 -or [int]$protocolSessions.assessment.declared_role_count -ne 2 -or [int]$protocolSessions.assessment.message_edge_count -ne 4 -or [int]$protocolSessions.assessment.compatible_edge_count -ne 4 -or [int]$protocolSessions.assessment.issue_count -ne 0 -or $protocolSessions.assessment.capability_observed -or $protocolSessions.assessment.capability_verified -or $protocolSessions.assessment.protocol_executed -or $protocolSessions.server_opens_nic_now -or $protocolSessions.live_evidence_claim) {
    throw "Protocol Contract sessions revision 4 mismatch"
  }
  if ([int]$protocolSessions.assessment.projection_count -ne 2 -or [int]$protocolSessions.assessment.ready_projection_count -ne 2 -or [int]$protocolSessions.assessment.projected_step_count -ne 8 -or [int]$protocolSessions.assessment.monitor_ready_step_count -ne 8 -or -not $protocolSessions.assessment.projection_generated -or $protocolSessions.assessment.monitor_executed -or $protocolSessions.assessment.trace_source_verified) {
    throw "Protocol projection monitor plan revision 4 mismatch"
  }
  if ($protocolMonitor.catalog_status -ne "valid" -or [int]$protocolMonitor.catalog_mapping_count -ne 1 -or $protocolMonitor.mapping_id -ne "axis-control-cia402-axis-authority" -or $protocolMonitor.mapping_plans[0].source_session_prefix -ne "cia402-project-4-session-" -or $protocolMonitor.session_epochs[0].status -ne "not-observed" -or $protocolMonitor.status -ne "not-observed" -or -not $protocolMonitor.static_plan_ready -or [int]$protocolMonitor.mapping_rule_count -ne 9 -or [int]$protocolMonitor.monitor_count -ne 2 -or [int]$protocolMonitor.monitor_sequence -ne 0 -or $protocolMonitor.evaluation_performed -or $protocolMonitor.protocol_executed -or $protocolMonitor.trace_source_verified -or $protocolMonitor.provider_runtime_verified -or $protocolMonitor.live_evidence_claim) {
    throw "Protocol runtime monitor revision 4 mismatch"
  }
  if ($protocolMonitor.adapter_manifest_registry_status -ne "valid" -or [int]$protocolMonitor.adapter_manifest_count -ne 1 -or $protocolMonitor.manifest_id -ne "cia402-deterministic-runtime-adapter" -or $protocolMonitor.manifest_digest -ne $protocolMonitorInitial.manifest_digest) {
    throw "Protocol adapter manifest revision 4 mismatch"
  }
  $incompatibleRunnerBody = @{
    project_id = "iso.imported.axis"
    project_revision = 4
    seed = 77
    variant = "nominal"
    pace_ms = 20
  } | ConvertTo-Json -Compress
  $lines += Invoke-WorkbenchEndpoint -Method Post -Path "/api/runtime/runner/start" -ExpectedStatus 422 -ExpectedText @('"status":"validation-error"', 'deterministic runner requires exactly the fast-cycle task') -Body $incompatibleRunnerBody -ContentType "application/json"
  $lines += "project-lifecycle revisions=1,2,3,4 project_ids=iso.demo.axis,iso.imported.axis library_registry_revision_bound=true run_plan_revision_bound=true project_validation_revision_bound=true capability_matrix_revision_bound=true contract_requirements_revision_bound=true protocol_sessions_revision_bound=true protocol_projection_revision_bound=true protocol_adapter_binding_revision_bound=true protocol_runtime_manifest_revision_bound=true protocol_runtime_monitor_revision_bound=true protocol_runtime_catalog_revision_bound=true declarations=15 bindings=13 validation_issues=0 capability_devices=2 capability_issues=0 object_contract_bindings=1 object_contract_requirements=4 object_contract_issues=0 protocol_sessions=1 protocol_roles=2 protocol_edges=4 protocol_projections=2 protocol_local_steps=8 project_protocol_adapter_bindings=1 protocol_runtime_manifests=1 protocol_runtime_manifest_providers=1 protocol_runtime_adapter_bindings=1 protocol_runtime_catalog_mappings=1 protocol_runtime_mapping_rules=9 protocol_runtime_monitors=2 protocol_monitor_executed=false protocol_issues=0 plan_generated=true runtime_executed=false provider_connected=false runner_active_activation=409 stores_reset=true incompatible_runner=422 live_evidence_claim=false"
} finally {
  Write-Host "smoke phase=cleanup host=$HostName port=$Port pid=$($process.Id)"
  Stop-WorkbenchServer -RootProcess $process -Address $HostName -Port $Port
}

$lines += "schema=isoproject.workbench-backend-api-smoke.v1 status=PASS host=$HostName port=$Port server_stopped=true"
$lines | Set-Content -LiteralPath $summary -Encoding UTF8
$lines
