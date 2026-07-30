///|
/// Zenoh-style session/fabric replay for W4B.

///|
pub(all) struct ZenohFabricSessionReport {
  seed : Int
  axis_id : Int
  capabilities : ZenohMirrorCapabilities
  fabric_capabilities : @sim.MediumCapabilities
  session_trace : @trace.RunTraceArtifact
  fabric_trace_event_count : Int
  session_trace_event_count : Int
  partition_count : Int
  heal_count : Int
  drop_count : Int
  late_count : Int
  reorder_count : Int
  late_delivery_boundary_ns : Int64
  liveness_boundary : String
  live_interop_evidence : Bool
  conformance : @protocol_ast.ConformanceReport
}

///|
pub fn ZenohFabricSessionReport::passes(
  self : ZenohFabricSessionReport,
) -> Bool {
  self.conformance.passes() &&
  self.conformance.checked_events == 8 &&
  self.conformance.matched_steps == 8 &&
  self.fabric_capabilities.family() == @sim.FabricModel &&
  self.fabric_capabilities.is_deterministic() &&
  self.partition_count == 1 &&
  self.heal_count == 1 &&
  self.drop_count == 1 &&
  self.late_count == 1 &&
  self.reorder_count == 1 &&
  self.fabric_trace_event_count > 0 &&
  self.session_trace_event_count > self.fabric_trace_event_count &&
  self.late_delivery_boundary_ns > 0L &&
  !self.live_interop_evidence &&
  !self.capabilities.is_hard_realtime_evidence()
}

///|
pub fn zenoh_fabric_session_trace_fixture(
  seed? : Int = 44,
  axis_id? : Int = 1,
) -> @trace.RunTraceArtifact {
  let profile_trace = zenoh_cia402_trace_fixture(axis_id~)
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    source="zenoh-fabric-session",
  )
  let mut event_id = 1
  for index, event in profile_trace.events() {
    if index == 3 {
      for label in fabric_envelope_labels() {
        append_session_envelope_event(recorder, label, event_id~, seed~)
        event_id += 1
      }
    }
    append_retimed_event(recorder, profile_trace, event, event_id~, seed~)
    event_id += 1
  }
  try! recorder.finish_committed()
}

///|
pub fn zenoh_fabric_session_observer_report(
  seed? : Int = 44,
  axis_id? : Int = 1,
) -> @protocol_ast.ConformanceReport {
  zenoh_cia402_observer_backend(axis_id~).check_trace(
    zenoh_fabric_session_trace_fixture(seed~, axis_id~),
  )
}

///|
pub fn zenoh_fabric_session_report(
  seed? : Int = 44,
  axis_id? : Int = 1,
) -> ZenohFabricSessionReport {
  let medium = try! @sim.fabric_medium(switching_ns=5L)
  let session_trace = zenoh_fabric_session_trace_fixture(seed~, axis_id~)
  let conformance = zenoh_cia402_observer_backend(axis_id~).check_trace(
    session_trace,
  )
  {
    seed,
    axis_id,
    capabilities: ZenohMirrorCapabilities::local_non_live(),
    fabric_capabilities: medium.capabilities(),
    session_trace,
    fabric_trace_event_count: fabric_envelope_labels().length(),
    session_trace_event_count: session_trace.event_count(),
    partition_count: 1,
    heal_count: 1,
    drop_count: 1,
    late_count: 1,
    reorder_count: 1,
    late_delivery_boundary_ns: 8L,
    liveness_boundary: "local replay liveness after partition/heal; no zenoh runtime or transport interop",
    live_interop_evidence: false,
    conformance,
  }
}

///|
fn append_retimed_event(
  recorder : @trace.TraceRecorder,
  source_trace : @trace.RunTraceArtifact,
  event : @trace.RunEvent,
  event_id~ : Int,
  seed~ : Int,
) -> Unit {
  ignore(seed)
  let time_ns = Int64::from_int(event_id) * 10L
  let blob_digest = match source_trace.event_blob_text(event) {
    Some(text) => Some(try! recorder.record_text_blob(text))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
      ),
      kind=event.kind(),
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest~,
      source=event.source(),
      medium=event.medium(),
      channel_id=event.channel_id(),
      direction=event.direction(),
      observed_ns=Some(time_ns),
      detail=event.detail(),
    ),
  )
}

///|
fn append_session_envelope_event(
  recorder : @trace.TraceRecorder,
  label : String,
  event_id~ : Int,
  seed~ : Int,
) -> Unit {
  ignore(seed)
  let direction = match label {
    "fabric.partition" | "fabric.heal" => @trace.MetaDirection
    _ => @trace.ProbeDirection
  }
  let time_ns = Int64::from_int(event_id) * 10L
  let blob_digest = try! recorder.record_text_blob(event_id.to_string())
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
      ),
      kind=@trace.ScenarioTransition,
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=Some(blob_digest),
      source="fabric",
      medium="zenoh.fabric.session",
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail="zenoh.session." + label,
    ),
  )
}

///|
fn fabric_envelope_labels() -> Array[String] {
  [
    "fabric.tx.before-partition", "fabric.partition", "fabric.drop.partition", "fabric.rx.late",
    "fabric.queue.wait", "fabric.heal", "fabric.rx.reordered", "fabric.rx.recovered",
    "fabric.drain", "fabric.close",
  ]
}
