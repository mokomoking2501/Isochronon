///|
/// Offline PROFINET trace bridge for W5A.

///|
pub fn package_id() -> String {
  "fieldbus_core/profinet_trace_bridge"
}

///|
pub(all) enum ProfinetOfflineStage {
  DcpStage
  EndpointMapperStage
  ConnectStage
  PrmEndStage
  AppReadyStage
  RtExchangeStage
  RecordStage
  AlarmStage
  ReleaseStage
} derive(Eq, Debug)

///|
pub fn ProfinetOfflineStage::label(self : ProfinetOfflineStage) -> String {
  match self {
    DcpStage => "profinet.dcp"
    EndpointMapperStage => "profinet.endpoint_mapper"
    ConnectStage => "profinet.connect"
    PrmEndStage => "profinet.prmend"
    AppReadyStage => "profinet.appready"
    RtExchangeStage => "profinet.rt_exchange"
    RecordStage => "profinet.record"
    AlarmStage => "profinet.alarm"
    ReleaseStage => "profinet.release"
  }
}

///|
pub fn ProfinetOfflineStage::code(self : ProfinetOfflineStage) -> Int {
  match self {
    DcpStage => 1
    EndpointMapperStage => 2
    ConnectStage => 3
    PrmEndStage => 4
    AppReadyStage => 5
    RtExchangeStage => 6
    RecordStage => 7
    AlarmStage => 8
    ReleaseStage => 9
  }
}

///|
pub(all) struct ProfinetOfflineStep {
  stage : ProfinetOfflineStage
  label : String
  direction : @trace.RunDirection
  payload_octets : Int
  delay_ms : Int
  source_package : String
  live_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProfinetOfflineStageSummary {
  stage : ProfinetOfflineStage
  label : String
  step_count : Int
  payload_octets : Int
  source_package : String
  live_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProfinetOfflineTraceBridgeReport {
  stage_count : Int
  trace_event_count : Int
  replay_count : Int
  matched_interactions : Int
  conformance_passes : Bool
  trace_digest : String
  source_scenario_count : Int
  live_rawnet_evidence : Bool
  root_reexported : Bool
} derive(Eq, Debug)

///|
pub fn ProfinetOfflineTraceBridgeReport::passes(
  self : ProfinetOfflineTraceBridgeReport,
) -> Bool {
  self.stage_count == 9 &&
  self.trace_event_count > self.stage_count &&
  self.replay_count == self.trace_event_count &&
  self.conformance_passes &&
  self.matched_interactions == self.trace_event_count &&
  self.source_scenario_count >= 5 &&
  !self.live_rawnet_evidence &&
  !self.root_reexported
}

///|
pub fn profinet_offline_stage_summaries() -> Array[ProfinetOfflineStageSummary] {
  let summaries : Array[ProfinetOfflineStageSummary] = []
  summaries.push(
    stage_summary_from_scenario(
      DcpStage,
      @simulation.fixture_dcp_identify(),
      source_package="mokomoking2501/profinet_master/simulation",
    ),
  )
  summaries.push(
    synthetic_stage_summary(
      EndpointMapperStage,
      step_count=2,
      payload_octets=@rpc.endpoint_mapper_opnum_lookup + @rpc.rpc_udp_port,
      source_package="mokomoking2501/profinet_master/rpc",
    ),
  )
  summaries.push(
    stage_summary_from_scenario(
      ConnectStage,
      @simulation.fixture_rpc_connect(),
      source_package="mokomoking2501/profinet_master/simulation",
    ),
  )
  summaries.push(
    synthetic_stage_summary(
      PrmEndStage,
      step_count=1,
      payload_octets=@record.control_command_prmend,
      source_package="mokomoking2501/profinet_master/record",
    ),
  )
  summaries.push(
    synthetic_stage_summary(
      AppReadyStage,
      step_count=1,
      payload_octets=@record.control_command_application_ready,
      source_package="mokomoking2501/profinet_master/record",
    ),
  )
  summaries.push(
    stage_summary_from_scenario(
      RtExchangeStage,
      @simulation.fixture_io_cyclic(),
      source_package="mokomoking2501/profinet_master/simulation",
    ),
  )
  summaries.push(
    stage_summary_from_scenario(
      RecordStage,
      @simulation.fixture_record_read_im0(),
      source_package="mokomoking2501/profinet_master/simulation",
    ),
  )
  summaries.push(
    stage_summary_from_scenario(
      AlarmStage,
      @simulation.fixture_alarm_pull(),
      source_package="mokomoking2501/profinet_master/simulation",
    ),
  )
  summaries.push(
    synthetic_stage_summary(
      ReleaseStage,
      step_count=1,
      payload_octets=@record.control_command_release,
      source_package="mokomoking2501/profinet_master/record",
    ),
  )
  summaries
}

///|
pub fn profinet_offline_steps() -> Array[ProfinetOfflineStep] {
  let steps : Array[ProfinetOfflineStep] = []
  append_scenario_steps(
    steps,
    DcpStage,
    @simulation.fixture_dcp_identify(),
    source_package="mokomoking2501/profinet_master/simulation",
  )
  append_synthetic_exchange_steps(
    steps,
    EndpointMapperStage,
    tx_payload_octets=@rpc.endpoint_mapper_opnum_lookup,
    rx_payload_octets=@rpc.rpc_udp_port,
    source_package="mokomoking2501/profinet_master/rpc",
  )
  append_scenario_steps(
    steps,
    ConnectStage,
    @simulation.fixture_rpc_connect(),
    source_package="mokomoking2501/profinet_master/simulation",
  )
  append_synthetic_control_step(
    steps,
    PrmEndStage,
    payload_octets=@record.control_command_prmend,
    source_package="mokomoking2501/profinet_master/record",
  )
  append_synthetic_control_step(
    steps,
    AppReadyStage,
    payload_octets=@record.control_command_application_ready,
    source_package="mokomoking2501/profinet_master/record",
  )
  append_scenario_steps(
    steps,
    RtExchangeStage,
    @simulation.fixture_io_cyclic(),
    source_package="mokomoking2501/profinet_master/simulation",
  )
  append_scenario_steps(
    steps,
    RecordStage,
    @simulation.fixture_record_read_im0(),
    source_package="mokomoking2501/profinet_master/simulation",
  )
  append_scenario_steps(
    steps,
    AlarmStage,
    @simulation.fixture_alarm_pull(),
    source_package="mokomoking2501/profinet_master/simulation",
  )
  append_synthetic_control_step(
    steps,
    ReleaseStage,
    payload_octets=@record.control_command_release,
    source_package="mokomoking2501/profinet_master/record",
  )
  steps
}

///|
pub fn profinet_offline_trace_fixture(
  seed? : Int = 501,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    backend_mode=@core.ReplayMode,
    source="profinet-offline",
  )
  let mut time_ns = 0L
  for _, step in profinet_offline_steps() {
    time_ns += Int64::from_int(step.delay_ms) * 1_000_000L + 1L
    let blob_digest = try! recorder.record_text_blob(
      (step.stage.code() * 1000 + step.payload_octets).to_string(),
    )
    ignore(
      try! recorder.record(
        parent_id=None,
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="simulation"),
          ns=time_ns,
        ),
        kind=match step.direction {
          @trace.TxDirection => @trace.TxSubmitted
          @trace.RxDirection => @trace.RxPolled
          @trace.FaultDirection => @trace.FaultDecision
          @trace.MetaDirection | @trace.ProbeDirection =>
            @trace.ScenarioTransition
        },
        backend_mode=@core.ReplayMode,
        lease_id=None,
        blob_digest=Some(blob_digest),
        source="controller",
        medium="profinet.offline",
        channel_id=None,
        direction=step.direction,
        observed_ns=Some(time_ns),
        detail=step.label,
      ),
    )
  }
  try! recorder.finish_committed()
}

