///|
/// Local zenoh object mirror skeleton for W4A. This package is offline-only:
/// it models keys, contracts, and trace monitor inputs without running zenohd.

///|
pub fn package_id() -> String {
  "fieldbus_core/zenoh_mirror"
}

///|
pub fn zenoh_mirror_medium_id() -> String {
  "zenoh_mirror"
}

///|
pub(all) struct ZenohMirrorCapabilities {
  medium_id : String
  object_mirror : Bool
  protocol_session : Bool
  partitionable : Bool
  bounded_delay : Bool
  total_order_delivery : Bool
  hard_realtime_sink : Bool
  validation_scope : String
} derive(Eq, Debug)

///|
pub fn ZenohMirrorCapabilities::local_non_live() -> ZenohMirrorCapabilities {
  {
    medium_id: zenoh_mirror_medium_id(),
    object_mirror: true,
    protocol_session: false,
    partitionable: true,
    bounded_delay: false,
    total_order_delivery: false,
    hard_realtime_sink: false,
    validation_scope: "offline object mirror; no zenohd, no zenoh-pico, no live transport",
  }
}

///|
pub fn ZenohMirrorCapabilities::is_hard_realtime_evidence(
  self : ZenohMirrorCapabilities,
) -> Bool {
  self.bounded_delay && self.hard_realtime_sink
}

///|
pub(all) enum ZenohMirrorKind {
  SignalMirror
  CommandBuffer
  QueryableMirror
  EventStreamMirror
  LifecycleMirror
} derive(Eq, Debug)

///|
pub fn ZenohMirrorKind::label(self : ZenohMirrorKind) -> String {
  match self {
    SignalMirror => "signal_mirror"
    CommandBuffer => "command_buffer"
    QueryableMirror => "queryable_mirror"
    EventStreamMirror => "event_stream_mirror"
    LifecycleMirror => "lifecycle_mirror"
  }
}

///|
pub(all) struct ZenohCia402Mirror {
  object_id : String
  label : String
  key : String
  mirror_kind : ZenohMirrorKind
  direction : @trace.RunDirection
  source_medium_id : String
  behavior : String
} derive(Eq, Debug)

///|
pub(all) struct ZenohMirrorReport {
  capabilities : ZenohMirrorCapabilities
  object_count : Int
  binding_count : Int
  trace_event_count : Int
  checked_object_facts : Int
  matched_interactions : Int
  hard_realtime_evidence : Bool
  conformance : @isoconformance.ConformanceVerdict
} derive(Debug)

///|
pub fn ZenohMirrorReport::passes(self : ZenohMirrorReport) -> Bool {
  self.conformance.passes() &&
  self.object_count == 6 &&
  self.binding_count == 6 &&
  self.trace_event_count == 11 &&
  self.checked_object_facts == 8 &&
  self.matched_interactions == 8 &&
  !self.hard_realtime_evidence
}

///|
pub fn zenoh_cia402_mirrors(axis_id? : Int = 1) -> Array[ZenohCia402Mirror] {
  [
    mirror_asset(
      object_id="axis.controlword",
      label="cia402.controlword.write",
      key=axis_key(axis_id, "command/controlword"),
      mirror_kind=CommandBuffer,
      direction=@trace.TxDirection,
      behavior="soft command buffer for mirrored 0x6040 controlword; not a hard realtime PDO path",
    ),
    mirror_asset(
      object_id="axis.statusword",
      label="cia402.statusword.read",
      key=axis_key(axis_id, "state/statusword"),
      mirror_kind=SignalMirror,
      direction=@trace.RxDirection,
      behavior="drive statusword mirror for observation and diagnostics",
    ),
    mirror_asset(
      object_id="axis.mode",
      label="cia402.mode.write",
      key=axis_key(axis_id, "command/mode"),
      mirror_kind=CommandBuffer,
      direction=@trace.TxDirection,
      behavior="soft command buffer for mirrored 0x6060 mode of operation",
    ),
    mirror_asset(
      object_id="axis.target_position",
      label="cia402.target_position.write",
      key=axis_key(axis_id, "command/target-position"),
      mirror_kind=CommandBuffer,
      direction=@trace.TxDirection,
      behavior="soft setpoint mirror for supervision; bounded delay is intentionally false",
    ),
    mirror_asset(
      object_id="axis.actual_position",
      label="cia402.actual_position.read",
      key=axis_key(axis_id, "state/actual-position"),
      mirror_kind=SignalMirror,
      direction=@trace.RxDirection,
      behavior="actual position state mirror for observer replay and dashboard use",
    ),
    mirror_asset(
      object_id="axis.fault",
      label="cia402.fault.detected",
      key=axis_key(axis_id, "event/fault"),
      mirror_kind=EventStreamMirror,
      direction=@trace.RxDirection,
      behavior="diagnostic fault event mirror; delivery order is not treated as realtime proof",
    ),
  ]
}

///|
pub fn zenoh_cia402_bindings(
  axis_id? : Int = 1,
) -> Array[@adapter.ResolvedProviderBinding] {
  let bindings : Array[@adapter.ResolvedProviderBinding] = []
  for mirror in zenoh_cia402_mirrors(axis_id~) {
    bindings.push(zenoh_binding(mirror, axis_id))
  }
  bindings
}

