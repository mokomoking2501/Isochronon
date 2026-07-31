///|
/// Provider-specific conformance remains a composition-root registration.
pub struct ConformanceRegistration {
  priv provider_id : String
  priv evaluate_fn : (@trace.RunTraceArtifact) -> @isoconformance.ConformanceVerdict raise WorkbenchApplicationError
}

///|
pub fn ConformanceRegistration::new(
  provider_id~ : String,
  evaluate_fn~ : (@trace.RunTraceArtifact) -> @isoconformance.ConformanceVerdict raise WorkbenchApplicationError,
) -> ConformanceRegistration raise WorkbenchApplicationError {
  if provider_id.is_empty() {
    raise InvalidComposition("conformance provider id is empty")
  }
  { provider_id, evaluate_fn }
}

///|
pub fn ConformanceRegistration::provider_id(
  self : ConformanceRegistration,
) -> String {
  self.provider_id
}

///|
pub(all) struct HostProviderRegistration {
  provider_id : String
  runner_ids : Array[String]
}

///|
pub struct WorkbenchComposition {
  priv generation : Int64
  priv digest : String
  priv initial_project : @model.ProjectDocument
  priv initial_revision : @document.ProjectRevision
  priv preset_id : String
  priv provider_catalog : @provider_contracts.ProviderBundleCatalog
  priv backend_catalog : @runtime.BackendCatalog
  priv catalog_factory : (@model.ProjectDocument, @document.ProjectRevision) -> @activation.ProjectCompilationCatalog raise WorkbenchApplicationError
  priv availability_factory : (@activation.ProjectCompilationCatalog) -> @activation.RuntimeAvailability raise WorkbenchApplicationError
  priv configuration_factory : (String, @activation.RunnerAssignment) -> @runtime.RunConfiguration raise WorkbenchApplicationError
  priv conformance : Array[ConformanceRegistration]
  priv host_providers : Array[HostProviderRegistration]
}

///|
pub fn WorkbenchComposition::new(
  generation~ : Int64,
  digest~ : String,
  initial_project~ : @model.ProjectDocument,
  initial_revision~ : @document.ProjectRevision,
  preset_id~ : String,
  provider_catalog~ : @provider_contracts.ProviderBundleCatalog,
  backend_catalog~ : @runtime.BackendCatalog,
  catalog_factory~ : (@model.ProjectDocument, @document.ProjectRevision) -> @activation.ProjectCompilationCatalog raise WorkbenchApplicationError,
  availability_factory~ : (@activation.ProjectCompilationCatalog) -> @activation.RuntimeAvailability raise WorkbenchApplicationError,
  configuration_factory~ : (String, @activation.RunnerAssignment) -> @runtime.RunConfiguration raise WorkbenchApplicationError,
  conformance~ : Array[ConformanceRegistration],
  host_providers~ : Array[HostProviderRegistration],
) -> WorkbenchComposition raise WorkbenchApplicationError {
  if generation <= 0L ||
    !valid_application_digest(digest) ||
    preset_id.is_empty() ||
    conformance.length() == 0 ||
    host_providers.length() == 0 ||
    provider_catalog.count() != host_providers.length() ||
    backend_catalog.count() == 0 {
    raise InvalidComposition("workbench composition is incomplete")
  }
  let provider_ids = host_providers.map(item => item.provider_id)
  if provider_ids.any(id => id.is_empty()) ||
    host_providers.any(item => {
      item.runner_ids.any(id => id.is_empty()) ||
      item.runner_ids.copy().deduplicate().length() != item.runner_ids.length()
    }) ||
    provider_ids.length() != provider_ids.copy().deduplicate().length() ||
    conformance.any(item => !provider_ids.contains(item.provider_id())) ||
    conformance.map(item => item.provider_id()).copy().deduplicate().length() !=
    conformance.length() {
    raise InvalidComposition("workbench provider registrations are ambiguous")
  }
  {
    generation,
    digest,
    initial_project,
    initial_revision,
    preset_id,
    provider_catalog,
    backend_catalog,
    catalog_factory,
    availability_factory,
    configuration_factory,
    conformance: conformance.copy(),
    host_providers: host_providers.map(item => {
      provider_id: item.provider_id,
      runner_ids: item.runner_ids.copy(),
    }),
  }
}

