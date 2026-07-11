///|
fn trace_event(
  id : Int,
  label : String,
  node_id : String,
  direction : @trace.TraceDirection,
  vtime_ns : Int64,
  raw_ns : Int64,
  payload_digest : Int?,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id=id,
    parent_id=None,
    vtime=@core.VTime::from_ns(vtime_ns),
    clock_domain="sim",
    raw_ns~,
    node_id~,
    medium_id="trace",
    channel_id=None,
    direction~,
    payload_digest~,
    rng_step=id,
    seed=42,
    backend=@core.SimNative,
    label~,
  )
}

///|
fn positive_axis_trace() -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      1,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      2,
      "axis.statusword.ack",
      "controller",
      @trace.Rx,
      100L,
      100L,
      Some(10),
    ),
  )
  log.append(
    trace_event(
      3,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      200L,
      200L,
      Some(1234),
    ),
  )
  log.append(
    trace_event(
      4,
      "axis.actual_position.signal",
      "controller",
      @trace.Rx,
      300L,
      300L,
      Some(1200),
    ),
  )
  log
}

///|
test "axis authority contracts lint and monitor positive trace" {
  let registry = @isocontract.axis_authority_contracts()
  assert_true(registry.lint().passes())
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    positive_axis_trace(),
  )
  assert_true(report.passes())
  assert_eq(report.checked_events, 4)
}

///|
test "object monitor rejects unauthorized command" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      10,
      "axis.target_position.command",
      "remote",
      @trace.Tx,
      0L,
      0L,
      Some(123),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
test "object monitor rejects stale command" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      11,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      0L,
      2_000_001L,
      Some(123),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
test "object monitor rejects command after fault" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      20,
      "axis.lifecycle.fault",
      "controller",
      @trace.Fault,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      21,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      10L,
      10L,
      Some(1),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
fn stale_target_trace(event_id : Int) -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      event_id,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      0L,
      2_000_001L,
      Some(123),
    ),
  )
  log
}

///|
test "timeout action match preserves original timing violations" {
  let monitor = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  )
  let assessment = monitor.assess_trace(stale_target_trace(30), [
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=30,
      action="hold_last",
    ),
  ])
  assert_eq(assessment.object_report.violations.length(), 2)
  assert_true(
    assessment.object_report.violations.all(fn(violation) {
      violation.kind == @isocontract.TimingViolation
    }),
  )
  assert_eq(assessment.timeout_action_evaluations.length(), 1)
  assert_eq(assessment.timeout_action_matched_count, 1)
  assert_eq(assessment.timeout_action_missing_count, 0)
  assert_true(!assessment.passes())
}

///|
test "timeout action assessment reports missing and mismatch" {
  let monitor = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  )
  let missing = monitor.assess_trace(stale_target_trace(31), [])
  assert_eq(missing.timeout_action_missing_count, 1)
  assert_eq(missing.timeout_action_evaluations[0].expected_action, "hold_last")
  let mismatch = monitor.assess_trace(stale_target_trace(32), [
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=32,
      action="stop",
    ),
  ])
  assert_eq(mismatch.timeout_action_mismatch_count, 1)
  assert_eq(mismatch.timeout_action_evaluations[0].observed_action, "stop")
}

///|
test "timeout action assessment rejects duplicate and orphan observations" {
  let monitor = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  )
  let duplicate = monitor.assess_trace(stale_target_trace(33), [
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=33,
      action="hold_last",
    ),
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=33,
      action="hold_last",
    ),
  ])
  assert_eq(duplicate.timeout_action_duplicate_count, 1)
  assert_eq(duplicate.timeout_action_evaluations[0].observation_count, 2)
  let orphan = monitor.assess_trace(positive_axis_trace(), [
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=3,
      action="hold_last",
    ),
  ])
  assert_true(orphan.object_report.passes())
  assert_eq(orphan.timeout_action_orphan_count, 1)
  assert_true(!orphan.passes())
}

