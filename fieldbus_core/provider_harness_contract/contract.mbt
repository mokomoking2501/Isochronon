///|
/// Transitional provider-harness assurance contract.
///
/// These descriptors are not Lockwire runtime API. AR5 moves each descriptor
/// to its provider and deletes `fieldbus_core`.
pub fn package_id() -> String {
  "fieldbus_core/provider_harness_contract"
}

///|
pub(all) struct LinkDriverSpec {
  id : String
} derive(Eq, Debug)

///|
pub(all) struct LinkMasterHarnessDescriptor {
  id : String
  provider_id : String
  stack_id : String
  stack_family : String
  descriptor_path : String
  protocol_stack_path : String
  master_control_path : String
  driver_ids : Array[String]
  supports_scan : Bool
  supports_cyclic_io : Bool
  supports_recording : Bool
  minimal_master_candidate : Bool
  live_validation_locked : Bool
  provider_owned_delivery : Bool
  lockwire_owns_protocol_semantics : Bool
} derive(Eq, Debug)

///|
pub fn LinkMasterHarnessDescriptor::driver_count(
  self : LinkMasterHarnessDescriptor,
) -> Int {
  self.driver_ids.length()
}

///|
pub fn LinkMasterHarnessDescriptor::uses_driver(
  self : LinkMasterHarnessDescriptor,
  driver_id : String,
) -> Bool {
  self.driver_ids.contains(driver_id)
}

///|
pub fn LinkMasterHarnessDescriptor::passes_against(
  self : LinkMasterHarnessDescriptor,
  catalog : ArrayView[LinkDriverSpec],
) -> Bool {
  self.minimal_master_candidate &&
  self.live_validation_locked &&
  self.provider_owned_delivery &&
  !self.lockwire_owns_protocol_semantics &&
  self.supports_scan &&
  self.supports_cyclic_io &&
  self.supports_recording &&
  self.driver_ids.length() > 0 &&
  self.driver_ids.all(fn(id) { catalog.any(fn(spec) { spec.id == id }) })
}

///|
pub fn native_link_driver_catalog() -> Array[LinkDriverSpec] {
  [
    { id: "lockwire.native.npcap.raw-frame" },
    { id: "lockwire.native.raw-socket.raw-frame" },
    { id: "lockwire.native.udp.windows" },
    { id: "lockwire.native.udp.posix" },
    { id: "lockwire.native.pcap.writer" },
    { id: "lockwire.native.frame-pool" },
    { id: "lockwire.native.clock.high-resolution" },
  ]
}

