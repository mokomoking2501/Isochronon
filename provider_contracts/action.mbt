///|
priv enum CommissioningActionBindingContentDomain {
  CommissioningActionBindingContent
}

///|
impl @isocontent.ContentDomain for CommissioningActionBindingContentDomain with fn separator(
  _self,
) {
  "isochronon.provider-commissioning-action-binding"
}

///|
pub struct CommissioningWorkReceipt {
  priv summary : String
  priv facts : Array[String]
  priv trace : @trace.RunTraceArtifact?
}

///|
pub fn CommissioningWorkReceipt::new(
  summary~ : String,
  facts~ : Array[String],
  trace? : @trace.RunTraceArtifact,
) -> CommissioningWorkReceipt raise ProviderCompositionError {
  if summary.is_empty() {
    raise ProviderExecutionFailed("commissioning summary must not be empty")
  }
  { summary, facts: facts.copy(), trace }
}

///|
pub fn CommissioningWorkReceipt::summary(
  self : CommissioningWorkReceipt,
) -> String {
  self.summary
}

///|
pub fn CommissioningWorkReceipt::facts(
  self : CommissioningWorkReceipt,
) -> Array[String] {
  self.facts.copy()
}

///|
pub fn CommissioningWorkReceipt::trace(
  self : CommissioningWorkReceipt,
) -> @trace.RunTraceArtifact? {
  self.trace
}

///|
pub struct CommissioningActionReceipt {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
  priv provider_bundle_digest : String
  priv action_id : String
  priv project_backend_id : @model.BackendId
  priv lockwire_backend_id : @runtime.BackendId
  priv run_configuration_digest : String
  priv activated_revision_digest : String
  priv run_purpose : @isoassurance.RunPurpose
  priv permit_digest : String
  priv summary : String
  priv facts : Array[String]
  priv trace : @trace.RunTraceArtifact?
}

