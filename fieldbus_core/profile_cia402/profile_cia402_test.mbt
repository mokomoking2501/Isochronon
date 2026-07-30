///|
fn trace_event(
  recorder : @trace.TraceRecorder,
  label : String,
  node_id : String,
  direction : @trace.RunDirection,
  vtime_ns : Int64,
  observed_ns : Int64,
  payload_digest : Int?,
) -> Unit {
  let blob_digest = match payload_digest {
    Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=vtime_ns,
      ),
      kind=match direction {
        @trace.TxDirection => @trace.TxSubmitted
        @trace.RxDirection => @trace.RxPolled
        @trace.FaultDirection => @trace.FaultDecision
        @trace.MetaDirection | @trace.ProbeDirection =>
          @trace.ScenarioTransition
      },
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest~,
      source=node_id,
      medium="trace",
      channel_id=None,
      direction~,
      observed_ns=Some(observed_ns),
      detail=label,
    ),
  )
}

///|
fn cia402_trace() -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=402,
    source="profile-cia402",
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    0L,
    0L,
    Some(0x0006),
  )
  trace_event(
    recorder,
    "cia402.statusword.read",
    "controller",
    @trace.RxDirection,
    10L,
    10L,
    Some(0x0021),
  )
  trace_event(
    recorder,
    "cia402.mode.write",
    "controller",
    @trace.TxDirection,
    20L,
    20L,
    Some(8),
  )
  trace_event(
    recorder,
    "cia402.target_position.write",
    "controller",
    @trace.TxDirection,
    30L,
    30L,
    Some(607_000),
  )
  trace_event(
    recorder,
    "cia402.actual_position.read",
    "controller",
    @trace.RxDirection,
    40L,
    40L,
    Some(606_400),
  )
  trace_event(
    recorder,
    "cia402.fault.detected",
    "controller",
    @trace.RxDirection,
    50L,
    50L,
    Some(1),
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    60L,
    60L,
    Some(0x0080),
  )
  trace_event(
    recorder,
    "cia402.statusword.read",
    "controller",
    @trace.RxDirection,
    70L,
    70L,
    Some(0x0040),
  )
  try! recorder.finish_committed()
}

///|
test "state machine enable fault reset flow" {
  let disabled = @profile_cia402.DriveSwitchOnDisabled::new(axis_id="axis")
  let ready = disabled.shutdown()
  let switched = ready.switch_on()
  let enabled = switched.enable_operation()
  let fault = enabled.fault_detected()
  let reset = fault.fault_reset()
  assert_eq(reset.axis_id, "axis")
  assert_true(
    @profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.Shutdown,
    ).is_accepted(),
  )
  assert_true(
    !@profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.EnableOperation,
    ).is_accepted(),
  )
}

///|
test "statusword decode and controlword constants match cia402 assets" {
  assert_eq(@profile_cia402.cia402_controlword_index, 0x6040U)
  assert_eq(@profile_cia402.cia402_statusword_index, 0x6041U)
  assert_eq(@profile_cia402.cia402_mode_of_operation_index, 0x6060U)
  assert_eq(@profile_cia402.cia402_target_position_index, 0x607AU)
  assert_eq(@profile_cia402.cia402_actual_position_index, 0x6064U)
  assert_true(
    @profile_cia402.decode_statusword(0x0027U)
    is Some(@profile_cia402.OperationEnabled),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x000FU)
    is Some(@profile_cia402.FaultReactionActive),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x0008U) is Some(@profile_cia402.Fault),
  )
  assert_true(
    @profile_cia402.ControlwordCommand::EnableOperation.controlword_value()
    is Some(0x000FU),
  )
}

///|
test "cia402 object contracts and protocol lint" {
  let registry = @profile_cia402.cia402_object_contracts()
  assert_eq(registry.objects.length(), 6)
  assert_true(registry.lint().passes())
  assert_true(registry.objects[0].bindings[0].index is Some(0x6040U))
  assert_true(registry.objects[0].bindings[0].subindex is Some(b'\x00'))
  assert_eq(registry.objects[0].bindings[0].channel, "sdo")
  let protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  assert_true(protocol.lint(registry).passes())
  let projection = protocol.project(@protocol_ast.role(name="controller"))
  assert_eq(projection.steps.length(), 8)
}

///|
test "cia402 trace passes object and protocol monitors" {
  let trace = cia402_trace()
  let registry = @profile_cia402.cia402_object_contracts()
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    trace,
  )
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
  let projection = @profile_cia402.cia402_enable_fault_reset_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
}

