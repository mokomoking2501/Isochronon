///|
/// Typed, provider-independent identity of the CiA 402 profile release.
pub(all) enum ProfileManifestContentDomain {
  ProfileManifestContent
}

///|
pub impl @isocontent.ContentDomain for ProfileManifestContentDomain with fn separator(
  _self,
) {
  "isochronon.profile-manifest"
}

///|
pub struct ProfileManifest {
  priv profile_id : String
  priv revision : Int
  priv contract_ids : Array[String]
  priv protocol_ids : Array[String]
  priv digest : @isocontent.ContentDigest[ProfileManifestContentDomain]
}

///|
pub fn ProfileManifest::profile_id(self : ProfileManifest) -> String {
  self.profile_id
}

///|
pub fn ProfileManifest::revision(self : ProfileManifest) -> Int {
  self.revision
}

///|
pub fn ProfileManifest::contract_ids(self : ProfileManifest) -> Array[String] {
  self.contract_ids.copy()
}

///|
pub fn ProfileManifest::protocol_ids(self : ProfileManifest) -> Array[String] {
  self.protocol_ids.copy()
}

///|
pub fn ProfileManifest::digest_hex(self : ProfileManifest) -> String {
  self.digest.to_hex()
}

///|
pub fn cia402_profile_manifest() -> ProfileManifest {
  let contract_ids = [
    "axis.actual_position", "axis.controlword", "axis.fault", "axis.mode", "axis.statusword",
    "axis.target_position",
  ]
  let protocol_ids = ["CiA402EnableFaultReset"]
  let canonical = try! @isocontent.CanonicalBytes::new(
    ProfileManifestContent,
    schema_version=1,
    @utf8.encode(
      "profile=cia402\nrevision=1\ncontracts=" +
      contract_ids.join(",") +
      "\nprotocols=" +
      protocol_ids.join(","),
    ),
  )
  {
    profile_id: "cia402",
    revision: 1,
    contract_ids,
    protocol_ids,
    digest: canonical.digest(),
  }
}
