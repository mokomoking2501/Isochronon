///|
pub struct RunnerBackendRoute {
  priv project_backend_id : @model.BackendId
  priv project_mode : @model.RunMode
  priv target : @model.RunTarget
  priv lockwire_backend_id : @runtime.BackendId
  priv lockwire_mode : @core.BackendMode
  priv fault_enabled : Bool
}

///|
pub fn RunnerBackendRoute::new(
  project_backend_id~ : String,
  project_mode~ : @model.RunMode,
  target~ : @model.RunTarget,
  lockwire_backend_id~ : String,
  lockwire_mode~ : @core.BackendMode,
  fault_enabled~ : Bool,
) -> RunnerBackendRoute raise ProviderCompositionError {
  if (project_mode == @model.Fault) != fault_enabled {
    raise RunnerRouteMismatch(
      "Fault is a decorator and must exactly match the project fault mode",
    )
  }
  let expected_base = match project_mode {
    @model.Simulation => Some(@core.SimulationMode)
    @model.Replay => Some(@core.ReplayMode)
    @model.Native => Some(@core.NativeMode)
    @model.Fault => None
  }
  match expected_base {
    Some(expected) if expected != lockwire_mode =>
      raise RunnerRouteMismatch(
        "project mode and Lockwire base backend mode differ",
      )
    _ => ()
  }
  {
    project_backend_id: @model.backend_id(project_backend_id) catch {
      error => raise RunnerRouteMismatch("\{Repr(error)}")
    },
    project_mode,
    target,
    lockwire_backend_id: @runtime.BackendId::new(lockwire_backend_id) catch {
      error => raise RunnerRouteMismatch("\{Repr(error)}")
    },
    lockwire_mode,
    fault_enabled,
  }
}

///|
pub fn RunnerBackendRoute::project_backend_id(
  self : RunnerBackendRoute,
) -> @model.BackendId {
  self.project_backend_id
}

///|
pub fn RunnerBackendRoute::project_mode(
  self : RunnerBackendRoute,
) -> @model.RunMode {
  self.project_mode
}

///|
pub fn RunnerBackendRoute::target(
  self : RunnerBackendRoute,
) -> @model.RunTarget {
  self.target
}

///|
pub fn RunnerBackendRoute::lockwire_backend_id(
  self : RunnerBackendRoute,
) -> @runtime.BackendId {
  self.lockwire_backend_id
}

///|
pub fn RunnerBackendRoute::lockwire_mode(
  self : RunnerBackendRoute,
) -> @core.BackendMode {
  self.lockwire_mode
}

///|
pub fn RunnerBackendRoute::fault_enabled(self : RunnerBackendRoute) -> Bool {
  self.fault_enabled
}

///|
fn RunnerBackendRoute::key(self : RunnerBackendRoute) -> String {
  self.project_backend_id.value() +
  "|" +
  self.project_mode.label() +
  "|" +
  self.target.label() +
  "|" +
  self.lockwire_backend_id.value() +
  "|" +
  self.lockwire_mode.label() +
  "|" +
  self.fault_enabled.to_string()
}

///|
fn runner_route_compare(
  left : RunnerBackendRoute,
  right : RunnerBackendRoute,
) -> Int {
  let fields = [
    (left.project_backend_id().value(), right.project_backend_id().value()),
    (left.project_mode().label(), right.project_mode().label()),
    (left.target().label(), right.target().label()),
    (left.lockwire_backend_id().value(), right.lockwire_backend_id().value()),
    (left.lockwire_mode().label(), right.lockwire_mode().label()),
    (left.fault_enabled().to_string(), right.fault_enabled().to_string()),
  ]
  for field_pair in fields {
    let (left_field, right_field) = field_pair
    let order = provider_text_compare(left_field, right_field)
    if order != 0 {
      return order
    }
  }
  0
}

///|
fn RunnerBackendRoute::append_catalog_canonical(
  self : RunnerBackendRoute,
  builder : StringBuilder,
) -> Unit {
  provider_field(builder, "project-backend", self.project_backend_id().value())
  provider_field(builder, "project-mode", self.project_mode().label())
  provider_field(builder, "target", self.target().label())
  provider_field(
    builder,
    "lockwire-backend",
    self.lockwire_backend_id().value(),
  )
  provider_field(builder, "lockwire-mode", self.lockwire_mode().label())
  provider_field(builder, "fault-enabled", self.fault_enabled().to_string())
}

