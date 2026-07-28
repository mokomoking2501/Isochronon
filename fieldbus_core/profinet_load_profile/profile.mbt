///|
/// Provider-owned PROFINET load fixture over Lockwire's generic Fabric runner.

///|
pub fn package_id() -> String {
  "fieldbus_core/profinet_load_profile"
}

///|
pub(all) struct ProfinetRtLoadTraceReport {
  runtime : @sim.FabricLoadTraceReport
  art_pi_certification_evidence : Bool
} derive(Eq, Debug)

///|
pub fn ProfinetRtLoadTraceReport::passes(
  self : ProfinetRtLoadTraceReport,
) -> Bool {
  self.runtime.passes_offline_boundary() &&
  self.runtime.realtime_event_count >= 2 &&
  self.runtime.background_event_count >= 2 &&
  self.runtime.placeholder_event_count == 1 &&
  !self.art_pi_certification_evidence
}

///|
pub fn profinet_rt_load_profile(seed? : Int = 601) -> @sim.FabricLoadProfile {
  {
    name: "profinet-rt-load-profile-\{normalize_seed(seed)}",
    flows: [
      {
        flow_id: 1,
        source: @core.EndpointId(1),
        target: @core.EndpointId(2),
        label: "profinet.rt.cycle",
        frame_size_octets: 64,
        period_ns: 1_000_000L,
        load_class: @sim.RealtimeCyclicLoad,
      },
      {
        flow_id: 2,
        source: @core.EndpointId(3),
        target: @core.EndpointId(1),
        label: "background.snmp.poll",
        frame_size_octets: 96,
        period_ns: 100_000_000L,
        load_class: @sim.BackgroundBestEffortLoad,
      },
      {
        flow_id: 3,
        source: @core.EndpointId(1),
        target: @core.EndpointId(4),
        label: "background.dcp.identify",
        frame_size_octets: 128,
        period_ns: 500_000_000L,
        load_class: @sim.AcyclicLoad,
      },
      {
        flow_id: 4,
        source: @core.EndpointId(0),
        target: @core.EndpointId(0),
        label: "fabric.netload.placeholder",
        frame_size_octets: 0,
        period_ns: 0L,
        load_class: @sim.PlaceholderLoad,
      },
    ],
    load_semantics: "placeholder-only: provider fixture, not measured network load",
    complete_switched_fabric: false,
    live_measurement_evidence: false,
  }
}

///|
pub fn run_profinet_rt_load_profile(
  seed? : Int = 601,
) -> @sim.FabricLoadProfileRun {
  @sim.run_fabric_load_profile(profinet_rt_load_profile(seed~), seed~)
}

///|
pub fn profinet_rt_load_trace_fixture(seed? : Int = 601) -> @trace.TraceLog {
  @sim.fabric_load_trace_fixture(profinet_rt_load_profile(seed~), seed~)
}

///|
pub fn profinet_rt_load_profile_report(
  seed? : Int = 601,
) -> ProfinetRtLoadTraceReport {
  {
    runtime: @sim.fabric_load_profile_report(
      profinet_rt_load_profile(seed~),
      seed~,
    ),
    art_pi_certification_evidence: false,
  }
}

///|
fn normalize_seed(seed : Int) -> Int {
  if seed < 0 {
    -seed
  } else {
    seed
  }
}
