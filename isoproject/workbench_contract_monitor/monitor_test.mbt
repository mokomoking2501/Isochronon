///|
fn contract_monitor_store_fixture() -> WorkbenchContractMonitorStore {
  workbench_axis_contract_monitor_store(@project.iso_project_fixture())
}

///|
fn runtime_snapshot_fixture() -> @runtime.WorkbenchRuntimeSnapshot {
  let store = @runtime.WorkbenchRuntimeStore::new(
    @project.iso_project_fixture(),
  )
  let response = store.ingest(
    @runtime.WorkbenchRuntimeObservationRequest::make(
      project_id="iso.demo.axis",
      source_id="sim-runner",
      source_kind="simulation",
      source_session_id="session-1",
      source_status="connected",
      sequence=7,
      observed_at_ns="7000000",
      tasks=[
        @runtime.WorkbenchRuntimeTaskInput::make(
          task_id="fast-cycle",
          status="running",
          cycle_count=42,
          last_period_ns="1000000",
          max_jitter_ns="500",
          observation_age_ns="1000",
        ),
      ],
    ),
  )
  if response.status != "accepted" {
    abort("runtime snapshot fixture was not accepted")
  }
  store.snapshot()
}

///|
fn trace_input(
  event_id : Int,
  label : String,
  direction : String,
  node_id? : String = "controller",
  vtime_ns? : String = "0",
  raw_ns? : String = "0",
  payload_digest? : Int,
  parent_id? : Int,
) -> WorkbenchContractTraceEventInput {
  {
    event_id,
    parent_id,
    vtime_ns,
    clock_domain: "sim",
    raw_ns,
    node_id,
    medium_id: "trace",
    channel_id: None,
    direction,
    payload_digest,
    rng_step: event_id,
    seed: 42,
    backend: "sim-native",
    label,
  }
}

///|
fn positive_trace_inputs() -> Array[WorkbenchContractTraceEventInput] {
  [
    trace_input(1, "axis.lifecycle.enable", "tx"),
    trace_input(
      2,
      "axis.statusword.ack",
      "rx",
      vtime_ns="100",
      raw_ns="100",
      payload_digest=10,
      parent_id=1,
    ),
    trace_input(
      3,
      "axis.target_position.command",
      "tx",
      vtime_ns="200",
      raw_ns="200",
      payload_digest=1234,
      parent_id=2,
    ),
    trace_input(
      4,
      "axis.actual_position.signal",
      "rx",
      vtime_ns="300",
      raw_ns="300",
      payload_digest=1200,
      parent_id=3,
    ),
  ]
}

///|
fn contract_trace_request(
  monitor_sequence : Int,
  events : Array[WorkbenchContractTraceEventInput],
  runtime_sequence? : Int = 7,
  source_id? : String = "sim-runner",
  source_session_id? : String = "session-1",
  timeout_actions? : Array[WorkbenchContractTimeoutActionInput] = [],
) -> WorkbenchContractTraceRequest {
  WorkbenchContractTraceRequest::make(
    project_id="iso.demo.axis",
    asset_id="axis-object-contracts",
    source_id~,
    source_session_id~,
    runtime_sequence~,
    monitor_sequence~,
    observed_at_ns=monitor_sequence.to_string() + "000000",
    events~,
    timeout_actions~,
  )
}

///|
fn monitor_response_has_issue(
  response : WorkbenchContractMonitorIngestResponse,
  token : String,
) -> Bool {
  response.issues.any(issue => issue.contains(token))
}

///|
fn object_by_id(
  resource : WorkbenchContractMonitorResource,
  id : String,
) -> WorkbenchObjectContractResource? {
  for object in resource.objects {
    if object.id == id {
      return Some(object)
    }
  }
  None
}