///|
pub fn zenoh_cia402_contracts(axis_id? : Int = 1) -> @isocontract.ContractSet {
  ignore(axis_id)
  @profile_cia402.cia402_object_contracts()
}

///|
pub fn zenoh_cia402_protocol() -> @protocol_ast.GlobalProtocol {
  @profile_cia402.cia402_enable_fault_reset_protocol()
}

///|
pub fn zenoh_cia402_trace_fixture(
  axis_id? : Int = 1,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=440 + axis_id,
    source="zenoh-cia402-mirror",
  )
  zenoh_event(
    recorder,
    "zenoh.mirror.session.open",
    @trace.MetaDirection,
    0L,
    None,
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.controlword.write",
    @trace.TxDirection,
    10L,
    Some(0x0006),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.statusword.read",
    @trace.RxDirection,
    20L,
    Some(0x0021),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.mode.write",
    @trace.TxDirection,
    30L,
    Some(0x08),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.target_position.write",
    @trace.TxDirection,
    40L,
    Some(607_000),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.actual_position.read",
    @trace.RxDirection,
    50L,
    Some(606_400),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "zenoh.mirror.diagnostic.partitionable",
    @trace.MetaDirection,
    60L,
    None,
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.fault.detected",
    @trace.RxDirection,
    70L,
    Some(1),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.controlword.write",
    @trace.TxDirection,
    80L,
    Some(0x0080),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "cia402.statusword.read",
    @trace.RxDirection,
    90L,
    Some(0x0040),
    axis_id~,
  )
  zenoh_event(
    recorder,
    "zenoh.mirror.session.close",
    @trace.MetaDirection,
    100L,
    None,
    axis_id~,
  )
  try! recorder.finish_committed()
}

///|
pub fn zenoh_cia402_check_trace(
  trace : @trace.RunTraceArtifact,
  axis_id? : Int = 1,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=zenoh_cia402_contracts(axis_id~),
    protocol=zenoh_cia402_protocol(),
    bindings=zenoh_cia402_bindings(axis_id~),
    trace~,
  )
}

///|
pub fn zenoh_cia402_conformance_verdict(
  axis_id? : Int = 1,
) -> @isoconformance.ConformanceVerdict {
  zenoh_cia402_check_trace(zenoh_cia402_trace_fixture(axis_id~), axis_id~)
}

///|
pub fn zenoh_cia402_mirror_report(axis_id? : Int = 1) -> ZenohMirrorReport {
  let capabilities = ZenohMirrorCapabilities::local_non_live()
  let mirrors = zenoh_cia402_mirrors(axis_id~)
  let bindings = zenoh_cia402_bindings(axis_id~)
  let trace = zenoh_cia402_trace_fixture(axis_id~)
  let conformance = zenoh_cia402_check_trace(trace, axis_id~)
  {
    capabilities,
    object_count: mirrors.length(),
    binding_count: bindings.length(),
    trace_event_count: trace.event_count(),
    checked_object_facts: conformance.checked_object_fact_count(),
    matched_interactions: conformance.matched_interaction_count(),
    hard_realtime_evidence: capabilities.is_hard_realtime_evidence(),
    conformance,
  }
}

///|
fn mirror_asset(
  object_id~ : String,
  label~ : String,
  key~ : String,
  mirror_kind~ : ZenohMirrorKind,
  direction~ : @trace.RunDirection,
  behavior~ : String,
) -> ZenohCia402Mirror {
  {
    object_id,
    label,
    key,
    mirror_kind,
    direction,
    source_medium_id: zenoh_mirror_medium_id(),
    behavior,
  }
}

///|
fn zenoh_binding(
  mirror : ZenohCia402Mirror,
  axis_id : Int,
) -> @adapter.ResolvedProviderBinding {
  let producer = try! @protocol_ast.role(
    name=if mirror.direction == @trace.TxDirection {
      "controller"
    } else {
      "drive"
    },
  )
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @isocontract.ContractId::new(mirror.object_id),
    binding_id="zenoh.axis" + axis_id.to_string() + "." + mirror.object_id,
    provider_id="provider.zenoh",
    medium_id=zenoh_mirror_medium_id(),
    label=mirror.label,
    direction=mirror.direction,
    producer~,
    address=mirror.key,
    codec="zenoh.logical-value.v1",
    value_source=if mirror.object_id == "axis.fault" {
      @adapter.BlobBoolean
    } else {
      @adapter.BlobInteger
    },
  )
}

///|
fn axis_key(axis_id : Int, suffix : String) -> String {
  "cell/axis/" + axis_id.to_string() + "/" + suffix
}

///|
fn zenoh_event(
  recorder : @trace.TraceRecorder,
  label : String,
  direction : @trace.RunDirection,
  time_ns : Int64,
  payload_digest : Int?,
  axis_id~ : Int,
) -> Unit {
  ignore(axis_id)
  let blob_digest = match payload_digest {
    Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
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
      source="controller",
      medium=zenoh_mirror_medium_id(),
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}