///|
test "deadline compares event age instead of absolute raw time" {
  let contract = @isocontract.ObjectContract::make(
    id="axis.deadline_signal",
    kind=@isocontract.Signal,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(
      max_age_ns=10_000L,
      deadline_ns=1_000L,
    ),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.deadline_signal",
      binding_id="trace.axis.deadline_signal",
      medium_id="trace",
      label="axis.deadline.signal",
      direction=@trace.Rx,
    ),
  )
  let monitor = @isocontract.ObjectMonitor::new(
    registry=@isocontract.ContractRegistry::new().with_object(contract),
  )
  let on_time = @trace.TraceLog::new()
  on_time.append(
    trace_event(
      40,
      "axis.deadline.signal",
      "controller",
      @trace.Rx,
      10_000_000L,
      10_000_500L,
      Some(1),
    ),
  )
  assert_true(monitor.check_trace(on_time).passes())
  let late = @trace.TraceLog::new()
  late.append(
    trace_event(
      41,
      "axis.deadline.signal",
      "controller",
      @trace.Rx,
      10_000_000L,
      10_001_001L,
      Some(1),
    ),
  )
  let report = monitor.check_trace(late)
  assert_true(!report.passes())
  assert_eq(report.violations.length(), 1)
  assert_eq(report.violations[0].reason, "deadline_ns exceeded")
}

///|
test "contract lint rejects empty timeout action" {
  let contract = @isocontract.ObjectContract::make(
    id="axis.empty_timeout_action",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000L),
    safety=@isocontract.SafetyContract::make(
      authority=@isocontract.Role("controller"),
      timeout_action="",
    ),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.empty_timeout_action",
      binding_id="trace.axis.empty_timeout_action",
      medium_id="trace",
      label="axis.empty-timeout.command",
      direction=@trace.Tx,
      authority=@isocontract.Role("controller"),
    ),
  )
  let report = @isocontract.ContractRegistry::new().with_object(contract).lint()
  assert_true(!report.passes())
  assert_true(
    report.issues.any(issue => {
      issue.message == "timeout_action must not be empty"
    }),
  )
}

///|
test "contract lint rejects duplicates and invalid timing" {
  let bad_contract = @isocontract.ObjectContract::make(
    id="axis.target_position",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=-1L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  )
  let registry = @isocontract.ContractRegistry::new()
    .with_object(bad_contract)
    .with_object(bad_contract)
  let report = registry.lint()
  assert_true(!report.passes())
  assert_true(report.issues.length() >= 3)
}

///|
fn axis_contracts_json_fixture() -> String {
  let text =
    #|{
    #|  "objects": [
    #|    {
    #|      "id": "axis.actual_position",
    #|      "kind": "signal",
    #|      "schema": "i32",
    #|      "period_ns": 1000000,
    #|      "max_age_ns": 2000000,
    #|      "authority": "read_only",
    #|      "bindings": [
    #|        {
    #|          "binding_id": "trace.axis.actual_position",
    #|          "medium_id": "trace",
    #|          "label": "axis.actual_position.signal",
    #|          "direction": "rx"
    #|        }
    #|      ]
    #|    },
    #|    {
    #|      "id": "axis.target_position",
    #|      "kind": "command",
    #|      "schema": "i32",
    #|      "max_age_ns": 1000000,
    #|      "valid_for_ns": 1000000,
    #|      "authority": "controller",
    #|      "min_payload_digest": 0,
    #|      "max_payload_digest": 1000000,
    #|      "timeout_action": "hold_last",
    #|      "bindings": [
    #|        {
    #|          "binding_id": "trace.axis.target_position",
    #|          "medium_id": "trace",
    #|          "label": "axis.target_position.command",
    #|          "direction": "tx",
    #|          "authority": "controller"
    #|        }
    #|      ]
    #|    },
    #|    {
    #|      "id": "axis.statusword",
    #|      "kind": "signal",
    #|      "schema": "u16",
    #|      "period_ns": 1000000,
    #|      "max_age_ns": 2000000,
    #|      "authority": "read_only",
    #|      "bindings": [
    #|        {
    #|          "binding_id": "trace.axis.statusword",
    #|          "medium_id": "trace",
    #|          "label": "axis.statusword.ack",
    #|          "direction": "rx"
    #|        }
    #|      ]
    #|    },
    #|    {
    #|      "id": "axis.lifecycle",
    #|      "kind": "lifecycle",
    #|      "schema": "state",
    #|      "max_age_ns": 5000000,
    #|      "authority": "controller",
    #|      "bindings": [
    #|        {
    #|          "binding_id": "trace.axis.lifecycle.enable",
    #|          "medium_id": "trace",
    #|          "label": "axis.lifecycle.enable",
    #|          "direction": "tx",
    #|          "authority": "controller"
    #|        },
    #|        {
    #|          "binding_id": "trace.axis.lifecycle.fault",
    #|          "medium_id": "trace",
    #|          "label": "axis.lifecycle.fault",
    #|          "direction": "fault"
    #|        }
    #|      ]
    #|    }
    #|  ]
    #|}
  text
}