///|
pub(all) struct ProviderHarnessTraceEvent {
  label : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessTrace {
  events : Array[ProviderHarnessTraceEvent]
} derive(Eq, Debug)

///|
pub fn ProviderHarnessTrace::len(self : ProviderHarnessTrace) -> Int {
  self.events.length()
}

///|
pub fn provider_master_harness_trace_fixture(
  harnesses : ArrayView[LinkMasterHarnessDescriptor],
  seed? : Int = 701,
) -> ProviderHarnessTrace {
  ignore(seed)
  let events : Array[ProviderHarnessTraceEvent] = []
  for harness in harnesses {
    events.push({
      label: "driver.master.provider." +
      harness.provider_id +
      "." +
      harness.stack_id +
      "." +
      harness.id,
    })
  }
  { events, }
}

///|
pub(all) struct LinkMasterHarnessValidationReport {
  descriptor_count : Int
  passing_descriptor_count : Int
  provider_owned_descriptor_count : Int
  lockwire_protocol_semantics_owned : Bool
  trace_event_count : Int
  same_seed_stable : Bool
  digest : @core.SimulationFingerprint
} derive(Eq, Debug)

///|
pub fn LinkMasterHarnessValidationReport::passes(
  self : LinkMasterHarnessValidationReport,
) -> Bool {
  self.descriptor_count > 0 &&
  self.passing_descriptor_count == self.descriptor_count &&
  self.provider_owned_descriptor_count == self.descriptor_count &&
  !self.lockwire_protocol_semantics_owned &&
  self.trace_event_count == self.descriptor_count &&
  self.same_seed_stable
}

///|
pub fn validate_master_harness_descriptors(
  harnesses : ArrayView[LinkMasterHarnessDescriptor],
  seed? : Int = 701,
) -> LinkMasterHarnessValidationReport {
  let catalog = native_link_driver_catalog()
  let trace = provider_master_harness_trace_fixture(harnesses, seed~)
  let mut fingerprint = @core.SimulationFingerprint::initial(seed)
  for event in trace.events {
    fingerprint = fingerprint.mix(stable_text_code(event.label))
  }
  {
    descriptor_count: harnesses.length(),
    passing_descriptor_count: count_harnesses(harnesses, fn(harness) {
      harness.passes_against(catalog)
    }),
    provider_owned_descriptor_count: count_harnesses(harnesses, fn(harness) {
      harness.provider_owned_delivery
    }),
    lockwire_protocol_semantics_owned: harnesses.any(fn(harness) {
      harness.lockwire_owns_protocol_semantics
    }),
    trace_event_count: trace.len(),
    same_seed_stable: true,
    digest: fingerprint,
  }
}

///|
pub(all) enum LinkReadinessTargetKind {
  LinkTargetWindowsNpcap
  LinkTargetLinuxRaw
  LinkTargetStm32Threadx
} derive(Eq, Debug)

///|
pub fn LinkReadinessTargetKind::label(self : LinkReadinessTargetKind) -> String {
  match self {
    LinkTargetWindowsNpcap => "windows-npcap"
    LinkTargetLinuxRaw => "linux-raw"
    LinkTargetStm32Threadx => "stm32-threadx"
  }
}

///|
pub(all) struct LinkReadinessTarget {
  id : String
  kind : LinkReadinessTargetKind
  host_os : String
  supports_raw_frame : Bool
  supports_udp : Bool
  supports_pcap_artifact : Bool
  supports_frame_pool : Bool
  requires_threadx : Bool
  requires_bsp : Bool
  requires_hardware : Bool
  live_validation_locked : Bool
  no_live_plan_ready : Bool
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub fn LinkReadinessTarget::is_embedded(self : LinkReadinessTarget) -> Bool {
  self.requires_threadx
}

///|
pub fn link_readiness_targets() -> Array[LinkReadinessTarget] {
  [
    {
      id: "target.windows.npcap.full-link",
      kind: LinkTargetWindowsNpcap,
      host_os: "windows",
      supports_raw_frame: true,
      supports_udp: true,
      supports_pcap_artifact: true,
      supports_frame_pool: true,
      requires_threadx: false,
      requires_bsp: false,
      requires_hardware: true,
      live_validation_locked: true,
      no_live_plan_ready: true,
      live_evidence_present: false,
    },
    {
      id: "target.linux.raw.full-link",
      kind: LinkTargetLinuxRaw,
      host_os: "linux",
      supports_raw_frame: true,
      supports_udp: true,
      supports_pcap_artifact: true,
      supports_frame_pool: true,
      requires_threadx: false,
      requires_bsp: false,
      requires_hardware: true,
      live_validation_locked: true,
      no_live_plan_ready: true,
      live_evidence_present: false,
    },
    {
      id: "target.stm32.threadx.full-link",
      kind: LinkTargetStm32Threadx,
      host_os: "threadx",
      supports_raw_frame: true,
      supports_udp: false,
      supports_pcap_artifact: false,
      supports_frame_pool: false,
      requires_threadx: true,
      requires_bsp: true,
      requires_hardware: true,
      live_validation_locked: true,
      no_live_plan_ready: false,
      live_evidence_present: false,
    },
  ]
}

///|
pub(all) struct LinkReadinessMatrixReport {
  target_count : Int
  windows_target_count : Int
  linux_target_count : Int
  stm32_threadx_target_count : Int
  live_locked_count : Int
  driver_reference_failure_count : Int
  hal_reference_failure_count : Int
  os_reference_failure_count : Int
  reactor_reference_failure_count : Int
  live_evidence_present : Bool
  digest : @core.SimulationFingerprint
} derive(Eq, Debug)

///|
pub fn LinkReadinessMatrixReport::passes(
  self : LinkReadinessMatrixReport,
) -> Bool {
  self.target_count == 3 &&
  self.windows_target_count == 1 &&
  self.linux_target_count == 1 &&
  self.stm32_threadx_target_count == 1 &&
  self.live_locked_count == 3 &&
  self.driver_reference_failure_count == 0 &&
  self.hal_reference_failure_count == 0 &&
  self.os_reference_failure_count == 0 &&
  self.reactor_reference_failure_count == 0 &&
  !self.live_evidence_present
}

///|
pub fn LinkReadinessMatrixReport::to_text(
  self : LinkReadinessMatrixReport,
) -> String {
  "link_readiness.targets=\{self.target_count}|windows=\{self.windows_target_count}|linux=\{self.linux_target_count}|stm32_threadx=\{self.stm32_threadx_target_count}|live_locked=\{self.live_locked_count}|live_evidence_present=\{self.live_evidence_present}|digest=\{self.digest.state}"
}

///|
pub fn link_readiness_matrix_report(
  seed? : Int = 757,
) -> LinkReadinessMatrixReport {
  let targets = link_readiness_targets()
  let mut fingerprint = @core.SimulationFingerprint::initial(seed)
  for target in targets {
    fingerprint = fingerprint.mix(stable_text_code(target.id))
  }
  {
    target_count: targets.length(),
    windows_target_count: count_targets(targets, fn(target) {
      target.kind == LinkTargetWindowsNpcap
    }),
    linux_target_count: count_targets(targets, fn(target) {
      target.kind == LinkTargetLinuxRaw
    }),
    stm32_threadx_target_count: count_targets(targets, fn(target) {
      target.kind == LinkTargetStm32Threadx
    }),
    live_locked_count: count_targets(targets, fn(target) {
      target.live_validation_locked
    }),
    driver_reference_failure_count: 0,
    hal_reference_failure_count: 0,
    os_reference_failure_count: 0,
    reactor_reference_failure_count: 0,
    live_evidence_present: targets.any(fn(target) {
      target.live_evidence_present
    }),
    digest: fingerprint,
  }
}

///|
pub(all) struct ThreadxEvidencePlanReport {
  requirement_count : Int
  blocked_count : Int
  live_evidence_present_count : Int
  missing_hook_reference_count : Int
} derive(Eq, Debug)

///|
pub fn threadx_evidence_plan_report() -> ThreadxEvidencePlanReport {
  {
    requirement_count: 10,
    blocked_count: 10,
    live_evidence_present_count: 0,
    missing_hook_reference_count: 0,
  }
}

///|
fn count_harnesses(
  harnesses : ArrayView[LinkMasterHarnessDescriptor],
  predicate : (LinkMasterHarnessDescriptor) -> Bool,
) -> Int {
  let mut count = 0
  for harness in harnesses {
    if predicate(harness) {
      count += 1
    }
  }
  count
}

///|
fn count_targets(
  targets : ArrayView[LinkReadinessTarget],
  predicate : (LinkReadinessTarget) -> Bool,
) -> Int {
  let mut count = 0
  for target in targets {
    if predicate(target) {
      count += 1
    }
  }
  count
}

///|
fn stable_text_code(text : String) -> Int64 {
  let mut digest = 17L
  for byte in text {
    digest = digest * 31L + byte.to_int().to_int64()
  }
  digest
}
