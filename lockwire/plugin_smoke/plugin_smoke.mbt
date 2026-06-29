///|
/// Smoke package for the pluginized protocol-asset call chain.

///|
pub(all) struct PluginCallChainReport {
  provider_id : String
  medium_family : String
  diagnostic_label : String
} derive(Eq, Debug)

///|
pub fn run_plugin_call_chain_smoke() -> PluginCallChainReport {
  let descriptor = @plugin_slot.describe_asset()
  {
    provider_id: descriptor.provider_id,
    medium_family: descriptor.medium_family,
    diagnostic_label: @plugin_vocab.plugin_diagnostic_kind_label(
      @plugin_mock_vocab.diagnostic_kind(),
    ),
  }
}
