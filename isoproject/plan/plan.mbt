///|
/// Deterministic run/test plan artifacts for IsoProject.

///|
pub fn package_id() -> String {
  "isoproject/plan"
}

///|
/// Transitional non-persistent plan fingerprint.
///
/// AR4 replaces this project-owned shape with the plan document's typed
/// content identity. It is deliberately not a Lockwire runtime digest.
pub(all) struct RunPlanFingerprint {
  state_digest : Int64
  event_count : Int
} derive(Eq, Debug)

///|
fn RunPlanFingerprint::initial(seed : Int) -> RunPlanFingerprint {
  { state_digest: seed.to_int64(), event_count: 0 }
}

///|
fn RunPlanFingerprint::mix(
  self : RunPlanFingerprint,
  value : Int,
) -> RunPlanFingerprint {
  {
    state_digest: self.state_digest * 131L + value.to_int64(),
    event_count: self.event_count + 1,
  }
}

///|
pub(all) enum RunPlanArtifactKind {
  TraceDigest
  ObserverReport
  RunReport
  WasmTimelineEventStream
  WasmTimelineViewer
  BottomLayerOperatorAcceptanceReport
} derive(Eq, Debug)

///|
pub fn RunPlanArtifactKind::label(self : RunPlanArtifactKind) -> String {
  match self {
    TraceDigest => "trace-digest"
    ObserverReport => "observer-report"
    RunReport => "run-report"
    WasmTimelineEventStream => "wasm-timeline-event-stream"
    WasmTimelineViewer => "wasm-timeline-viewer"
    BottomLayerOperatorAcceptanceReport => "bottom-layer-operator-acceptance"
  }
}

///|
pub(all) struct RunPlanArtifact {
  id : String
  kind : RunPlanArtifactKind
  route : String
  schema : String
  consumer : String
  offline_only : Bool
} derive(Eq, Debug)

///|
pub fn RunPlanArtifact::make(
  id~ : String,
  kind~ : RunPlanArtifactKind,
  route~ : String,
  schema~ : String,
  consumer~ : String,
  offline_only? : Bool = true,
) -> RunPlanArtifact {
  { id, kind, route, schema, consumer, offline_only }
}

///|
pub(all) struct RunDeviceCapabilityPlan {
  device_id : String
  declared : Bool
  single_initiator : Bool
  bounded_delay : Bool
  total_order_delivery : Bool
  partition_possible : Bool
  clock_sync : String
  e2_strength : String
  envelope_kind : String
  partition_faults_required : Bool
  absolute_time_allowed : Bool
} derive(Eq, Debug)

///|
pub(all) struct RunProfilePlan {
  id : String
  runtime_profile_id : String
  runtime_kind : @project.RuntimeProfileKind
  lockwire_backend : String
  trace_route : String
  evidence_policy : String
  observer_route : String
  report_route : String
  provider_slots : Array[String]
  task_ids : Array[String]
  application_ids : Array[String]
  artifact_refs : Array[RunPlanArtifact]
  live_io_required : Bool
  may_execute_live_io : Bool
} derive(Eq, Debug)

///|
pub fn RunProfilePlan::has_artifact(
  self : RunProfilePlan,
  kind : RunPlanArtifactKind,
) -> Bool {
  self.artifact_refs.any(fn(artifact) { artifact.kind == kind })
}

///|
pub(all) struct RunTestPlan {
  project_id : String
  plan_id : String
  seed : Int
  device_capabilities : Array[RunDeviceCapabilityPlan]
  object_contract_assessment : @object_binding.ObjectContractCapabilityAssessment
  protocol_session_assessment : @protocol_binding.ProtocolSessionCapabilityAssessment
  profile_plans : Array[RunProfilePlan]
  digest : RunPlanFingerprint
  no_live_io : Bool
  live_profile_count : Int
  wasm_timeline_artifact_count : Int
  bottom_layer_operator_artifact_count : Int
} derive(Eq, Debug)

