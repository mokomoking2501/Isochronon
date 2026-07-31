///|
/// Require one exact provider manifest pin from the immutable project
/// inspection. Registrations cannot be executed by provider id alone.
fn validate_provider_manifest_pin(
  activated : @activation.ActivatedProjectRevision,
  provider_id : @model.ProviderId,
  manifest_id : @model.ManifestId,
  manifest_revision : Int,
  manifest_digest : String,
) -> Unit raise ProviderCompositionError {
  let matches = activated
    .inspection()
    .resolved_dependencies()
    .filter(dependency => {
      match dependency.identity() {
        @activation.ProviderManifestIdentity(provider, manifest) =>
          provider == provider_id && manifest == manifest_id
        _ => false
      }
    })
  if matches.length() != 1 {
    raise ProviderIdentityMismatch(
      "activated revision does not contain one exact provider manifest",
    )
  }
  let selected = matches[0]
  if selected.revision() != manifest_revision ||
    selected.digest() != manifest_digest {
    raise ProviderIdentityMismatch(
      "provider registration revision or digest differs from activated pin",
    )
  }
}

///|
fn validate_provider_profile_pins(
  activated : @activation.ActivatedProjectRevision,
  requirements : ArrayView[ProfileRequirement],
) -> Unit raise ProviderCompositionError {
  let dependencies = activated.inspection().resolved_dependencies()
  for requirement in requirements {
    let matches = dependencies.filter(dependency => {
      match dependency.identity() {
        @activation.ProfileIdentity(profile_id) =>
          profile_id == requirement.profile_id()
        _ => false
      }
    })
    if matches.length() != 1 {
      raise ProviderIdentityMismatch(
        "activated revision does not contain one exact required profile",
      )
    }
    let selected = matches[0]
    if selected.revision() != requirement.revision() ||
      selected.digest() != requirement.digest() {
      raise ProviderIdentityMismatch(
        "provider profile requirement differs from activated pin",
      )
    }
  }
}