///|
test "contract monitor starts with configured not observed inventory" {
  let store = contract_monitor_store_fixture()
  let resource = store.resource()
  assert_eq(resource.schema, "isoproject.workbench.contract-monitor.v1")
  assert_eq(resource.status, "not-observed")
  assert_eq(resource.project_id, "iso.demo.axis")
  assert_eq(resource.asset_id, "axis-object-contracts")
  assert_eq(resource.object_count, 4)
  assert_eq(resource.monitorable_object_count, 4)
  assert_eq(resource.covered_object_count, 0)
  assert_eq(resource.binding_count, 4)
  assert_true(!resource.runner_reported)
  assert_true(resource.passes_no_live_boundary())
  guard object_by_id(resource, "axis.target_position") is Some(target) else {
    abort("target_position contract missing")
  }
  assert_eq(target.kind, "command")
  assert_eq(target.authority, "producer-role:controller")
  assert_eq(target.timeout_action, "hold_last")
  assert_true(target.max_age_ns == Some("1000000"))
  assert_eq(target.binding_count, 1)
  resource.objects.clear()
  assert_eq(store.resource().object_count, 4)
}

///|
test "full positive trace covers all contracts and passes" {
  let store = contract_monitor_store_fixture()
  let response = store.ingest(
    contract_trace_request(1, positive_trace_inputs()),
    runtime_snapshot_fixture(),
  )
  assert_eq(response.status, "accepted")
  assert_eq(response.http_status, 202)
  assert_true(response.passes_no_live_boundary())
  let resource = store.resource()
  assert_eq(resource.status, "pass")
  assert_eq(resource.trace_event_count, 4)
  assert_eq(resource.matched_trace_event_count, 4)
  assert_eq(resource.checked_event_count, 4)
  assert_eq(resource.covered_object_count, 4)
  assert_eq(resource.uncovered_object_count, 0)
  assert_eq(resource.violation_count, 0)
  assert_eq(resource.timeout_action_evaluation_count, 0)
  assert_true(resource.runner_reported)
  assert_true(resource.evaluation_performed)
  assert_true(resource.passes_no_live_boundary())
}

///|
test "partial trace never becomes a vacuous pass" {
  let store = contract_monitor_store_fixture()
  let request = contract_trace_request(1, [
    trace_input(1, "axis.target_position.command", "tx", payload_digest=12),
  ])
  assert_eq(
    store.ingest(request, runtime_snapshot_fixture()).status,
    "accepted",
  )
  let resource = store.resource()
  assert_eq(resource.status, "partial")
  assert_eq(resource.covered_object_count, 1)
  assert_eq(resource.uncovered_object_count, 3)
  assert_eq(resource.violation_count, 0)
  assert_true(resource.passes_no_live_boundary())
}

///|
test "unbound contract set never becomes a vacuous pass" {
  let store = WorkbenchContractMonitorStore::new(
    @project.iso_project_fixture(),
    asset_id="axis-object-contracts",
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
    bindings=[],
  )
  let request = contract_trace_request(1, [
    trace_input(1, "unmatched.event", "meta"),
  ])
  assert_eq(
    store.ingest(request, runtime_snapshot_fixture()).status,
    "accepted",
  )
  let resource = store.resource()
  assert_eq(resource.monitorable_object_count, 0)
  assert_eq(resource.covered_object_count, 0)
  assert_eq(resource.status, "partial")
  assert_true(resource.passes_no_live_boundary())
}

///|
test "arrival-age violation preserves matched timeout action" {
  let store = contract_monitor_store_fixture()
  let request = contract_trace_request(
    1,
    [
      trace_input(
        9,
        "axis.target_position.command",
        "tx",
        node_id="remote",
        raw_ns="2000001",
        payload_digest=1000001,
      ),
    ],
    timeout_actions=[
      WorkbenchContractTimeoutActionInput::make(
        object_id="axis.target_position",
        trigger_event_id=9,
        action="hold_last",
      ),
    ],
  )
  assert_eq(
    store.ingest(request, runtime_snapshot_fixture()).status,
    "accepted",
  )
  let resource = store.resource()
  assert_eq(resource.status, "fail")
  assert_eq(resource.violation_count, 1)
  assert_true(
    resource.violations.any(violation => violation.kind == "freshness"),
  )
  assert_eq(resource.timeout_action_matched_count, 1)
  assert_eq(resource.timeout_action_missing_count, 0)
  assert_eq(resource.timeout_actions[0].status, "matched")
  assert_eq(resource.timeout_actions[0].expected_action, "hold_last")
  assert_true(resource.passes_no_live_boundary())
}

