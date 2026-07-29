///|
/// Provider-neutral descriptor for one embedded protocol adapter manifest.
///
/// The provider owns the immutable text and source identity. Consumers may
/// select and decode it, but this descriptor does not load code or read files.
pub(all) struct ProtocolAdapterManifestAsset {
  asset_id : String
  provider_id : String
  manifest_id : String
  manifest_digest : String
  text : String
  source_package_id : String
  source_symbol : String
} derive(Eq, Debug)

///|
pub fn ProtocolAdapterManifestAsset::make(
  asset_id~ : String,
  provider_id~ : String,
  manifest_id~ : String,
  manifest_digest~ : String,
  text~ : String,
  source_package_id~ : String,
  source_symbol~ : String,
) -> ProtocolAdapterManifestAsset {
  {
    asset_id,
    provider_id,
    manifest_id,
    manifest_digest,
    text,
    source_package_id,
    source_symbol,
  }
}

///|
pub fn ProtocolAdapterManifestAsset::copy(
  self : ProtocolAdapterManifestAsset,
) -> ProtocolAdapterManifestAsset {
  { ..self }
}