///|
pub fn RunTestPlan::passes_offline_boundary(self : RunTestPlan) -> Bool {
  self.no_live_io &&
  self.object_contract_assessment.passes_static_boundary() &&
  self.protocol_session_assessment.passes_static_boundary() &&
  self.profile_plans.all(fn(profile) { !profile.may_execute_live_io }) &&
  self.profile_plans.all(fn(profile) {
    profile.artifact_refs.all(fn(artifact) { artifact.offline_only })
  })
}

///|
pub fn RunTestPlan::profile_count(self : RunTestPlan) -> Int {
  self.profile_plans.length()
}

///|
pub fn RunTestPlan::profile_for(
  self : RunTestPlan,
  runtime_profile_id : String,
) -> RunProfilePlan? {
  let mut found : RunProfilePlan? = None
  for profile in self.profile_plans {
    if profile.runtime_profile_id == runtime_profile_id {
      found = Some(profile)
    }
  }
  found
}

///|
pub fn RunTestPlan::to_text(self : RunTestPlan) -> String {
  let buf = StringBuilder::new()
  buf.write_string("schema=isoproject.run-test-plan.v1\n")
  buf.write_string("project_id=" + self.project_id + "\n")
  buf.write_string("plan_id=" + self.plan_id + "\n")
  buf.write_string("seed=" + self.seed.to_string() + "\n")
  buf.write_string(
    "device_capability_count=" +
    self.device_capabilities.length().to_string() +
    "\n",
  )
  buf.write_string(
    "object_contract_status=" + self.object_contract_assessment.status + "\n",
  )
  buf.write_string(
    "object_contract_requirement_count=" +
    self.object_contract_assessment.requirement_count.to_string() +
    "\n",
  )
  buf.write_string(
    "object_contract_issue_count=" +
    self.object_contract_assessment.issue_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_session_status=" + self.protocol_session_assessment.status + "\n",
  )
  buf.write_string(
    "protocol_session_role_count=" +
    self.protocol_session_assessment.declared_role_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_session_edge_count=" +
    self.protocol_session_assessment.message_edge_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_session_issue_count=" +
    self.protocol_session_assessment.issue_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_projection_count=" +
    self.protocol_session_assessment.projection_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_projected_step_count=" +
    self.protocol_session_assessment.projected_step_count.to_string() +
    "\n",
  )
  buf.write_string(
    "protocol_projection_ready_step_count=" +
    self.protocol_session_assessment.ready_local_step_count.to_string() +
    "\n",
  )
  buf.write_string("profile_count=" + self.profile_count().to_string() + "\n")
  buf.write_string(
    "digest_state=" + self.digest.state_digest.to_string() + "\n",
  )
  buf.write_string(
    "digest_events=" + self.digest.event_count.to_string() + "\n",
  )
  buf.write_string("no_live_io=" + bool_text(self.no_live_io) + "\n")
  buf.write_string(
    "wasm_timeline_artifact_count=" +
    self.wasm_timeline_artifact_count.to_string() +
    "\n",
  )
  buf.write_string(
    "bottom_layer_operator_artifact_count=" +
    self.bottom_layer_operator_artifact_count.to_string() +
    "\n",
  )
  for capability in self.device_capabilities {
    buf.write_string("capability=" + capability.to_text_line() + "\n")
  }
  for requirement in self.object_contract_assessment.requirements {
    buf.write_string(
      "object_requirement=" + requirement.canonical_line() + "\n",
    )
  }
  for issue in self.object_contract_assessment.issues {
    buf.write_string(
      "object_requirement_issue=" + issue.canonical_line() + "\n",
    )
  }
  for edge in self.protocol_session_assessment.edges {
    buf.write_string("protocol_edge=" + edge.canonical_line() + "\n")
  }
  for projection in self.protocol_session_assessment.projections {
    buf.write_string(
      "protocol_projection=" + projection.canonical_line() + "\n",
    )
  }
  for step in self.protocol_session_assessment.local_steps {
    buf.write_string("protocol_local_step=" + step.canonical_line() + "\n")
  }
  for issue in self.protocol_session_assessment.issues {
    buf.write_string("protocol_session_issue=" + issue.canonical_line() + "\n")
  }
  for profile in self.profile_plans {
    buf.write_string("profile=" + profile.to_text_line() + "\n")
    for artifact in profile.artifact_refs {
      buf.write_string("artifact=" + artifact.to_text_line(profile.id) + "\n")
    }
  }
  buf.to_string()
}