///|
pub fn profinet_offline_protocol() -> @protocol_ast.GlobalProtocol {
  let controller = try! @protocol_ast.role(name="controller")
  let device = try! @protocol_ast.role(name="device")
  let interactions : Array[@protocol_ast.Interaction] = []
  for step in profinet_offline_steps() {
    let (from, to) = if step.direction == @trace.TxDirection {
      (controller, device)
    } else {
      (device, controller)
    }
    interactions.push(
      try! @protocol_ast.Interaction::new(
        from~,
        to~,
        label=step.label,
        contract_id=try! @isocontract.ContractId::new(step.stage.label()),
      ),
    )
  }
  try! @protocol_ast.GlobalProtocol::linear(
    protocol_id="ProfinetOfflineStageTrace",
    interactions~,
  )
}

///|
pub fn profinet_offline_contracts() -> @isocontract.ContractSet {
  let contracts : Array[@isocontract.ObjectContract] = []
  for summary in profinet_offline_stage_summaries() {
    contracts.push(
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(summary.stage.label()),
        kind=@isocontract.Event,
        schema=@isocontract.I32Value,
        authority=@isocontract.AnyProducer,
      ),
    )
  }
  try! @isocontract.ContractSet::new(contracts)
}

///|
pub fn profinet_offline_bindings() -> Array[@adapter.ResolvedProviderBinding] {
  let controller = try! @protocol_ast.role(name="controller")
  let device = try! @protocol_ast.role(name="device")
  let bindings : Array[@adapter.ResolvedProviderBinding] = []
  for step in profinet_offline_steps() {
    let duplicate = bindings.any(binding => {
      binding.label() == step.label &&
      binding.direction() == Some(step.direction) &&
      binding.contract_id().value() == step.stage.label()
    })
    if !duplicate {
      bindings.push(
        try! @adapter.ResolvedProviderBinding::new(
          contract_id=try! @isocontract.ContractId::new(step.stage.label()),
          binding_id="profinet.offline." +
            bindings.length().to_string() +
            "." +
            step.label,
          provider_id="provider.profinet-master",
          medium_id="profinet.offline",
          label=step.label,
          direction=step.direction,
          producer=if step.direction == @trace.TxDirection {
            controller
          } else {
            device
          },
          address="offline-stage:" + step.stage.label(),
          codec="profinet.offline-stage-value.v1",
          value_source=@adapter.BlobInteger,
        ),
      )
    }
  }
  bindings
}