///|
test "cia402 object monitor rejects stale controlword" {
  let recorder = @trace.TraceRecorder::fixture(
    seed=403,
    source="profile-cia402-stale",
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    0L,
    2_000_001L,
    Some(0x0006),
  )
  let log = try! recorder.finish_committed()
  let report = @isocontract.ObjectMonitor::new(
    registry=@profile_cia402.cia402_object_contracts(),
  ).check_trace(log)
  assert_true(!report.passes())
}

///|
fn cia402_contracts_yaml_fixture() -> String {
  let text =
    #|object: axis.controlword
    #|kind: command
    #|schema: u16
    #|max_age_ns: 1000000
    #|valid_for_ns: 1000000
    #|authority: controller
    #|timeout_action: hold_last
    #|binding: coe.24640.write,cia402.controlword.write,trace,tx,controller,coe_sdo,index=24640,subindex=0,channel=sdo
    #|---
    #|object: axis.statusword
    #|kind: signal
    #|schema: u16
    #|period_ns: 1000000
    #|max_age_ns: 2000000
    #|authority: read_only
    #|binding: coe.24641.read,cia402.statusword.read,trace,rx,controller,coe_sdo,index=24641,subindex=0,channel=sdo
    #|---
    #|object: axis.mode
    #|kind: command
    #|schema: i8
    #|max_age_ns: 10000000
    #|valid_for_ns: 10000000
    #|authority: controller
    #|timeout_action: hold_last
    #|binding: coe.24672.write,cia402.mode.write,trace,tx,controller,coe_sdo,index=24672,subindex=0,channel=sdo
    #|---
    #|object: axis.target_position
    #|kind: command
    #|schema: i32
    #|max_age_ns: 1000000
    #|valid_for_ns: 1000000
    #|authority: controller
    #|timeout_action: hold_last
    #|binding: coe.24698.write,cia402.target_position.write,trace,tx,controller,ethercat_pdo,index=24698,subindex=0,channel=rxpdo
    #|---
    #|object: axis.actual_position
    #|kind: signal
    #|schema: i32
    #|period_ns: 1000000
    #|max_age_ns: 2000000
    #|authority: read_only
    #|binding: coe.24676.read,cia402.actual_position.read,trace,rx,controller,ethercat_pdo,index=24676,subindex=0,channel=txpdo
    #|---
    #|object: axis.fault
    #|kind: event
    #|schema: bool
    #|max_age_ns: 5000000
    #|authority: read_only
    #|binding: coe.24639.detected,cia402.fault.detected,trace,rx,controller,coe_sdo,index=24639,subindex=0,channel=sdo
  text
}

///|
fn cia402_protocol_json_fixture() -> String {
  let text =
    #|{
    #|  "protocol_id": "CiA402EnableFaultReset",
    #|  "messages": [
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "cia402.controlword.write",
    #|      "object_id": "axis.controlword"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "cia402.statusword.read",
    #|      "object_id": "axis.statusword"
    #|    },
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "cia402.mode.write",
    #|      "object_id": "axis.mode"
    #|    },
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "cia402.target_position.write",
    #|      "object_id": "axis.target_position"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "cia402.actual_position.read",
    #|      "object_id": "axis.actual_position"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "cia402.fault.detected",
    #|      "object_id": "axis.fault"
    #|    },
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "cia402.controlword.write",
    #|      "object_id": "axis.controlword"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "cia402.statusword.read",
    #|      "object_id": "axis.statusword"
    #|    }
    #|  ]
    #|}
  text
}

///|
test "cia402 contract ingest fixture matches typed builder" {
  let loaded = @isocontract.parse_contract_registry_text(
    cia402_contracts_yaml_fixture(),
  )
  let expected = @profile_cia402.cia402_object_contracts()
  assert_eq(loaded.objects.length(), expected.objects.length())
  for index in 0..<expected.objects.length() {
    assert_true(loaded.objects[index] == expected.objects[index])
  }
  assert_true(loaded.lint().passes())
}

///|
test "cia402 protocol ingest fixture matches typed builder" {
  let loaded = @protocol_ast.parse_global_protocol_text(
    cia402_protocol_json_fixture(),
  )
  let expected = @profile_cia402.cia402_enable_fault_reset_protocol()
  assert_eq(loaded.protocol_id, expected.protocol_id)
  assert_eq(loaded.messages.length(), expected.messages.length())
  for index in 0..<expected.messages.length() {
    assert_true(loaded.messages[index] == expected.messages[index])
  }
  assert_true(loaded.lint(@profile_cia402.cia402_object_contracts()).passes())
}