///|
fn axis_contracts_yaml_fixture() -> String {
  let text =
    #|object: axis.actual_position
    #|kind: signal
    #|schema: i32
    #|period_ns: 1000000
    #|max_age_ns: 2000000
    #|authority: read_only
    #|binding: trace.axis.actual_position,axis.actual_position.signal,trace,rx,any,trace_label
    #|---
    #|object: axis.target_position
    #|kind: command
    #|schema: i32
    #|max_age_ns: 1000000
    #|valid_for_ns: 1000000
    #|authority: controller
    #|min_payload_digest: 0
    #|max_payload_digest: 1000000
    #|timeout_action: hold_last
    #|binding: trace.axis.target_position,axis.target_position.command,trace,tx,controller,trace_label
    #|---
    #|object: axis.statusword
    #|kind: signal
    #|schema: u16
    #|period_ns: 1000000
    #|max_age_ns: 2000000
    #|authority: read_only
    #|binding: trace.axis.statusword,axis.statusword.ack,trace,rx,any,trace_label
    #|---
    #|object: axis.lifecycle
    #|kind: lifecycle
    #|schema: state
    #|max_age_ns: 5000000
    #|authority: controller
    #|binding: trace.axis.lifecycle.enable,axis.lifecycle.enable,trace,tx,controller,trace_label
    #|binding: trace.axis.lifecycle.fault,axis.lifecycle.fault,trace,fault,any,trace_label
  text
}

///|
fn assert_axis_registry_equivalent(
  loaded : @isocontract.ContractRegistry,
) -> Unit raise {
  let expected = @isocontract.axis_authority_contracts()
  assert_eq(loaded.objects.length(), expected.objects.length())
  for index in 0..<expected.objects.length() {
    assert_true(loaded.objects[index] == expected.objects[index])
  }
  assert_true(loaded.lint().passes())
}

///|
fn lint_has_message(
  report : @isocontract.ContractLintReport,
  message : String,
) -> Bool {
  let mut found = false
  for issue in report.issues {
    if issue.message == message {
      found = true
    }
  }
  found
}

///|
test "contract ingest loads axis JSON fixture equivalent to typed builder" {
  let loaded = @isocontract.parse_contract_registry_json(
    axis_contracts_json_fixture(),
  )
  assert_axis_registry_equivalent(loaded)
}

///|
test "contract ingest loads axis YAML fixture equivalent to typed builder" {
  let loaded = @isocontract.parse_contract_registry_yaml(
    axis_contracts_yaml_fixture(),
  )
  assert_axis_registry_equivalent(loaded)
}

///|
test "contract ingest text auto-detects JSON and YAML fixtures" {
  assert_axis_registry_equivalent(
    @isocontract.parse_contract_registry_text(axis_contracts_json_fixture()),
  )
  assert_axis_registry_equivalent(
    @isocontract.parse_contract_registry_text(axis_contracts_yaml_fixture()),
  )
}

///|
test "contract ingest parses structured binding JSON fields" {
  let text =
    #|{
    #|  "objects": [
    #|    {
    #|      "id": "axis.controlword",
    #|      "kind": "command",
    #|      "schema": "u16",
    #|      "valid_for_ns": 1000000,
    #|      "authority": "controller",
    #|      "bindings": [
    #|        {
    #|          "binding_id": "coe.24640.write",
    #|          "medium_id": "trace",
    #|          "label": "cia402.controlword.write",
    #|          "direction": "tx",
    #|          "kind": "coe_sdo",
    #|          "index": 24640,
    #|          "subindex": 0,
    #|          "channel": "sdo",
    #|          "authority": "controller"
    #|        }
    #|      ]
    #|    }
    #|  ]
    #|}
  let registry = @isocontract.parse_contract_registry_json(text)
  assert_true(registry.lint().passes())
  let binding = registry.objects[0].bindings[0]
  assert_true(binding.index is Some(0x6040U))
  assert_true(binding.subindex is Some(b'\x00'))
  assert_eq(binding.channel, "sdo")
}

