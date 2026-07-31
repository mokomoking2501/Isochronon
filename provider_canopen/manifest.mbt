///|
pub fn canopen_provider_manifest() -> @adapter.ProviderManifest {
  let profile = @profile_cia402.cia402_profile_manifest()
  try! @adapter.ProviderManifest::new(
    provider_id="provider.canopen",
    manifest_id="canopen.typed",
    revision=1,
    interface_version=1,
    profiles=[
      try! @adapter.ProfileRequirement::new(
        profile_id=profile.profile_id(),
        revision=profile.revision(),
        digest=profile.digest_hex(),
      ),
    ],
    binding_ids=canopen_cia402_bindings(node_id=1).map(binding => {
      binding.binding_id()
    }),
    runner_ids=[],
    action_ids=[],
  )
}

///|
pub fn canopen_provider_bundle() -> @adapter.ProviderBundle {
  try! @adapter.ProviderBundle::new(
    manifest=canopen_provider_manifest(),
    bindings=canopen_cia402_bindings(node_id=1),
    runners=[],
    actions=[],
  )
}
