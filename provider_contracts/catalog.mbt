///|
pub(all) enum ProviderBundleCatalogContentDomain {
  ProviderBundleCatalogContent
}

///|
pub(all) enum ProviderBundleContentDomain {
  ProviderBundleContent
}

///|
pub impl @isocontent.ContentDomain for ProviderBundleCatalogContentDomain with fn separator(
  _self,
) {
  "isochronon.provider-bundle-catalog"
}

///|
pub impl @isocontent.ContentDomain for ProviderBundleContentDomain with fn separator(
  _self,
) {
  "isochronon.provider-bundle"
}

///|
pub struct ProviderBundle {
  priv manifest : ProviderManifest
  priv bindings : Array[ResolvedProviderBinding]
  priv runners : Array[RunnerAdapterRegistration]
  priv actions : Array[CommissioningActionRegistration]
  priv digest : @isocontent.ContentDigest[ProviderBundleContentDomain]
}

///|
pub fn ProviderBundle::new(
  manifest~ : ProviderManifest,
  bindings~ : Array[ResolvedProviderBinding],
  runners~ : Array[RunnerAdapterRegistration],
  actions~ : Array[CommissioningActionRegistration],
) -> ProviderBundle raise ProviderCompositionError {
  let binding_copy = bindings.copy()
  let runner_copy = runners.copy()
  let action_copy = actions.copy()
  binding_copy.sort_by((left, right) => {
    provider_text_compare(left.binding_id(), right.binding_id())
  })
  runner_copy.sort_by((left, right) => {
    provider_text_compare(left.runner_id().value(), right.runner_id().value())
  })
  action_copy.sort_by((left, right) => {
    provider_text_compare(left.action_id(), right.action_id())
  })
  let binding_ids = binding_copy.map(binding => binding.binding_id())
  let declared_bindings = manifest.binding_ids()
  if binding_ids != declared_bindings {
    raise ProviderIdentityMismatch(
      "manifest binding entries must be consumed exactly once",
    )
  }
  let runner_ids = runner_copy.map(runner => runner.runner_id().value())
  let declared_runners = manifest.runner_ids().map(runner => runner.value())
  if runner_ids != declared_runners {
    raise ProviderIdentityMismatch(
      "manifest runner entries must be consumed exactly once",
    )
  }
  let action_ids = action_copy.map(action => action.action_id())
  action_ids.sort_by(provider_text_compare)
  if action_ids != manifest.action_ids() {
    raise ProviderIdentityMismatch(
      "manifest action entries must be consumed exactly once",
    )
  }
  for binding in binding_copy {
    if binding.provider_id() != manifest.provider_id().value() {
      raise ProviderIdentityMismatch("binding provider differs from manifest")
    }
  }
  for runner in runner_copy {
    if runner.provider_id() != manifest.provider_id() ||
      runner.manifest_id() != manifest.manifest_id() ||
      runner.manifest_revision() != manifest.revision() ||
      runner.manifest_digest() != manifest.digest_hex() {
      raise ProviderIdentityMismatch(
        "runner registration differs from manifest",
      )
    }
  }
  for action in action_copy {
    if action.provider_id() != manifest.provider_id() ||
      action.manifest_id() != manifest.manifest_id() ||
      action.manifest_revision() != manifest.revision() ||
      action.manifest_digest() != manifest.digest_hex() {
      raise ProviderIdentityMismatch(
        "action registration differs from manifest",
      )
    }
  }
  let builder = StringBuilder::new()
  append_provider_bundle_canonical(
    manifest, binding_copy, runner_copy, action_copy, builder,
  )
  let canonical = try! @isocontent.CanonicalBytes::new(
    ProviderBundleContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  {
    manifest,
    bindings: binding_copy,
    runners: runner_copy,
    actions: action_copy,
    digest: canonical.digest(),
  }
}

///|
pub fn ProviderBundle::manifest(self : ProviderBundle) -> ProviderManifest {
  self.manifest
}

///|
pub fn ProviderBundle::bindings(
  self : ProviderBundle,
) -> Array[ResolvedProviderBinding] {
  self.bindings.copy()
}

///|
pub fn ProviderBundle::runners(
  self : ProviderBundle,
) -> Array[RunnerAdapterRegistration] {
  self.runners.copy()
}

///|
pub fn ProviderBundle::actions(
  self : ProviderBundle,
) -> Array[CommissioningActionRegistration] {
  self.actions.copy()
}

///|
pub fn ProviderBundle::digest_hex(self : ProviderBundle) -> String {
  self.digest.to_hex()
}

///|
fn ProviderBundle::resolve_runner(
  self : ProviderBundle,
  runner_id : @model.RunnerId,
) -> RunnerAdapterRegistration raise ProviderCompositionError {
  let matches = self.runners.filter(runner => runner.runner_id() == runner_id)
  if matches.length() != 1 {
    raise MissingProviderBundle(
      self.manifest.provider_id().value(),
      "runner:" + runner_id.value(),
    )
  }
  matches[0]
}

///|
fn ProviderBundle::resolve_action(
  self : ProviderBundle,
  action_id : String,
) -> CommissioningActionRegistration raise ProviderCompositionError {
  let matches = self.actions.filter(action => action.action_id() == action_id)
  if matches.length() != 1 {
    raise MissingProviderBundle(
      self.manifest.provider_id().value(),
      "action:" + action_id,
    )
  }
  matches[0]
}

///|
pub struct ProviderBundleCatalog {
  priv bundles : Array[ProviderBundle]
  priv digest : @isocontent.ContentDigest[ProviderBundleCatalogContentDomain]
}

///|
pub fn ProviderBundleCatalog::new(
  bundles : Array[ProviderBundle],
) -> ProviderBundleCatalog raise ProviderCompositionError {
  if bundles.is_empty() {
    raise InvalidProviderManifest("provider bundle catalog must not be empty")
  }
  let copy = bundles.copy()
  for index, bundle in copy {
    let manifest = bundle.manifest()
    for other_index in (index + 1)..<copy.length() {
      let other = copy[other_index].manifest()
      if manifest.provider_id() == other.provider_id() &&
        manifest.manifest_id() == other.manifest_id() {
        raise DuplicateProviderEntry(
          "provider manifest",
          manifest.provider_id().value() + "/" + manifest.manifest_id().value(),
        )
      }
    }
  }
  copy.sort_by((left, right) => {
    let left_manifest = left.manifest()
    let right_manifest = right.manifest()
    let provider_order = provider_text_compare(
      left_manifest.provider_id().value(),
      right_manifest.provider_id().value(),
    )
    if provider_order != 0 {
      return provider_order
    }
    provider_text_compare(
      left_manifest.manifest_id().value(),
      right_manifest.manifest_id().value(),
    )
  })
  let builder = StringBuilder::new()
  for bundle in copy {
    let manifest = bundle.manifest()
    provider_field(builder, "bundle-provider", manifest.provider_id().value())
    provider_field(builder, "bundle-manifest", manifest.manifest_id().value())
    provider_field(builder, "bundle-digest", bundle.digest_hex())
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    ProviderBundleCatalogContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  { bundles: copy, digest: canonical.digest() }
}

///|
pub fn ProviderBundleCatalog::count(self : ProviderBundleCatalog) -> Int {
  self.bundles.length()
}

///|
pub fn ProviderBundleCatalog::digest_hex(
  self : ProviderBundleCatalog,
) -> String {
  self.digest.to_hex()
}

///|
pub fn ProviderBundleCatalog::resolve(
  self : ProviderBundleCatalog,
  provider_id~ : @model.ProviderId,
  manifest_id~ : @model.ManifestId,
  revision~ : Int,
  digest~ : String,
) -> ProviderBundle raise ProviderCompositionError {
  let identity_matches = self.bundles.filter(bundle => {
    let manifest = bundle.manifest()
    manifest.provider_id() == provider_id &&
    manifest.manifest_id() == manifest_id
  })
  if identity_matches.length() != 1 {
    raise MissingProviderBundle(provider_id.value(), manifest_id.value())
  }
  let selected = identity_matches[0]
  let manifest = selected.manifest()
  if manifest.revision() != revision || manifest.digest_hex() != digest {
    raise ProviderIdentityMismatch(
      "selected provider manifest revision or digest differs",
    )
  }
  selected
}

///|
/// Resolve the exact manifest pin already accepted by AR4 activation, then
/// verify every profile required by that provider is present with the same
/// revision and digest. Additional unselected catalog bundles are irrelevant.
pub fn ProviderBundleCatalog::resolve_for_activated(
  self : ProviderBundleCatalog,
  activated~ : @activation.ActivatedProjectRevision,
  provider_id~ : @model.ProviderId,
) -> ProviderBundle raise ProviderCompositionError {
  let matches = activated
    .inspection()
    .resolved_dependencies()
    .filter(dependency => {
      match dependency.identity() {
        @activation.ProviderManifestIdentity(provider, _) =>
          provider == provider_id
        _ => false
      }
    })
  if matches.length() != 1 {
    raise MissingProviderBundle(
      provider_id.value(),
      "activated provider manifest pin",
    )
  }
  let selected = matches[0]
  guard selected.identity()
    is @activation.ProviderManifestIdentity(_, manifest_id) else {
    raise ProviderIdentityMismatch(
      "resolved provider dependency has the wrong identity kind",
    )
  }
  let bundle = self.resolve(
    provider_id~,
    manifest_id~,
    revision=selected.revision(),
    digest=selected.digest(),
  )
  validate_provider_profile_pins(activated, bundle.manifest().profiles())
  bundle
}

///|
pub fn ProviderBundleCatalog::select_runner_for_activated(
  self : ProviderBundleCatalog,
  activated~ : @activation.ActivatedProjectRevision,
  provider_id~ : @model.ProviderId,
  runner_id~ : @model.RunnerId,
) -> SelectedRunnerAdapter raise ProviderCompositionError {
  let bundle = self.resolve_for_activated(activated~, provider_id~)
  {
    registration: bundle.resolve_runner(runner_id),
    provider_bundle_digest: bundle.digest_hex(),
  }
}

///|
pub fn ProviderBundleCatalog::select_action_for_activated(
  self : ProviderBundleCatalog,
  activated~ : @activation.ActivatedProjectRevision,
  provider_id~ : @model.ProviderId,
  action_id~ : String,
) -> SelectedCommissioningAction raise ProviderCompositionError {
  let bundle = self.resolve_for_activated(activated~, provider_id~)
  {
    registration: bundle.resolve_action(action_id),
    provider_bundle_digest: bundle.digest_hex(),
  }
}

///|
fn append_provider_bundle_canonical(
  manifest : ProviderManifest,
  bindings : ArrayView[ResolvedProviderBinding],
  runners : ArrayView[RunnerAdapterRegistration],
  actions : ArrayView[CommissioningActionRegistration],
  builder : StringBuilder,
) -> Unit {
  provider_field(builder, "bundle-provider", manifest.provider_id().value())
  provider_field(builder, "bundle-manifest", manifest.manifest_id().value())
  provider_field(
    builder,
    "bundle-manifest-revision",
    manifest.revision().to_string(),
  )
  provider_field(builder, "bundle-manifest-digest", manifest.digest_hex())
  for binding in bindings {
    append_binding_catalog_canonical(binding, builder)
  }
  for runner in runners {
    runner.append_catalog_canonical(builder)
  }
  for action in actions {
    action.append_catalog_canonical(builder)
  }
}

///|
fn append_binding_catalog_canonical(
  binding : ResolvedProviderBinding,
  builder : StringBuilder,
) -> Unit {
  provider_field(builder, "binding-id", binding.binding_id())
  provider_field(builder, "binding-contract", binding.contract_id().value())
  provider_field(builder, "binding-provider", binding.provider_id())
  provider_field(builder, "binding-medium", binding.medium_id())
  provider_field(builder, "binding-label", binding.label())
  provider_field(
    builder,
    "binding-direction",
    match binding.direction() {
      Some(direction) => direction.label()
      None => "none"
    },
  )
  provider_field(builder, "binding-producer", binding.producer().label())
  provider_field(builder, "binding-address", binding.address())
  provider_field(builder, "binding-codec", binding.codec())
  match binding.value_source() {
    BlobInteger => provider_field(builder, "binding-value-source", "integer")
    BlobBoolean => provider_field(builder, "binding-value-source", "boolean")
    BlobText => provider_field(builder, "binding-value-source", "text")
    FixedState(state) => {
      provider_field(builder, "binding-value-source", "fixed-state")
      provider_field(builder, "binding-fixed-state", state)
    }
  }
}
