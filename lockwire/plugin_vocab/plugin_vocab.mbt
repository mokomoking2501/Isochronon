///|
/// Open vocabulary owned by the core plugin boundary.

///|
pub(all) extenum PluginDiagnosticKind {
  CoreDiagnostic
}

///|
pub fn plugin_diagnostic_kind_label(kind : PluginDiagnosticKind) -> String {
  match kind {
    CoreDiagnostic => "core"
    _ => "external"
  }
}

///|
pub(all) struct PluginAssetDescriptor {
  asset_id : String
  provider_id : String
  medium_family : String
} derive(Eq, Debug)

///|
pub fn PluginAssetDescriptor::make(
  asset_id~ : String,
  provider_id~ : String,
  medium_family~ : String,
) -> PluginAssetDescriptor {
  { asset_id, provider_id, medium_family }
}