///|
test "contract timing clock requirement defaults and parses explicitly" {
  assert_true(
    @isocontract.TimingContract::make().clock_requirement
    is @isocontract.AnyClock,
  )
  let json =
    #|{"objects":[{"id":"clocked.signal","kind":"signal","schema":"i32","max_age_ns":1000,"clock_requirement":"physical","bindings":[{"binding_id":"trace.clocked.signal","label":"clocked.signal","direction":"rx"}]}]}
  let parsed = @isocontract.parse_contract_registry_json(json)
  assert_true(
    parsed.objects[0].timing.clock_requirement is @isocontract.PhysicalClock,
  )
  let yaml =
    #|object: clocked.signal
    #|kind: signal
    #|schema: i32
    #|max_age_ns: 1000
    #|clock_requirement: physical
    #|binding: trace.clocked.signal,clocked.signal,trace,rx
  let parsed_yaml = @isocontract.parse_contract_registry_yaml(yaml)
  assert_true(
    parsed_yaml.objects[0].timing.clock_requirement
    is @isocontract.PhysicalClock,
  )
  let invalid = json.replace(old="\"physical\"", new="\"wall-clock\"")
  assert_eq(contract_parse_error(invalid), "clock_requirement:wall-clock")
}

///|
fn contract_parse_error(text : String) -> String {
  let _ = @isocontract.parse_contract_registry_json(text) catch {
    @isocontract.ContractIngestError::InvalidField(field, value) =>
      return field + ":" + value
    @isocontract.ContractIngestError::MissingField(field) =>
      return "missing:" + field
    @isocontract.ContractIngestError::ParseFailed(message) =>
      return "parse:" + message
  }
  "none"
}

///|
test "contract registry copy is defensive" {
  let original = @isocontract.axis_authority_contracts()
  let copied = original.copy()
  copied.objects[0].bindings.clear()
  copied.objects.clear()
  assert_eq(original.objects.length(), 4)
  assert_eq(original.objects[0].bindings.length(), 1)
}