///|
pub fn WorkbenchComposition::generation(self : WorkbenchComposition) -> Int64 {
  self.generation
}

///|
pub fn WorkbenchComposition::digest(self : WorkbenchComposition) -> String {
  self.digest
}

///|
pub fn WorkbenchComposition::provider_catalog_digest(
  self : WorkbenchComposition,
) -> String {
  self.provider_catalog.digest_hex()
}

///|
pub fn WorkbenchComposition::provider_count(self : WorkbenchComposition) -> Int {
  self.provider_catalog.count()
}

///|
pub fn WorkbenchComposition::backend_count(self : WorkbenchComposition) -> Int {
  self.backend_catalog.count()
}

///|
pub fn WorkbenchComposition::host_providers(
  self : WorkbenchComposition,
) -> Array[HostProviderRegistration] {
  self.host_providers.map(item => {
    provider_id: item.provider_id,
    runner_ids: item.runner_ids.copy(),
  })
}

///|
fn WorkbenchComposition::catalog(
  self : WorkbenchComposition,
  project : @model.ProjectDocument,
  revision : @document.ProjectRevision,
) -> @activation.ProjectCompilationCatalog raise WorkbenchApplicationError {
  (self.catalog_factory)(project, revision)
}

///|
fn WorkbenchComposition::availability(
  self : WorkbenchComposition,
  catalog : @activation.ProjectCompilationCatalog,
) -> @activation.RuntimeAvailability raise WorkbenchApplicationError {
  (self.availability_factory)(catalog)
}

///|
fn WorkbenchComposition::configuration(
  self : WorkbenchComposition,
  session_id : String,
  assignment : @activation.RunnerAssignment,
) -> @runtime.RunConfiguration raise WorkbenchApplicationError {
  let configuration = (self.configuration_factory)(session_id, assignment)
  validate_configuration_session_identity(
    session_id,
    configuration.session_id(),
  )
  configuration
}

///|
fn validate_configuration_session_identity(
  expected : String,
  actual : String,
) -> Unit raise WorkbenchApplicationError {
  if actual != expected {
    raise InvalidComposition(
      "configuration factory changed the exact assignment session identity",
    )
  }
}

///|
fn WorkbenchComposition::select_runner(
  self : WorkbenchComposition,
  activated : @activation.ActivatedProjectRevision,
  assignment : @activation.RunnerAssignment,
) -> @provider_contracts.SelectedRunnerAdapter raise WorkbenchApplicationError {
  self.provider_catalog.select_runner_for_activated(
    activated~,
    provider_id=assignment.provider_id(),
    runner_id=assignment.runner_id(),
  ) catch {
    error => raise ProviderExecution("\{Repr(error)}")
  }
}

///|
fn WorkbenchComposition::prepare(
  self : WorkbenchComposition,
  selected : @provider_contracts.SelectedRunnerAdapter,
  runnable : @activation.RunnableRevision,
  assignment : @activation.RunnerAssignment,
  configuration : @runtime.RunConfiguration,
) -> @provider_contracts.PreparedRunnerAdapter raise WorkbenchApplicationError {
  selected.prepare(
    runnable~,
    assignment~,
    configuration~,
    catalog=self.backend_catalog,
  ) catch {
    error => raise ProviderExecution("\{Repr(error)}")
  }
}

///|
fn WorkbenchComposition::evaluate(
  self : WorkbenchComposition,
  provider_id : String,
  trace : @trace.RunTraceArtifact,
) -> @isoconformance.ConformanceVerdict raise WorkbenchApplicationError {
  let matches = self.conformance.filter(item => {
    item.provider_id() == provider_id
  })
  guard matches is [registration] else {
    raise InvalidComposition(
      "expected exact conformance registration for " + provider_id,
    )
  }
  (registration.evaluate_fn)(trace)
}

///|
fn[T : Eq] Array::deduplicate(self : Array[T]) -> Array[T] {
  let result : Array[T] = []
  for value in self {
    if !result.contains(value) {
      result.push(value)
    }
  }
  result
}