///|
pub fn CommissioningActionReceipt::provider_id(
  self : CommissioningActionReceipt,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn CommissioningActionReceipt::manifest_id(
  self : CommissioningActionReceipt,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn CommissioningActionReceipt::manifest_digest(
  self : CommissioningActionReceipt,
) -> String {
  self.manifest_digest
}

///|
pub fn CommissioningActionReceipt::manifest_revision(
  self : CommissioningActionReceipt,
) -> Int {
  self.manifest_revision
}

///|
pub fn CommissioningActionReceipt::provider_bundle_digest(
  self : CommissioningActionReceipt,
) -> String {
  self.provider_bundle_digest
}

///|
pub fn CommissioningActionReceipt::action_id(
  self : CommissioningActionReceipt,
) -> String {
  self.action_id
}

///|
pub fn CommissioningActionReceipt::project_backend_id(
  self : CommissioningActionReceipt,
) -> @model.BackendId {
  self.project_backend_id
}

///|
pub fn CommissioningActionReceipt::lockwire_backend_id(
  self : CommissioningActionReceipt,
) -> @runtime.BackendId {
  self.lockwire_backend_id
}

///|
pub fn CommissioningActionReceipt::run_configuration_digest(
  self : CommissioningActionReceipt,
) -> String {
  self.run_configuration_digest
}

///|
pub fn CommissioningActionReceipt::activated_revision_digest(
  self : CommissioningActionReceipt,
) -> String {
  self.activated_revision_digest
}

///|
pub fn CommissioningActionReceipt::run_purpose(
  self : CommissioningActionReceipt,
) -> @isoassurance.RunPurpose {
  self.run_purpose
}

///|
pub fn CommissioningActionReceipt::permit_digest(
  self : CommissioningActionReceipt,
) -> String {
  self.permit_digest
}

///|
pub fn CommissioningActionReceipt::summary(
  self : CommissioningActionReceipt,
) -> String {
  self.summary
}

///|
pub fn CommissioningActionReceipt::facts(
  self : CommissioningActionReceipt,
) -> Array[String] {
  self.facts.copy()
}

///|
pub fn CommissioningActionReceipt::trace(
  self : CommissioningActionReceipt,
) -> @trace.RunTraceArtifact? {
  self.trace
}

///|
pub struct CommissioningActionRegistration {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
  priv action_id : String
  priv effects : Array[@activation.OperationEffect]
  priv routes : Array[RunnerBackendRoute]
  priv execute_fn : (@runtime.RunConfiguration, @runtime.BackendCatalog) -> CommissioningWorkReceipt raise ProviderCompositionError
}

///|
pub struct SelectedCommissioningAction {
  priv registration : CommissioningActionRegistration
  priv provider_bundle_digest : String
}

///|
pub fn CommissioningActionRegistration::new(
  provider_id~ : String,
  manifest_id~ : String,
  manifest_revision~ : Int,
  manifest_digest~ : String,
  action_id~ : String,
  effects~ : Array[@activation.OperationEffect],
  routes~ : Array[RunnerBackendRoute],
  execute_fn~ : (@runtime.RunConfiguration, @runtime.BackendCatalog) -> CommissioningWorkReceipt raise ProviderCompositionError,
) -> CommissioningActionRegistration raise ProviderCompositionError {
  if action_id.is_empty() ||
    manifest_revision <= 0 ||
    !provider_digest_is_valid(manifest_digest) ||
    routes.is_empty() ||
    effects.is_empty() {
    raise InvalidProviderManifest("invalid commissioning registration")
  }
  let route_copy = routes.copy()
  route_copy.sort_by(runner_route_compare)
  for index, route in route_copy {
    for other_index in (index + 1)..<route_copy.length() {
      let other = route_copy[other_index]
      if route.project_backend_id() == other.project_backend_id() &&
        route.project_mode() == other.project_mode() &&
        route.target() == other.target() {
        raise DuplicateProviderEntry("commissioning route", route.key())
      }
    }
  }
  let effect_copy = effects.copy()
  effect_copy.sort_by((left, right) => {
    provider_text_compare(left.label(), right.label())
  })
  for index in 1..<effect_copy.length() {
    if effect_copy[index - 1] == effect_copy[index] {
      raise DuplicateProviderEntry(
        "commissioning effect",
        effect_copy[index].label(),
      )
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
    action_id,
    effects: effect_copy,
    routes: route_copy,
    execute_fn,
  }
}

///|
pub fn CommissioningActionRegistration::provider_id(
  self : CommissioningActionRegistration,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn CommissioningActionRegistration::manifest_id(
  self : CommissioningActionRegistration,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn CommissioningActionRegistration::manifest_digest(
  self : CommissioningActionRegistration,
) -> String {
  self.manifest_digest
}

///|
pub fn CommissioningActionRegistration::manifest_revision(
  self : CommissioningActionRegistration,
) -> Int {
  self.manifest_revision
}

///|
pub fn CommissioningActionRegistration::action_id(
  self : CommissioningActionRegistration,
) -> String {
  self.action_id
}

///|
pub fn CommissioningActionRegistration::effects(
  self : CommissioningActionRegistration,
) -> Array[@activation.OperationEffect] {
  self.effects.copy()
}

///|
fn CommissioningActionRegistration::resolved_route(
  self : CommissioningActionRegistration,
  activated : @activation.ActivatedProjectRevision,
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> RunnerBackendRoute raise ProviderCompositionError {
  validate_provider_manifest_pin(
    activated,
    self.provider_id,
    self.manifest_id,
    self.manifest_revision,
    self.manifest_digest,
  )
  let plan = activated.plan()
  let matches = self.routes.filter(route => {
    route.project_backend_id() == plan.backend_id() &&
    route.project_mode() == plan.mode() &&
    route.target() == plan.target()
  })
  if matches.length() != 1 {
    raise RunnerRouteMismatch("commissioning action requires one exact route")
  }
  let route = matches[0]
  if !configuration.backend_id().equals(route.lockwire_backend_id()) ||
    configuration.backend_mode() != route.lockwire_mode() ||
    configuration.fault_enabled() != route.fault_enabled() ||
    catalog.digest().to_hex() != configuration.backend_catalog_digest().to_hex() {
    raise RunnerRouteMismatch(
      "commissioning configuration does not match fixed route",
    )
  }
  let backend = catalog.resolve(configuration.backend_id()) catch {
    error => raise RunnerRouteMismatch("\{Repr(error)}")
  }
  if backend.mode() != route.lockwire_mode() {
    raise RunnerRouteMismatch("catalog backend mode differs from action route")
  }
  route
}

///|
fn commissioning_action_binding_digest(
  registration : CommissioningActionRegistration,
  provider_bundle_digest : String,
  activated : @activation.ActivatedProjectRevision,
  route : RunnerBackendRoute,
  target_identity : String,
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> String raise ProviderCompositionError {
  if target_identity.is_empty() ||
    !provider_digest_is_valid(provider_bundle_digest) {
    raise RunnerRouteMismatch("commissioning binding identity is invalid")
  }
  let builder = StringBuilder::new()
  provider_field(builder, "scheme", "isochronon.provider-action-binding.v1")
  provider_field(builder, "provider-bundle-digest", provider_bundle_digest)
  provider_field(builder, "provider-id", registration.provider_id.value())
  provider_field(builder, "manifest-id", registration.manifest_id.value())
  provider_field(
    builder,
    "manifest-revision",
    registration.manifest_revision.to_string(),
  )
  provider_field(builder, "manifest-digest", registration.manifest_digest)
  provider_field(builder, "action-id", registration.action_id)
  provider_field(builder, "activated-digest", activated.pin().digest_hex())
  provider_field(builder, "plan-digest", activated.plan().digest_hex())
  provider_field(builder, "route", route.key())
  provider_field(builder, "target-identity", target_identity)
  provider_field(
    builder,
    "configuration-digest",
    configuration.digest().to_hex(),
  )
  provider_field(builder, "backend-catalog-digest", catalog.digest().to_hex())
  let content = try! @isocontent.CanonicalBytes::new(
    CommissioningActionBindingContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  content.digest().to_hex()
}

///|
pub fn SelectedCommissioningAction::resolved_backend_binding_digest(
  self : SelectedCommissioningAction,
  activated~ : @activation.ActivatedProjectRevision,
  target_identity~ : String,
  configuration~ : @runtime.RunConfiguration,
  catalog~ : @runtime.BackendCatalog,
) -> String raise ProviderCompositionError {
  let route = self.registration.resolved_route(
    activated, configuration, catalog,
  )
  commissioning_action_binding_digest(
    self.registration,
    self.provider_bundle_digest,
    activated,
    route,
    target_identity,
    configuration,
    catalog,
  )
}

///|
fn CommissioningActionRegistration::execute_admitted_internal(
  self : CommissioningActionRegistration,
  provider_bundle_digest : String,
  runnable~ : @activation.RunnableRevision,
  consumed~ : @activation.ConsumedRunPermit,
  target_identity~ : String,
  configuration~ : @runtime.RunConfiguration,
  catalog~ : @runtime.BackendCatalog,
) -> CommissioningActionReceipt raise ProviderCompositionError {
  let activated = runnable.activated()
  let plan = activated.plan()
  let route = self.resolved_route(activated, configuration, catalog)
  let binding_digest = commissioning_action_binding_digest(
    self, provider_bundle_digest, activated, route, target_identity, configuration,
    catalog,
  )
  let expected_subject = @activation.RunPermitSubject::provider_operation(
    self.action_id,
  ) catch {
    error => raise CommissioningPermitRejected("\{Repr(error)}")
  }
  if consumed.purpose() != @isoassurance.VerificationRun ||
    !consumed.activated_pin().equals(activated.pin()) ||
    consumed.runnable_digest() != runnable.pin().digest_hex() ||
    consumed.backend_id() != plan.backend_id() ||
    consumed.subject() != expected_subject ||
    consumed.resolved_backend_binding_digest() != binding_digest ||
    consumed.run_configuration_digest() != configuration.digest().to_hex() ||
    consumed.target_identity() != target_identity ||
    consumed.effects() != self.effects {
    raise CommissioningPermitRejected(
      "admitted permit does not match commissioning action",
    )
  }
  let work = (self.execute_fn)(configuration, catalog)
  {
    provider_id: self.provider_id,
    manifest_id: self.manifest_id,
    manifest_revision: self.manifest_revision,
    manifest_digest: self.manifest_digest,
    provider_bundle_digest,
    action_id: self.action_id,
    project_backend_id: plan.backend_id(),
    lockwire_backend_id: configuration.backend_id(),
    run_configuration_digest: configuration.digest().to_hex(),
    activated_revision_digest: activated.pin().digest_hex(),
    run_purpose: consumed.purpose(),
    permit_digest: consumed.permit_digest(),
    summary: work.summary(),
    facts: work.facts(),
    trace: work.trace(),
  }
}

///|
pub fn SelectedCommissioningAction::execute_admitted(
  self : SelectedCommissioningAction,
  runnable~ : @activation.RunnableRevision,
  consumed~ : @activation.ConsumedRunPermit,
  target_identity~ : String,
  configuration~ : @runtime.RunConfiguration,
  catalog~ : @runtime.BackendCatalog,
) -> CommissioningActionReceipt raise ProviderCompositionError {
  self.registration.execute_admitted_internal(
    self.provider_bundle_digest,
    runnable~,
    consumed~,
    target_identity~,
    configuration~,
    catalog~,
  )
}

///|
fn CommissioningActionRegistration::append_catalog_canonical(
  self : CommissioningActionRegistration,
  builder : StringBuilder,
) -> Unit {
  provider_field(builder, "action-provider", self.provider_id.value())
  provider_field(builder, "action-manifest", self.manifest_id.value())
  provider_field(
    builder,
    "action-manifest-revision",
    self.manifest_revision.to_string(),
  )
  provider_field(builder, "action-manifest-digest", self.manifest_digest)
  provider_field(builder, "action-id", self.action_id)
  for effect in self.effects {
    provider_field(builder, "action-effect", effect.label())
  }
  for route in self.routes {
    route.append_catalog_canonical(builder)
  }
}