///|
test "contract view maps missing and orphan actions but not protocol faults" {
  let missing_store = contract_monitor_store_fixture()
  let stale = contract_trace_request(1, [
    trace_input(
      10,
      "axis.target_position.command",
      "tx",
      raw_ns="2000001",
      payload_digest=1,
    ),
  ])
  assert_eq(
    missing_store.ingest(stale, runtime_snapshot_fixture()).status,
    "accepted",
  )
  assert_eq(missing_store.resource().timeout_action_missing_count, 1)
  let orphan_store = contract_monitor_store_fixture()
  let orphan = contract_trace_request(1, positive_trace_inputs(), timeout_actions=[
    WorkbenchContractTimeoutActionInput::make(
      object_id="axis.target_position",
      trigger_event_id=3,
      action="hold_last",
    ),
  ])
  assert_eq(
    orphan_store.ingest(orphan, runtime_snapshot_fixture()).status,
    "accepted",
  )
  assert_eq(orphan_store.resource().timeout_action_orphan_count, 1)
  let fault_store = contract_monitor_store_fixture()
  let after_fault = contract_trace_request(1, [
    trace_input(20, "axis.lifecycle.fault", "fault"),
    trace_input(
      21,
      "axis.target_position.command",
      "tx",
      payload_digest=1,
      parent_id=20,
    ),
  ])
  assert_eq(
    fault_store.ingest(after_fault, runtime_snapshot_fixture()).status,
    "accepted",
  )
  assert_eq(fault_store.resource().violation_count, 0)
}

///|
test "runtime provenance and malformed trace are rejected without mutation" {
  let store = contract_monitor_store_fixture()
  let runtime = runtime_snapshot_fixture()
  let wrong_runtime = contract_trace_request(
    1,
    positive_trace_inputs(),
    runtime_sequence=6,
  )
  let wrong = store.ingest(wrong_runtime, runtime)
  assert_eq(wrong.http_status, 422)
  assert_true(monitor_response_has_issue(wrong, "runtime_sequence"))
  let malformed = contract_trace_request(1, [
    trace_input(1, "axis.lifecycle.enable", "bad", raw_ns="bad"),
    trace_input(
      1,
      "axis.statusword.ack",
      "rx",
      vtime_ns="10",
      raw_ns="9",
      parent_id=99,
    ),
    {
      ..trace_input(2, "axis.actual_position.signal", "rx"),
      clock_domain: "other-clock",
      backend: "native",
      seed: 43,
    },
  ])
  let invalid = store.ingest(malformed, runtime)
  assert_true(monitor_response_has_issue(invalid, "duplicate-event"))
  assert_true(monitor_response_has_issue(invalid, "invalid-direction"))
  assert_true(monitor_response_has_issue(invalid, "invalid-raw-ns"))
  assert_true(monitor_response_has_issue(invalid, "raw-ns-precedes-vtime"))
  assert_true(monitor_response_has_issue(invalid, "parent-must-reference"))
  assert_true(monitor_response_has_issue(invalid, "mixed-clock-domain"))
  assert_true(monitor_response_has_issue(invalid, "mixed-backend-mode"))
  assert_true(monitor_response_has_issue(invalid, "mixed-seed"))
  let duplicate_action = WorkbenchContractTimeoutActionInput::make(
    object_id="axis.target_position",
    trigger_event_id=3,
    action="hold_last",
  )
  let invalid_actions = store.ingest(
    contract_trace_request(1, positive_trace_inputs(), timeout_actions=[
      duplicate_action, duplicate_action,
    ]),
    runtime,
  )
  assert_true(
    monitor_response_has_issue(invalid_actions, "duplicate-timeout-action"),
  )
  assert_eq(store.resource().monitor_sequence, 0)
}

