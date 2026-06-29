///|
/// Example plugin companion vocabulary package.

///|
pub(all) extenum @plugin_vocab.PluginDiagnosticKind += {
  MockBackendSelected
}

///|
pub fn diagnostic_kind() -> @plugin_vocab.PluginDiagnosticKind {
  MockBackendSelected
}