///|
pub struct RunnerWork {
  priv start_fn : () -> Unit raise ProviderCompositionError
  priv poll_fn : () -> Bool raise ProviderCompositionError
  priv stop_fn : () -> @trace.RunTraceArtifact raise ProviderCompositionError
  priv cleanup_fn : () -> Unit raise ProviderCompositionError
}

///|
pub fn RunnerWork::new(
  start_fn~ : () -> Unit raise ProviderCompositionError,
  poll_fn~ : () -> Bool raise ProviderCompositionError,
  stop_fn~ : () -> @trace.RunTraceArtifact raise ProviderCompositionError,
  cleanup_fn~ : () -> Unit raise ProviderCompositionError,
) -> RunnerWork {
  { start_fn, poll_fn, stop_fn, cleanup_fn }
}

///|
pub(all) enum RunnerLifecycleState {
  RunnerPrepared
  RunnerStarted
  RunnerStopped
  RunnerCleaned
} derive(Eq, Debug)

///|
pub struct RunnerArtifactContribution {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
  priv provider_bundle_digest : String
  priv runner_id : @model.RunnerId
  priv project_backend_id : @model.BackendId
  priv lockwire_backend_id : @runtime.BackendId
  priv run_configuration_digest : String
  priv runnable_revision_digest : String
  priv run_profile_plan_digest : String
  priv poll_count : Int
  priv trace : @trace.RunTraceArtifact
}