///|
pub fn profinet_offline_conformance_verdict(
  seed? : Int = 501,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=profinet_offline_contracts(),
    protocol=profinet_offline_protocol(),
    bindings=profinet_offline_bindings(),
    trace=profinet_offline_trace_fixture(seed~),
  )
}

///|
pub fn profinet_offline_trace_bridge_report(
  seed? : Int = 501,
) -> ProfinetOfflineTraceBridgeReport {
  let trace = profinet_offline_trace_fixture(seed~)
  let verdict = profinet_offline_conformance_verdict(seed~)
  {
    stage_count: profinet_offline_stage_summaries().length(),
    trace_event_count: trace.event_count(),
    replay_count: trace.event_count(),
    matched_interactions: verdict.matched_interaction_count(),
    conformance_passes: verdict.passes(),
    trace_digest: trace.digest().to_hex(),
    source_scenario_count: 5,
    live_rawnet_evidence: false,
    root_reexported: false,
  }
}

///|
fn stage_summary_from_scenario(
  stage : ProfinetOfflineStage,
  scenario : @simulation.ReplayScenario,
  source_package~ : String,
) -> ProfinetOfflineStageSummary {
  {
    stage,
    label: stage.label(),
    step_count: scenario.steps.length(),
    payload_octets: scenario_payload_octets(scenario),
    source_package,
    live_evidence: false,
  }
}

///|
fn synthetic_stage_summary(
  stage : ProfinetOfflineStage,
  step_count~ : Int,
  payload_octets~ : Int,
  source_package~ : String,
) -> ProfinetOfflineStageSummary {
  {
    stage,
    label: stage.label(),
    step_count,
    payload_octets,
    source_package,
    live_evidence: false,
  }
}

///|
fn append_scenario_steps(
  out : Array[ProfinetOfflineStep],
  stage : ProfinetOfflineStage,
  scenario : @simulation.ReplayScenario,
  source_package~ : String,
) -> Unit {
  for step in scenario.steps {
    let direction = replay_direction_to_trace(step.direction)
    out.push({
      stage,
      label: stage.label() + "." + direction.label(),
      direction,
      payload_octets: step.payload.length(),
      delay_ms: step.delay_ms,
      source_package,
      live_evidence: false,
    })
  }
}

///|
fn append_synthetic_exchange_steps(
  out : Array[ProfinetOfflineStep],
  stage : ProfinetOfflineStage,
  tx_payload_octets~ : Int,
  rx_payload_octets~ : Int,
  source_package~ : String,
) -> Unit {
  out.push(
    synthetic_step(
      stage,
      direction=@trace.TxDirection,
      payload_octets=tx_payload_octets,
      source_package~,
    ),
  )
  out.push(
    synthetic_step(
      stage,
      direction=@trace.RxDirection,
      payload_octets=rx_payload_octets,
      source_package~,
    ),
  )
}

///|
fn append_synthetic_control_step(
  out : Array[ProfinetOfflineStep],
  stage : ProfinetOfflineStage,
  payload_octets~ : Int,
  source_package~ : String,
) -> Unit {
  out.push(
    synthetic_step(
      stage,
      direction=@trace.TxDirection,
      payload_octets~,
      source_package~,
    ),
  )
}

///|
fn synthetic_step(
  stage : ProfinetOfflineStage,
  direction~ : @trace.RunDirection,
  payload_octets~ : Int,
  source_package~ : String,
) -> ProfinetOfflineStep {
  {
    stage,
    label: stage.label() + "." + direction.label(),
    direction,
    payload_octets,
    delay_ms: 0,
    source_package,
    live_evidence: false,
  }
}

///|
fn replay_direction_to_trace(
  direction : @simulation.ReplayDirection,
) -> @trace.RunDirection {
  match direction {
    @simulation.Send => @trace.TxDirection
    @simulation.Receive => @trace.RxDirection
  }
}

///|
fn scenario_payload_octets(scenario : @simulation.ReplayScenario) -> Int {
  let mut total = 0
  for step in scenario.steps {
    total += step.payload.length()
  }
  total
}