///|
test "contract ingest rejects bad schema" {
  let bad =
    #|object: axis.bad
    #|kind: signal
    #|schema: not_a_schema
  let result : Result[@isocontract.ContractRegistry, Error] = Result::Ok(
    @isocontract.parse_contract_registry_yaml(bad),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(@isocontract.ContractIngestError::InvalidField(_, _)) else {
    fail("expected invalid schema ingest error")
  }
}

///|
test "contract ingest lint reports duplicate object id" {
  let duplicate =
    #|object: axis.duplicate
    #|kind: signal
    #|schema: i32
    #|---
    #|object: axis.duplicate
    #|kind: signal
    #|schema: i32
  let report = @isocontract.parse_contract_registry_yaml(duplicate).lint()
  assert_true(!report.passes())
  assert_eq(report.issues[0].message, "duplicate object id")
}

///|
test "contract ingest lint reports unknown binding target" {
  let bad_binding =
    #|object: axis.actual_position
    #|kind: signal
    #|schema: i32
    #|binding: trace.axis.actual_position,axis.actual_position.signal,trace,rx,any,trace_label,axis.missing
  let report = @isocontract.parse_contract_registry_yaml(bad_binding).lint()
  assert_true(!report.passes())
  assert_true(lint_has_message(report, "binding references unknown object"))
}

///|
test "contract ingest lint reports read only command" {
  let bad_authority =
    #|object: axis.command
    #|kind: command
    #|schema: i32
    #|authority: read_only
  let report = @isocontract.parse_contract_registry_yaml(bad_authority).lint()
  assert_true(!report.passes())
  assert_true(lint_has_message(report, "command object cannot be read_only"))
}

///|
test "contract lint accepts structured coe pdo canopen sdo zenoh and modbus bindings" {
  let controller = @isocontract.Role("controller")
  let command = @isocontract.ObjectContract::make(
    id="axis.controlword",
    kind=@isocontract.Command,
    schema=@isocontract.U16,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(authority=controller),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.controlword",
      binding_id="coe.24640.write",
      medium_id="trace",
      label="cia402.controlword.write",
      direction=@trace.Tx,
      kind=@isocontract.CoeSdo,
      index=0x6040U,
      subindex=b'\x00',
      channel="sdo",
      authority=controller,
    ),
  )
  let ethercat_signal = @isocontract.ObjectContract::make(
    id="axis.actual_position",
    kind=@isocontract.Signal,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=2_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.actual_position",
      binding_id="pdo.24676.read",
      medium_id="trace",
      label="cia402.actual_position.read",
      direction=@trace.Rx,
      kind=@isocontract.EtherCatPdo,
      index=0x6064U,
      subindex=b'\x00',
      channel="txpdo",
    ),
  )
  let canopen_signal = @isocontract.ObjectContract::make(
    id="axis.canopen_actual",
    kind=@isocontract.Signal,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=2_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.canopen_actual",
      binding_id="pdo.6064.read",
      medium_id="trace",
      label="canopen.actual_position.read",
      direction=@trace.Rx,
      kind=@isocontract.CanopenPdo,
      index=0x6064U,
      subindex=b'\x00',
      channel="tpdo1",
    ),
  )
  let canopen_mode = @isocontract.ObjectContract::make(
    id="axis.canopen_mode",
    kind=@isocontract.Command,
    schema=@isocontract.I8,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(authority=controller),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.canopen_mode",
      binding_id="sdo.6060.write",
      medium_id="trace",
      label="canopen.mode.write",
      direction=@trace.Tx,
      kind=@isocontract.CanopenSdo,
      index=0x6060U,
      subindex=b'\x00',
      channel="sdo-download",
      authority=controller,
    ),
  )
  let event = @isocontract.ObjectContract::make(
    id="axis.fault",
    kind=@isocontract.Event,
    schema=@isocontract.Bool,
    timing=@isocontract.TimingContract::make(max_age_ns=5_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.fault",
      binding_id="zenoh.axis.fault",
      medium_id="trace",
      label="axis.fault.detected",
      direction=@trace.Fault,
      kind=@isocontract.ZenohKey,
      key="cell/axis/fault",
    ),
  )
  let modbus_parameter = @isocontract.ObjectContract::make(
    id="axis.modbus_parameter",
    kind=@isocontract.Query,
    schema=@isocontract.U16,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.modbus_parameter",
      binding_id="modbus.parameter",
      medium_id="trace",
      label="modbus.holding.parameter.query",
      direction=@trace.Rx,
      kind=@isocontract.ModbusRegister,
      index=0x0010U,
      channel="holding_register",
    ),
  )
  let report = @isocontract.ContractRegistry::new()
    .with_object(command)
    .with_object(ethercat_signal)
    .with_object(canopen_signal)
    .with_object(canopen_mode)
    .with_object(event)
    .with_object(modbus_parameter)
    .lint()
  assert_true(report.passes())
}

