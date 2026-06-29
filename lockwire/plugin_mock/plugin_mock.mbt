///|
/// Example virtual-slot implementation used to validate the module call chain.

///|
pub fn describe_asset() -> @plugin_vocab.PluginAssetDescriptor {
  @plugin_vocab.PluginAssetDescriptor::make(
    asset_id="mock.medium.sixpack",
    provider_id="lockwire.plugin_mock",
    medium_family="mock",
  )
}
