///|
pub(all) suberror ProviderCompositionError {
  InvalidProviderManifest(String)
  DuplicateProviderEntry(String, String)
  MissingProviderBundle(String, String)
  ProviderIdentityMismatch(String)
  RunnerRouteMismatch(String)
  RunnerLifecycleMismatch(String)
  CommissioningPermitRejected(String)
  ProviderExecutionFailed(String)
} derive(Eq, Debug)

///|
pub(all) enum ProviderManifestContentDomain {
  ProviderManifestContent
}

///|
pub impl @isocontent.ContentDomain for ProviderManifestContentDomain with fn separator(
  _self,
) {
  "isochronon.provider-manifest"
}

///|
pub struct ProfileRequirement {
  priv profile_id : String
  priv revision : Int
  priv digest : String
} derive(Eq, Debug)

///|
pub fn ProfileRequirement::new(
  profile_id~ : String,
  revision~ : Int,
  digest~ : String,
) -> ProfileRequirement raise ProviderCompositionError {
  if profile_id.is_empty() || revision <= 0 || !provider_digest_is_valid(digest) {
    raise InvalidProviderManifest("invalid profile requirement")
  }
  { profile_id, revision, digest }
}

///|
pub fn ProfileRequirement::profile_id(self : ProfileRequirement) -> String {
  self.profile_id
}

///|
pub fn ProfileRequirement::revision(self : ProfileRequirement) -> Int {
  self.revision
}

///|
pub fn ProfileRequirement::digest(self : ProfileRequirement) -> String {
  self.digest
}

///|
pub struct ProviderManifest {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv revision : Int
  priv interface_version : Int
  priv profiles : Array[ProfileRequirement]
  priv binding_ids : Array[String]
  priv runner_ids : Array[@model.RunnerId]
  priv action_ids : Array[String]
  priv digest : @isocontent.ContentDigest[ProviderManifestContentDomain]
}

///|
pub fn ProviderManifest::new(
  provider_id~ : String,
  manifest_id~ : String,
  revision~ : Int,
  interface_version~ : Int,
  profiles~ : Array[ProfileRequirement],
  binding_ids~ : Array[String],
  runner_ids~ : Array[String],
  action_ids~ : Array[String],
) -> ProviderManifest raise ProviderCompositionError {
  if revision <= 0 || interface_version <= 0 {
    raise InvalidProviderManifest(
      "manifest revision and interface version must be positive",
    )
  }
  let provider = @model.provider_id(provider_id) catch {
    error => raise InvalidProviderManifest("\{Repr(error)}")
  }
  let manifest = @model.manifest_id(manifest_id) catch {
    error => raise InvalidProviderManifest("\{Repr(error)}")
  }
  let profile_copy = profiles.copy()
  profile_copy.sort_by((left, right) => {
    provider_text_compare(
      profile_requirement_key(left),
      profile_requirement_key(right),
    )
  })
  ensure_unique_profiles(profile_copy)
  let bindings = canonical_strings("binding", binding_ids)
  let actions = canonical_strings("action", action_ids)
  let runners : Array[@model.RunnerId] = []
  for runner_id in canonical_strings("runner", runner_ids) {
    runners.push(
      @model.runner_id(runner_id) catch {
        error => raise InvalidProviderManifest("\{Repr(error)}")
      },
    )
  }
  let canonical = provider_manifest_canonical(
    provider, manifest, revision, interface_version, profile_copy, bindings, runners,
    actions,
  )
  {
    provider_id: provider,
    manifest_id: manifest,
    revision,
    interface_version,
    profiles: profile_copy,
    binding_ids: bindings,
    runner_ids: runners,
    action_ids: actions,
    digest: canonical.digest(),
  }
}

///|
pub fn ProviderManifest::provider_id(
  self : ProviderManifest,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn ProviderManifest::manifest_id(
  self : ProviderManifest,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn ProviderManifest::revision(self : ProviderManifest) -> Int {
  self.revision
}

///|
pub fn ProviderManifest::interface_version(self : ProviderManifest) -> Int {
  self.interface_version
}

///|
pub fn ProviderManifest::profiles(
  self : ProviderManifest,
) -> Array[ProfileRequirement] {
  self.profiles.copy()
}

///|
pub fn ProviderManifest::binding_ids(self : ProviderManifest) -> Array[String] {
  self.binding_ids.copy()
}

///|
pub fn ProviderManifest::runner_ids(
  self : ProviderManifest,
) -> Array[@model.RunnerId] {
  self.runner_ids.copy()
}

///|
pub fn ProviderManifest::action_ids(self : ProviderManifest) -> Array[String] {
  self.action_ids.copy()
}

///|
pub fn ProviderManifest::digest_hex(self : ProviderManifest) -> String {
  self.digest.to_hex()
}

///|
fn provider_manifest_canonical(
  provider_id : @model.ProviderId,
  manifest_id : @model.ManifestId,
  revision : Int,
  interface_version : Int,
  profiles : ArrayView[ProfileRequirement],
  bindings : ArrayView[String],
  runners : ArrayView[@model.RunnerId],
  actions : ArrayView[String],
) -> @isocontent.CanonicalBytes[ProviderManifestContentDomain] {
  let builder = StringBuilder::new()
  provider_field(builder, "provider", provider_id.value())
  provider_field(builder, "manifest", manifest_id.value())
  provider_field(builder, "revision", revision.to_string())
  provider_field(builder, "interface", interface_version.to_string())
  for profile in profiles {
    provider_field(builder, "profile", profile_requirement_key(profile))
  }
  for binding in bindings {
    provider_field(builder, "binding", binding)
  }
  for runner in runners {
    provider_field(builder, "runner", runner.value())
  }
  for action in actions {
    provider_field(builder, "action", action)
  }
  try! @isocontent.CanonicalBytes::new(
    ProviderManifestContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
}

///|
fn ensure_unique_profiles(
  profiles : ArrayView[ProfileRequirement],
) -> Unit raise ProviderCompositionError {
  for index, profile in profiles {
    for other_index in (index + 1)..<profiles.length() {
      if profile.profile_id() == profiles[other_index].profile_id() {
        raise DuplicateProviderEntry("profile", profile.profile_id())
      }
    }
  }
}

///|
fn canonical_strings(
  kind : String,
  values : ArrayView[String],
) -> Array[String] raise ProviderCompositionError {
  let copy : Array[String] = values.to_owned()
  for value in copy {
    if value.is_empty() {
      raise InvalidProviderManifest(kind + " identity must not be empty")
    }
  }
  copy.sort_by(provider_text_compare)
  for index, value in copy {
    for other_index in (index + 1)..<copy.length() {
      if value == copy[other_index] {
        raise DuplicateProviderEntry(kind, value)
      }
    }
  }
  copy
}

///|
fn profile_requirement_key(profile : ProfileRequirement) -> String {
  let builder = StringBuilder::new()
  provider_field(builder, "profile-id", profile.profile_id())
  provider_field(builder, "revision", profile.revision().to_string())
  provider_field(builder, "digest", profile.digest())
  builder.to_string()
}

///|
fn provider_field(
  builder : StringBuilder,
  name : String,
  value : String,
) -> Unit {
  builder.write_string(name.length().to_string())
  builder.write_char(':')
  builder.write_string(name)
  builder.write_char('=')
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('\n')
}

///|
fn provider_text_compare(left : String, right : String) -> Int {
  left.compare(right)
}

///|
fn provider_digest_is_valid(value : String) -> Bool {
  if value.length() != 64 {
    return false
  }
  for char in value {
    if !((char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')) {
      return false
    }
  }
  true
}