///|
test "contract lint rejects malformed binding primitives" {
  let coe = @isocontract.ObjectContract::make(
    id="axis.query",
    kind=@isocontract.Query,
    schema=@isocontract.Text,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.query",
      binding_id="coe.missing",
      medium_id="trace",
      label="axis.query",
      kind=@isocontract.CoeSdo,
    ),
  )
  let pdo = @isocontract.ObjectContract::make(
    id="axis.signal",
    kind=@isocontract.Signal,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=2_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.signal",
      binding_id="pdo.missing_channel",
      medium_id="trace",
      label="axis.signal",
      direction=@trace.Rx,
      kind=@isocontract.EtherCatPdo,
      index=0x6064U,
      subindex=b'\x00',
    ),
  )
  let canopen_sdo = @isocontract.ObjectContract::make(
    id="axis.canopen_query",
    kind=@isocontract.Query,
    schema=@isocontract.Text,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.canopen_query",
      binding_id="canopen.sdo.missing",
      medium_id="trace",
      label="axis.canopen_query",
      kind=@isocontract.CanopenSdo,
    ),
  )
  let key = @isocontract.ObjectContract::make(
    id="axis.event",
    kind=@isocontract.Event,
    schema=@isocontract.Bool,
    timing=@isocontract.TimingContract::make(max_age_ns=5_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.event",
      binding_id="zenoh.missing_key",
      medium_id="trace",
      label="axis.event",
      direction=@trace.Fault,
      kind=@isocontract.ZenohKey,
    ),
  )
  let modbus_register = @isocontract.ObjectContract::make(
    id="axis.modbus_query",
    kind=@isocontract.Query,
    schema=@isocontract.U16,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.modbus_query",
      binding_id="modbus.missing",
      medium_id="trace",
      label="axis.modbus_query",
      kind=@isocontract.ModbusRegister,
    ),
  )
  let report = @isocontract.ContractRegistry::new()
    .with_object(coe)
    .with_object(pdo)
    .with_object(canopen_sdo)
    .with_object(key)
    .with_object(modbus_register)
    .lint()
  assert_true(lint_has_message(report, "coe_sdo binding requires index"))
  assert_true(lint_has_message(report, "coe_sdo binding requires subindex"))
  assert_true(lint_has_message(report, "ethercat_pdo binding requires channel"))
  assert_true(lint_has_message(report, "canopen_sdo binding requires index"))
  assert_true(lint_has_message(report, "canopen_sdo binding requires subindex"))
  assert_true(lint_has_message(report, "canopen_sdo binding requires channel"))
  assert_true(lint_has_message(report, "zenoh_key binding requires key"))
  assert_true(
    lint_has_message(report, "modbus_register binding requires index"),
  )
  assert_true(
    lint_has_message(report, "modbus_register binding requires channel"),
  )
}

///|
test "contract lint rejects object type direction authority freshness and deadline issues" {
  let controller = @isocontract.Role("controller")
  let wrong_command_direction = @isocontract.ObjectContract::make(
    id="axis.command_direction",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(authority=controller),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.command_direction",
      binding_id="trace.command_direction",
      medium_id="trace",
      label="axis.command_direction",
      direction=@trace.Rx,
    ),
  )
  let missing_authority = @isocontract.ObjectContract::make(
    id="axis.command_authority",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.command_authority",
      binding_id="trace.command_authority",
      medium_id="trace",
      label="axis.command_authority",
      direction=@trace.Tx,
    ),
  )
  let missing_command_deadline = @isocontract.ObjectContract::make(
    id="axis.command_deadline",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(authority=controller),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.command_deadline",
      binding_id="trace.command_deadline",
      medium_id="trace",
      label="axis.command_deadline",
      direction=@trace.Tx,
    ),
  )
  let stale_signal = @isocontract.ObjectContract::make(
    id="axis.signal_freshness",
    kind=@isocontract.Signal,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.signal_freshness",
      binding_id="trace.signal_freshness",
      medium_id="trace",
      label="axis.signal_freshness",
      direction=@trace.Tx,
    ),
  )
  let undated_event = @isocontract.ObjectContract::make(
    id="axis.event_deadline",
    kind=@isocontract.Event,
    schema=@isocontract.Bool,
    timing=@isocontract.TimingContract::empty(),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.event_deadline",
      binding_id="trace.event_deadline",
      medium_id="trace",
      label="axis.event_deadline",
      direction=@trace.Tx,
    ),
  )
  let report = @isocontract.ContractRegistry::new()
    .with_object(wrong_command_direction)
    .with_object(missing_authority)
    .with_object(missing_command_deadline)
    .with_object(stale_signal)
    .with_object(undated_event)
    .lint()
  assert_true(lint_has_message(report, "command binding direction must be tx"))
  assert_true(
    lint_has_message(report, "command object requires explicit authority"),
  )
  assert_true(
    lint_has_message(
      report, "command object requires valid_for_ns or deadline_ns",
    ),
  )
  assert_true(lint_has_message(report, "signal object requires max_age_ns"))
  assert_true(lint_has_message(report, "signal binding direction must be rx"))
  assert_true(
    lint_has_message(report, "event object requires max_age_ns or deadline_ns"),
  )
  assert_true(
    lint_has_message(report, "event binding direction must be rx or fault"),
  )
}