///|
test "provider normalization failure is typed and preserves monitor state" {
  let store = contract_monitor_store_fixture()
  let missing_payload = contract_trace_request(1, [
    trace_input(1, "axis.target_position.command", "tx"),
  ])
  let response = store.ingest(missing_payload, runtime_snapshot_fixture())
  assert_eq(response.status, "normalization-error")
  assert_eq(response.http_status, 422)
  assert_true(monitor_response_has_issue(response, "MissingValue"))
  assert_eq(store.resource().monitor_sequence, 0)
}

///|
test "stale monitor sequence preserves populated resource" {
  let store = contract_monitor_store_fixture()
  let runtime = runtime_snapshot_fixture()
  assert_eq(
    store.ingest(contract_trace_request(2, positive_trace_inputs()), runtime).status,
    "accepted",
  )
  let before = store.resource()
  let stale = store.ingest(
    contract_trace_request(1, [
      trace_input(9, "axis.target_position.command", "tx", payload_digest=1),
    ]),
    runtime,
  )
  assert_eq(stale.status, "stale-sequence")
  assert_eq(stale.http_status, 409)
  assert_true(store.resource() == before)
}

///|
test "trace and timeout action batches are bounded" {
  let store = contract_monitor_store_fixture()
  let events : Array[WorkbenchContractTraceEventInput] = []
  for i in 0..<257 {
    events.push(trace_input(i + 1, "unmatched.event", "meta"))
  }
  let too_many_events = store.ingest(
    contract_trace_request(1, events),
    runtime_snapshot_fixture(),
  )
  assert_true(
    monitor_response_has_issue(too_many_events, "trace-event-capacity-exceeded"),
  )
  let actions : Array[WorkbenchContractTimeoutActionInput] = []
  for i in 0..<65 {
    actions.push(
      WorkbenchContractTimeoutActionInput::make(
        object_id="axis.target_position",
        trigger_event_id=i + 1,
        action="hold_last",
      ),
    )
  }
  let too_many_actions = store.ingest(
    contract_trace_request(1, positive_trace_inputs(), timeout_actions=actions),
    runtime_snapshot_fixture(),
  )
  assert_true(
    monitor_response_has_issue(
      too_many_actions, "timeout-action-capacity-exceeded",
    ),
  )
}

///|
test "contract trace JSON accepts PowerShell null option fields" {
  let text =
    #|{"project_id":"iso.demo.axis","asset_id":"axis-object-contracts","source_id":"sim-runner","source_session_id":"session-1","runtime_sequence":7,"monitor_sequence":1,"observed_at_ns":"1000000","events":[{"event_id":1,"parent_id":null,"vtime_ns":"0","clock_domain":"sim","raw_ns":"0","node_id":"controller","medium_id":"trace","channel_id":null,"direction":"tx","payload_digest":null,"rng_step":1,"seed":42,"backend":"sim-native","label":"axis.lifecycle.enable"}],"timeout_actions":[]}
    #|
  guard workbench_contract_trace_request_from_json(text) is Some(request) else {
    abort("PowerShell compact JSON did not decode")
  }
  assert_eq(request.events.length(), 1)
  assert_true(request.events[0].parent_id is None)
  assert_true(request.events[0].channel_id is None)
  assert_true(request.events[0].payload_digest is None)
  assert_true(
    workbench_contract_trace_request_from_json(request.to_json_text()) ==
    Some(request),
  )
  let invalid = workbench_contract_monitor_invalid_json_response(3)
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.current_monitor_sequence, 3)
  assert_true(invalid.passes_no_live_boundary())
}