///|
pub fn RunnerArtifactContribution::provider_id(
  self : RunnerArtifactContribution,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn RunnerArtifactContribution::manifest_id(
  self : RunnerArtifactContribution,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn RunnerArtifactContribution::manifest_digest(
  self : RunnerArtifactContribution,
) -> String {
  self.manifest_digest
}

///|
pub fn RunnerArtifactContribution::manifest_revision(
  self : RunnerArtifactContribution,
) -> Int {
  self.manifest_revision
}

///|
pub fn RunnerArtifactContribution::provider_bundle_digest(
  self : RunnerArtifactContribution,
) -> String {
  self.provider_bundle_digest
}

///|
pub fn RunnerArtifactContribution::runner_id(
  self : RunnerArtifactContribution,
) -> @model.RunnerId {
  self.runner_id
}

///|
pub fn RunnerArtifactContribution::project_backend_id(
  self : RunnerArtifactContribution,
) -> @model.BackendId {
  self.project_backend_id
}

///|
pub fn RunnerArtifactContribution::lockwire_backend_id(
  self : RunnerArtifactContribution,
) -> @runtime.BackendId {
  self.lockwire_backend_id
}

///|
pub fn RunnerArtifactContribution::run_configuration_digest(
  self : RunnerArtifactContribution,
) -> String {
  self.run_configuration_digest
}

///|
pub fn RunnerArtifactContribution::runnable_revision_digest(
  self : RunnerArtifactContribution,
) -> String {
  self.runnable_revision_digest
}

///|
pub fn RunnerArtifactContribution::run_profile_plan_digest(
  self : RunnerArtifactContribution,
) -> String {
  self.run_profile_plan_digest
}

///|
pub fn RunnerArtifactContribution::poll_count(
  self : RunnerArtifactContribution,
) -> Int {
  self.poll_count
}

///|
pub fn RunnerArtifactContribution::trace(
  self : RunnerArtifactContribution,
) -> @trace.RunTraceArtifact {
  self.trace
}

///|
pub struct PreparedRunnerAdapter {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
  priv provider_bundle_digest : String
  priv runner_id : @model.RunnerId
  priv project_backend_id : @model.BackendId
  priv lockwire_backend_id : @runtime.BackendId
  priv run_configuration_digest : String
  priv runnable_revision_digest : String
  priv run_profile_plan_digest : String
  priv work : RunnerWork
  priv mut poll_count : Int
  priv mut poll_completed : Bool
  priv mut state : RunnerLifecycleState
}

///|
pub fn PreparedRunnerAdapter::state(
  self : PreparedRunnerAdapter,
) -> RunnerLifecycleState {
  self.state
}

///|
pub fn PreparedRunnerAdapter::start(
  self : PreparedRunnerAdapter,
) -> Unit raise ProviderCompositionError {
  if self.state != RunnerPrepared {
    raise RunnerLifecycleMismatch("runner may start only from prepared")
  }
  (self.work.start_fn)()
  self.state = RunnerStarted
}

///|
pub fn PreparedRunnerAdapter::poll(
  self : PreparedRunnerAdapter,
) -> Bool raise ProviderCompositionError {
  if self.state != RunnerStarted {
    raise RunnerLifecycleMismatch("runner may poll only while started")
  }
  if self.poll_completed {
    raise RunnerLifecycleMismatch(
      "runner may not poll after reporting completion",
    )
  }
  let more = (self.work.poll_fn)()
  self.poll_count += 1
  self.poll_completed = !more
  more
}

///|
pub fn PreparedRunnerAdapter::stop(
  self : PreparedRunnerAdapter,
) -> RunnerArtifactContribution raise ProviderCompositionError {
  if self.state != RunnerStarted {
    raise RunnerLifecycleMismatch("runner may stop only while started")
  }
  if !self.poll_completed {
    raise RunnerLifecycleMismatch(
      "runner may stop only after poll reports completion",
    )
  }
  let trace = (self.work.stop_fn)()
  self.state = RunnerStopped
  {
    provider_id: self.provider_id,
    manifest_id: self.manifest_id,
    manifest_revision: self.manifest_revision,
    manifest_digest: self.manifest_digest,
    provider_bundle_digest: self.provider_bundle_digest,
    runner_id: self.runner_id,
    project_backend_id: self.project_backend_id,
    lockwire_backend_id: self.lockwire_backend_id,
    run_configuration_digest: self.run_configuration_digest,
    runnable_revision_digest: self.runnable_revision_digest,
    run_profile_plan_digest: self.run_profile_plan_digest,
    poll_count: self.poll_count,
    trace,
  }
}

///|
pub fn PreparedRunnerAdapter::cleanup(
  self : PreparedRunnerAdapter,
) -> Unit raise ProviderCompositionError {
  if self.state != RunnerStopped &&
    self.state != RunnerPrepared &&
    self.state != RunnerStarted {
    raise RunnerLifecycleMismatch(
      "runner may clean up only when prepared, started, or stopped",
    )
  }
  (self.work.cleanup_fn)()
  self.state = RunnerCleaned
}

///|
pub struct RunnerAdapterRegistration {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
  priv runner_id : @model.RunnerId
  priv routes : Array[RunnerBackendRoute]
  priv prepare_fn : (@runtime.RunConfiguration, @runtime.BackendCatalog) -> RunnerWork raise ProviderCompositionError
}

///|
/// Executable registration selected from one exact activated provider bundle.
/// Raw registrations expose metadata only and cannot bypass catalog resolution.
pub struct SelectedRunnerAdapter {
  priv registration : RunnerAdapterRegistration
  priv provider_bundle_digest : String
}

///|
pub fn RunnerAdapterRegistration::new(
  provider_id~ : String,
  manifest_id~ : String,
  manifest_revision~ : Int,
  manifest_digest~ : String,
  runner_id~ : String,
  routes~ : Array[RunnerBackendRoute],
  prepare_fn~ : (@runtime.RunConfiguration, @runtime.BackendCatalog) -> RunnerWork raise ProviderCompositionError,
) -> RunnerAdapterRegistration raise ProviderCompositionError {
  if manifest_revision <= 0 ||
    !provider_digest_is_valid(manifest_digest) ||
    routes.is_empty() {
    raise InvalidProviderManifest("invalid runner registration")
  }
  let route_copy = routes.copy()
  route_copy.sort_by(runner_route_compare)
  for index, route in route_copy {
    for other_index in (index + 1)..<route_copy.length() {
      if route.project_backend_id() ==
        route_copy[other_index].project_backend_id() &&
        route.project_mode() == route_copy[other_index].project_mode() &&
        route.target() == route_copy[other_index].target() {
        raise DuplicateProviderEntry("runner route", route.key())
      }
    }
  }
  {
    provider_id: @model.provider_id(provider_id) catch {
      error => raise InvalidProviderManifest("\{Repr(error)}")
    },
    manifest_id: @model.manifest_id(manifest_id) catch {
      error => raise InvalidProviderManifest("\{Repr(error)}")
    },
    manifest_revision,
    manifest_digest,
    runner_id: @model.runner_id(runner_id) catch {
      error => raise InvalidProviderManifest("\{Repr(error)}")
    },
    routes: route_copy,
    prepare_fn,
  }
}

///|
pub fn RunnerAdapterRegistration::provider_id(
  self : RunnerAdapterRegistration,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn RunnerAdapterRegistration::manifest_id(
  self : RunnerAdapterRegistration,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn RunnerAdapterRegistration::manifest_digest(
  self : RunnerAdapterRegistration,
) -> String {
  self.manifest_digest
}

///|
pub fn RunnerAdapterRegistration::manifest_revision(
  self : RunnerAdapterRegistration,
) -> Int {
  self.manifest_revision
}

///|
pub fn RunnerAdapterRegistration::runner_id(
  self : RunnerAdapterRegistration,
) -> @model.RunnerId {
  self.runner_id
}

///|
pub fn RunnerAdapterRegistration::routes(
  self : RunnerAdapterRegistration,
) -> Array[RunnerBackendRoute] {
  self.routes.copy()
}

///|
fn RunnerAdapterRegistration::prepare_internal(
  self : RunnerAdapterRegistration,
  provider_bundle_digest : String,
  runnable~ : @activation.RunnableRevision,
  assignment~ : @activation.RunnerAssignment,
  configuration~ : @runtime.RunConfiguration,
  catalog~ : @runtime.BackendCatalog,
) -> PreparedRunnerAdapter raise ProviderCompositionError {
  let activated = runnable.activated()
  let plan = activated.plan()
  if !assignment.activated_pin().equals(activated.pin()) ||
    assignment.provider_id() != self.provider_id ||
    assignment.runner_id() != self.runner_id {
    raise ProviderIdentityMismatch(
      "runner assignment does not belong to this activated registration",
    )
  }
  validate_provider_manifest_pin(
    activated,
    self.provider_id,
    self.manifest_id,
    self.manifest_revision,
    self.manifest_digest,
  )
  let matches = self.routes.filter(route => {
    route.project_backend_id() == assignment.backend_id() &&
    route.project_mode() == plan.mode() &&
    route.target() == plan.target()
  })
  if matches.length() != 1 {
    raise RunnerRouteMismatch("runner requires one exact pre-run route")
  }
  let route = matches[0]
  if !configuration.backend_id().equals(route.lockwire_backend_id()) ||
    configuration.backend_mode() != route.lockwire_mode() ||
    configuration.fault_enabled() != route.fault_enabled() ||
    catalog.digest().to_hex() != configuration.backend_catalog_digest().to_hex() {
    raise RunnerRouteMismatch(
      "fixed Lockwire configuration does not match the selected route",
    )
  }
  let registration = catalog.resolve(configuration.backend_id()) catch {
    error => raise RunnerRouteMismatch("\{Repr(error)}")
  }
  if registration.mode() != route.lockwire_mode() {
    raise RunnerRouteMismatch("catalog backend mode differs from route")
  }
  let work = (self.prepare_fn)(configuration, catalog)
  {
    provider_id: self.provider_id,
    manifest_id: self.manifest_id,
    manifest_revision: self.manifest_revision,
    manifest_digest: self.manifest_digest,
    provider_bundle_digest,
    runner_id: self.runner_id,
    project_backend_id: assignment.backend_id(),
    lockwire_backend_id: configuration.backend_id(),
    run_configuration_digest: configuration.digest().to_hex(),
    runnable_revision_digest: runnable.pin().digest_hex(),
    run_profile_plan_digest: assignment.run_profile_plan_digest(),
    work,
    poll_count: 0,
    poll_completed: false,
    state: RunnerPrepared,
  }
}

///|
pub fn SelectedRunnerAdapter::prepare(
  self : SelectedRunnerAdapter,
  runnable~ : @activation.RunnableRevision,
  assignment~ : @activation.RunnerAssignment,
  configuration~ : @runtime.RunConfiguration,
  catalog~ : @runtime.BackendCatalog,
) -> PreparedRunnerAdapter raise ProviderCompositionError {
  self.registration.prepare_internal(
    self.provider_bundle_digest,
    runnable~,
    assignment~,
    configuration~,
    catalog~,
  )
}

///|
fn RunnerAdapterRegistration::append_catalog_canonical(
  self : RunnerAdapterRegistration,
  builder : StringBuilder,
) -> Unit {
  provider_field(builder, "runner-provider", self.provider_id.value())
  provider_field(builder, "runner-manifest", self.manifest_id.value())
  provider_field(
    builder,
    "runner-manifest-revision",
    self.manifest_revision.to_string(),
  )
  provider_field(builder, "runner-manifest-digest", self.manifest_digest)
  provider_field(builder, "runner-id", self.runner_id.value())
  for route in self.routes {
    route.append_catalog_canonical(builder)
  }
}