///|
pub fn iso_project_run_test_plan(
  project : @project.IsoProject,
  seed? : Int = 901,
  object_contract_catalog? : @object_binding.ObjectContractAssetCatalog = @object_binding.default_object_contract_asset_catalog(),
  protocol_contract_catalog? : @protocol_binding.ProtocolContractAssetCatalog = @protocol_binding.default_protocol_contract_asset_catalog(),
) -> RunTestPlan {
  let object_contract_assessment = @object_binding.assess_object_contract_capabilities(
    project,
    catalog=object_contract_catalog,
  )
  let protocol_session_assessment = @protocol_binding.assess_protocol_session_capabilities(
    project,
    protocol_catalog=protocol_contract_catalog,
    object_catalog=object_contract_catalog,
  )
  let device_capabilities = project.device_tree.devices.map(device => {
    device_capability_plan(device)
  })
  device_capabilities.sort_by((left, right) => {
    device_capability_key(left).compare(device_capability_key(right))
  })
  let profile_plans : Array[RunProfilePlan] = []
  let profiles = project.runtime_profiles.copy()
  profiles.sort_by((left, right) => {
    runtime_profile_key(left).compare(runtime_profile_key(right))
  })
  for profile in profiles {
    profile_plans.push(run_profile_plan(project, profile))
  }
  let mut digest = RunPlanFingerprint::initial(seed)
  digest = mix_string(digest, project.id)
  digest = mix_string(digest, project.name)
  for capability in device_capabilities {
    digest = mix_device_capability_plan(digest, capability)
  }
  digest = mix_string(digest, object_contract_assessment.status)
  for requirement in object_contract_assessment.requirements {
    digest = mix_string(digest, requirement.canonical_line())
  }
  for issue in object_contract_assessment.issues {
    digest = mix_string(digest, issue.canonical_line())
  }
  digest = mix_string(digest, protocol_session_assessment.status)
  for edge in protocol_session_assessment.edges {
    digest = mix_string(digest, edge.canonical_line())
  }
  for projection in protocol_session_assessment.projections {
    digest = mix_string(digest, projection.canonical_line())
  }
  for step in protocol_session_assessment.local_steps {
    digest = mix_string(digest, step.canonical_line())
  }
  for issue in protocol_session_assessment.issues {
    digest = mix_string(digest, issue.canonical_line())
  }
  for profile in profile_plans {
    digest = mix_profile_plan(digest, profile)
  }
  {
    project_id: project.id,
    plan_id: project.id + ".run-test-plan",
    seed,
    device_capabilities,
    object_contract_assessment,
    protocol_session_assessment,
    profile_plans,
    digest,
    no_live_io: true,
    live_profile_count: profile_plans
    .filter(fn(profile) { profile.live_io_required })
    .length(),
    wasm_timeline_artifact_count: count_artifacts(
      profile_plans,
      WasmTimelineEventStream,
    ) +
    count_artifacts(profile_plans, WasmTimelineViewer),
    bottom_layer_operator_artifact_count: count_artifacts(
      profile_plans,
      BottomLayerOperatorAcceptanceReport,
    ),
  }
}

///|
pub fn iso_project_run_plan_fixture(seed? : Int = 901) -> RunTestPlan {
  iso_project_run_test_plan(iso_project_four_profile_fixture(), seed~)
}

