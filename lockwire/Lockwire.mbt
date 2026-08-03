///|
/// Stable protocol-neutral Lockwire facade.
///
/// Target-specific native and embedded registrations remain in their explicit
/// child packages and are selected by the composition root before a run.

///|
pub let project_name : String = "Lockwire"

///|
pub let framework_name : String = "Isochronon"

///|
pub fn m0_scope() -> String {
  "Protocol-neutral deterministic run-test substrate"
}

///|
pub fn package_ids() -> Array[String] {
  [
    @core.package_id(),
    @clock.package_id(),
    @pcapng.package_id(),
    @runtime.package_id(),
    @trace.package_id(),
    @fault.package_id(),
    @sim.package_id(),
    @scenario.package_id(),
    @resource.package_id(),
    @backends.package_id(),
  ]
}

///|
pub using @pcapng {
  type CaptureCorrelationReport,
  type CaptureRelationKind,
  type CaptureReplayArtifact,
  type CaptureTraceMappingEntry,
  type DumpcapCapturePlan,
  type HostProcessExit,
  type HostProcessId,
  trait HostProcessPort,
  type HostProcessRequest,
  type HostToolIdentity,
  type HostToolKind,
  type PcapngByteOrder,
  type PcapngCaptureArtifact,
  type PcapngCapturePolicy,
  type PcapngDirection,
  type PcapngError,
  type PcapngInterface,
  type PcapngPacket,
  type PcapngStreamParser,
  type PcapngU64,
  type ProviderCaptureFilterAsset,
  type TsharkOraclePlan,
  correlate_capture_trace,
  parse_pcapng_capture,
}

///|
pub using @core {
  type BackendMode,
  type ChannelId,
  type Duration,
  type SimulationFingerprint,
}

///|
pub using @clock {
  type ClockError,
  type ClockRelation,
  type CrossStamp,
  type DcDomain,
  type DomainCrossStamp,
  type DomainId,
  type DomainInstant,
  type Instant,
  type SimInstant,
  type SimTruth,
  type Uncertain,
  type WallDomain,
}

///|
pub using @runtime {
  type BackendCapabilities,
  type BackendCatalog,
  type BackendCatalogDomain,
  type BackendDriver,
  type BackendError,
  type BackendId,
  type BackendRegistration,
  type BufferCopyCapability,
  type LeaseState,
  type LinkBackend,
  type LinkBackendState,
  type LinkSession,
  type LinkSessionState,
  type ResolvedBackendBinding,
  type ResolvedBackendBindingDomain,
  type RunConfiguration,
  type RxBufferProvenance,
  type RxDirection,
  type RxLease,
  type RxObservation,
  type TxLease,
}

///|
pub using @trace {
  type JournalProjection,
  type MetricProjection,
  type RunConfigurationDomain,
  type RunDirection,
  type RunEvent,
  type RunEventKind,
  type RunTerminalKind,
  type RunTrace,
  type RunTraceArtifact,
  type RunTraceArtifactDomain,
  type RunTraceBlobDomain,
  type RunTraceError,
  type RunTraceHeader,
  type RunTraceTerminal,
  type TraceChecker,
  type TraceDecoratorStage,
  type TraceRecorder,
  fixed_trace_decorator_order,
  run_configuration_digest,
}

///|
pub using @fault {
  type FaultEngine,
  type FaultEngineError,
  type FaultKind,
  type FaultLane,
  type FaultOutcome,
  type FaultPermit,
  type FaultPlan,
  type FaultProgram,
  type FaultProgramDomain,
  type FaultRule,
  type FaultSchedule,
}

///|
pub using @sim {
  type KernelEvent,
  type MediumCapabilities,
  type MediumFamily,
  type MediumModel,
  type MediumOutcome,
  type MediumSubmission,
  type SimulationError,
  type SimulationKernel,
  arbitrated_bus_medium,
  fabric_medium,
  segment_medium,
}

///|
pub using @scenario {
  type ScenarioError,
  type ScenarioPoll,
  type ScenarioProcess,
  type ScenarioWait,
}

///|
pub using @resource {
  type BoundedQueue,
  type CapacityLease,
  type CapacityPool,
  type QueuePushResult,
  type ResourceDecision,
  type ResourceError,
  type TokenBucket,
  type TokenDecision,
}

///|
pub using @backends {
  native_contract_backend_registration,
  replay_backend_registration,
  simulation_backend_registration,
}
