///|
pub fn modbus_provider_manifest() -> @adapter.ProviderManifest {
  try! @adapter.ProviderManifest::new(
    provider_id="provider.modbus",
    manifest_id="modbus.typed",
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids=modbus_register_bindings(unit_id=1).map(binding => {
      binding.binding_id()
    }),
    runner_ids=[],
    action_ids=[],
  )
}

///|
pub fn modbus_provider_bundle() -> @adapter.ProviderBundle {
  try! @adapter.ProviderBundle::new(
    manifest=modbus_provider_manifest(),
    bindings=modbus_register_bindings(unit_id=1),
    runners=[],
    actions=[],
  )
}