///|
pub fn iso_project_four_profile_fixture() -> @project.IsoProject {
  @project.IsoProject::make(
    id="iso.demo.axis.plan",
    name="Isochronon demo axis plan project",
    device_tree=@project.DeviceTree::make(root_id="cell-0", devices=[
      @project.DeviceNode::make(
        id="cell-0",
        label="Demo cell",
        family="workcell",
        provider_slot="sim-provider",
        runtime_target="sim-wasm",
        capabilities=@project.LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=@project.Physical,
        ),
      ),
      @project.DeviceNode::make(
        id="axis-1",
        label="Axis 1",
        family="cia402-axis",
        provider_slot="moonecat-provider",
        runtime_target="sim-wasm",
        capabilities=@project.LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=@project.Physical,
        ),
        parent_id="cell-0",
      ),
    ]),
    applications=[
      @project.Application::make(
        id="axis-control",
        label="Axis control",
        device_id="axis-1",
        task_ids=[
          "fast-cycle-native", "fast-cycle-wasm", "fast-cycle-replay", "fast-cycle-fault",
        ],
        object_set_assets=["axis-object-contracts"],
        protocol_session_assets=["cia402-enable-fault-reset"],
        protocol_role_bindings=[
          @project.ProtocolRoleBinding::make(
            protocol_asset_id="cia402-enable-fault-reset",
            role="controller",
            device_id="cell-0",
          ),
          @project.ProtocolRoleBinding::make(
            protocol_asset_id="cia402-enable-fault-reset",
            role="drive",
            device_id="axis-1",
          ),
        ],
        library_assets=["fieldbus-core-cia402", "lockwire-runtime-substrate"],
      ),
    ],
    tasks=[
      @project.TaskConfig::make(
        id="fast-cycle-native",
        runtime_profile_id="sim-native",
        period_ns=1_000_000L,
        priority=5,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
      @project.TaskConfig::make(
        id="fast-cycle-wasm",
        runtime_profile_id="sim-wasm",
        period_ns=1_000_000L,
        priority=5,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
      @project.TaskConfig::make(
        id="fast-cycle-replay",
        runtime_profile_id="replay",
        period_ns=1_000_000L,
        priority=6,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
      @project.TaskConfig::make(
        id="fast-cycle-fault",
        runtime_profile_id="fault-campaign",
        period_ns=1_000_000L,
        priority=7,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
    ],
    libraries=@project.iso_project_library_registry_fixture(),
    runtime_profiles=[
      @project.RuntimeProfile::make(
        id="sim-native",
        kind=SimNative,
        lockwire_backend="native-sim",
        trace_route="trace.digest",
        evidence_policy="offline-only",
      ),
      @project.RuntimeProfile::make(
        id="sim-wasm",
        kind=SimWasm,
        lockwire_backend="wasm-sim",
        trace_route="trace.timeline",
        evidence_policy="offline-only",
      ),
      @project.RuntimeProfile::make(
        id="replay",
        kind=Replay,
        lockwire_backend="replay-sim",
        trace_route="trace.replay",
        evidence_policy="offline-replay",
      ),
      @project.RuntimeProfile::make(
        id="fault-campaign",
        kind=FaultCampaign,
        lockwire_backend="fault-sim",
        trace_route="trace.fault-campaign",
        evidence_policy="offline-fault",
      ),
    ],
  )
}

///|
fn run_profile_plan(
  project : @project.IsoProject,
  profile : @project.RuntimeProfile,
) -> RunProfilePlan {
  let task_ids = task_ids_for_profile(project, profile.id)
  let application_ids = application_ids_for_tasks(project, task_ids)
  let provider_slots = provider_slots_for_applications(project, application_ids)
  let profile_id = project.id + "." + profile.id
  let artifact_refs = base_artifacts(profile, profile_id)
  if !provider_slots.is_empty() {
    artifact_refs.push(bottom_layer_operator_acceptance_artifact(profile_id))
  }
  if profile.kind == SimWasm {
    artifact_refs.push(wasm_timeline_event_stream(profile, profile_id))
    artifact_refs.push(wasm_timeline_viewer(profile, profile_id))
  }
  {
    id: profile_id,
    runtime_profile_id: profile.id,
    runtime_kind: profile.kind,
    lockwire_backend: profile.lockwire_backend,
    trace_route: profile.trace_route,
    evidence_policy: profile.evidence_policy,
    observer_route: "observer." + profile.id,
    report_route: "report." + profile.id,
    provider_slots,
    task_ids,
    application_ids,
    artifact_refs,
    live_io_required: profile.live_io_required,
    may_execute_live_io: false,
  }
}

///|
fn device_capability_plan(
  device : @project.DeviceNode,
) -> RunDeviceCapabilityPlan {
  match device.capabilities {
    Some(capabilities) =>
      {
        device_id: device.id,
        declared: true,
        single_initiator: capabilities.single_initiator,
        bounded_delay: capabilities.bounded_delay,
        total_order_delivery: capabilities.total_order_delivery,
        partition_possible: capabilities.partition_possible,
        clock_sync: capabilities.clock_sync.label(),
        e2_strength: capabilities.e2_strength(),
        envelope_kind: capabilities.envelope_kind(),
        partition_faults_required: capabilities.partition_faults_required(),
        absolute_time_allowed: capabilities.absolute_time_allowed(),
      }
    None =>
      {
        device_id: device.id,
        declared: false,
        single_initiator: false,
        bounded_delay: false,
        total_order_delivery: false,
        partition_possible: false,
        clock_sync: "missing",
        e2_strength: "unavailable",
        envelope_kind: "unavailable",
        partition_faults_required: false,
        absolute_time_allowed: false,
      }
  }
}

///|
fn base_artifacts(
  profile : @project.RuntimeProfile,
  profile_plan_id : String,
) -> Array[RunPlanArtifact] {
  [
    RunPlanArtifact::make(
      id=profile_plan_id + ".trace-digest",
      kind=TraceDigest,
      route=profile.trace_route,
      schema="lockwire.trace.digest.v1",
      consumer="lockwire/trace",
    ),
    RunPlanArtifact::make(
      id=profile_plan_id + ".observer-report",
      kind=ObserverReport,
      route="observer." + profile.id,
      schema="isoproject.observer-report.v1",
      consumer="concord/protocol_ast",
    ),
    RunPlanArtifact::make(
      id=profile_plan_id + ".run-report",
      kind=RunReport,
      route="report." + profile.id,
      schema="isoproject.run-report.v1",
      consumer="isoproject/commissioning",
    ),
  ]
}

///|
fn wasm_timeline_event_stream(
  profile : @project.RuntimeProfile,
  profile_plan_id : String,
) -> RunPlanArtifact {
  RunPlanArtifact::make(
    id=profile_plan_id + ".wasm-timeline-event-stream",
    kind=WasmTimelineEventStream,
    route=profile.trace_route + ".events.ndjson",
    schema="lockwire.wasm.timeline-event-stream.v1",
    consumer=@wasm.package_id(),
  )
}

///|
fn bottom_layer_operator_acceptance_artifact(
  profile_plan_id : String,
) -> RunPlanArtifact {
  RunPlanArtifact::make(
    id=profile_plan_id + ".bottom-layer-operator-acceptance",
    kind=BottomLayerOperatorAcceptanceReport,
    route="bottom-layer.operator-acceptance",
    schema="isoproject.bottom-layer-operator-acceptance.v1",
    consumer="isoproject/commissioning",
  )
}

///|
fn wasm_timeline_viewer(
  _profile : @project.RuntimeProfile,
  profile_plan_id : String,
) -> RunPlanArtifact {
  RunPlanArtifact::make(
    id=profile_plan_id + ".wasm-timeline-viewer",
    kind=WasmTimelineViewer,
    route="artifacts/" + profile_plan_id + "/timeline-viewer.html",
    schema="lockwire.wasm.timeline-viewer.v1",
    consumer=@wasm.package_id(),
  )
}

///|
fn task_ids_for_profile(
  project : @project.IsoProject,
  runtime_profile_id : String,
) -> Array[String] {
  let ids : Array[String] = []
  for task in project.tasks {
    if task.runtime_profile_id == runtime_profile_id {
      push_unique(ids, task.id)
    }
  }
  ids.sort_by((left, right) => left.compare(right))
  ids
}

///|
fn application_ids_for_tasks(
  project : @project.IsoProject,
  task_ids : Array[String],
) -> Array[String] {
  let ids : Array[String] = []
  for app in project.applications {
    if app.task_ids.any(fn(task_id) { contains_string(task_ids, task_id) }) {
      push_unique(ids, app.id)
    }
  }
  ids.sort_by((left, right) => left.compare(right))
  ids
}

///|
fn provider_slots_for_applications(
  project : @project.IsoProject,
  application_ids : Array[String],
) -> Array[String] {
  let slots : Array[String] = []
  for app in project.applications {
    if contains_string(application_ids, app.id) {
      for device in project.device_tree.devices {
        if device.id == app.device_id && device.provider_slot != "" {
          push_unique(slots, device.provider_slot)
        }
      }
    }
  }
  slots.sort_by((left, right) => left.compare(right))
  slots
}

///|
fn count_artifacts(
  profiles : Array[RunProfilePlan],
  kind : RunPlanArtifactKind,
) -> Int {
  let mut count = 0
  for profile in profiles {
    for artifact in profile.artifact_refs {
      if artifact.kind == kind {
        count += 1
      }
    }
  }
  count
}

///|
fn mix_profile_plan(
  digest : RunPlanFingerprint,
  profile : RunProfilePlan,
) -> RunPlanFingerprint {
  let mut out = digest
  out = mix_string(out, profile.id)
  out = mix_string(out, profile.runtime_profile_id)
  out = mix_string(out, profile.runtime_kind.label())
  out = mix_string(out, profile.lockwire_backend)
  out = mix_string(out, profile.trace_route)
  out = mix_string(out, profile.evidence_policy)
  out = mix_string(out, profile.observer_route)
  out = mix_string(out, profile.report_route)
  out = mix_string_array(out, profile.provider_slots)
  out = mix_string_array(out, profile.task_ids)
  out = mix_string_array(out, profile.application_ids)
  out = out.mix(if profile.live_io_required { 1 } else { 0 })
  out = out.mix(if profile.may_execute_live_io { 1 } else { 0 })
  for artifact in profile.artifact_refs {
    out = mix_artifact(out, artifact)
  }
  out
}

///|
fn mix_artifact(
  digest : RunPlanFingerprint,
  artifact : RunPlanArtifact,
) -> RunPlanFingerprint {
  let mut out = digest
  out = mix_string(out, artifact.id)
  out = mix_string(out, artifact.kind.label())
  out = mix_string(out, artifact.route)
  out = mix_string(out, artifact.schema)
  out = mix_string(out, artifact.consumer)
  out.mix(if artifact.offline_only { 1 } else { 0 })
}

///|
fn mix_string_array(
  digest : RunPlanFingerprint,
  values : Array[String],
) -> RunPlanFingerprint {
  let mut out = digest.mix(values.length())
  for value in values {
    out = mix_string(out, value)
  }
  out
}

///|
fn mix_device_capability_plan(
  digest : RunPlanFingerprint,
  capability : RunDeviceCapabilityPlan,
) -> RunPlanFingerprint {
  let mut out = mix_string(digest, capability.device_id)
  out = out.mix(if capability.declared { 1 } else { 0 })
  out = out.mix(if capability.single_initiator { 1 } else { 0 })
  out = out.mix(if capability.bounded_delay { 1 } else { 0 })
  out = out.mix(if capability.total_order_delivery { 1 } else { 0 })
  out = out.mix(if capability.partition_possible { 1 } else { 0 })
  out = mix_string(out, capability.clock_sync)
  out = mix_string(out, capability.e2_strength)
  out = mix_string(out, capability.envelope_kind)
  out = out.mix(if capability.partition_faults_required { 1 } else { 0 })
  out.mix(if capability.absolute_time_allowed { 1 } else { 0 })
}

///|
fn mix_string(
  digest : RunPlanFingerprint,
  value : String,
) -> RunPlanFingerprint {
  let mut out = digest.mix(value.length())
  for c in value {
    out = out.mix(c.to_int())
  }
  out
}

///|
fn RunProfilePlan::to_text_line(self : RunProfilePlan) -> String {
  self.id +
  "|runtime=" +
  self.runtime_profile_id +
  "|kind=" +
  self.runtime_kind.label() +
  "|backend=" +
  self.lockwire_backend +
  "|trace=" +
  self.trace_route +
  "|evidence_policy=" +
  self.evidence_policy +
  "|observer=" +
  self.observer_route +
  "|report=" +
  self.report_route +
  "|providers=" +
  join_strings(self.provider_slots, "|") +
  "|tasks=" +
  join_strings(self.task_ids, "|") +
  "|applications=" +
  join_strings(self.application_ids, "|") +
  "|live_io_required=" +
  bool_text(self.live_io_required) +
  "|may_execute_live_io=" +
  bool_text(self.may_execute_live_io)
}

///|
fn RunDeviceCapabilityPlan::to_text_line(
  self : RunDeviceCapabilityPlan,
) -> String {
  self.device_id +
  "|declared=" +
  bool_text(self.declared) +
  "|single_initiator=" +
  bool_text(self.single_initiator) +
  "|bounded_delay=" +
  bool_text(self.bounded_delay) +
  "|total_order_delivery=" +
  bool_text(self.total_order_delivery) +
  "|partition_possible=" +
  bool_text(self.partition_possible) +
  "|clock_sync=" +
  self.clock_sync +
  "|e2_strength=" +
  self.e2_strength +
  "|envelope=" +
  self.envelope_kind +
  "|partition_faults_required=" +
  bool_text(self.partition_faults_required) +
  "|absolute_time_allowed=" +
  bool_text(self.absolute_time_allowed)
}

///|
fn device_capability_key(capability : RunDeviceCapabilityPlan) -> String {
  capability.to_text_line()
}

///|
fn RunPlanArtifact::to_text_line(
  self : RunPlanArtifact,
  profile_plan_id : String,
) -> String {
  profile_plan_id +
  "|" +
  self.id +
  "|kind=" +
  self.kind.label() +
  "|route=" +
  self.route +
  "|schema=" +
  self.schema +
  "|consumer=" +
  self.consumer +
  "|offline_only=" +
  bool_text(self.offline_only)
}

///|
fn push_unique(values : Array[String], value : String) -> Unit {
  if !contains_string(values, value) {
    values.push(value)
  }
}

///|
fn runtime_profile_key(profile : @project.RuntimeProfile) -> String {
  profile.id +
  "\u{1f}" +
  profile.kind.label() +
  "\u{1f}" +
  profile.lockwire_backend +
  "\u{1f}" +
  profile.trace_route +
  "\u{1f}" +
  profile.evidence_policy +
  "\u{1f}" +
  bool_text(profile.live_io_required)
}

///|
fn contains_string(values : ArrayView[String], value : String) -> Bool {
  values.any(fn(item) { item == value })
}

///|
fn join_strings(values : ArrayView[String], separator : String) -> String {
  let buf = StringBuilder::new()
  for i in 0..<values.length() {
    if i > 0 {
      buf.write_string(separator)
    }
    buf.write_string(values[i])
  }
  buf.to_string()
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
