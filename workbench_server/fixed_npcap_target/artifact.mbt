///|
pub fn FixedNpcapPreflightArtifact::status(
  self : FixedNpcapPreflightArtifact,
) -> FixedNpcapPreflightStatus {
  self.status
}

///|
pub fn FixedNpcapPreflightArtifact::issues(
  self : FixedNpcapPreflightArtifact,
) -> Array[FixedNpcapPreflightIssue] {
  self.issues.copy()
}

///|
pub fn FixedNpcapPreflightArtifact::observed_at_ns(
  self : FixedNpcapPreflightArtifact,
) -> Int64 {
  self.observed_at_ns
}

///|
pub fn FixedNpcapPreflightArtifact::loader_verified(
  self : FixedNpcapPreflightArtifact,
) -> Bool {
  self.loader_verified
}

///|
pub fn FixedNpcapPreflightArtifact::interface_listed(
  self : FixedNpcapPreflightArtifact,
) -> Bool {
  self.interface_listed
}

///|
pub fn FixedNpcapPreflightArtifact::interface_count(
  self : FixedNpcapPreflightArtifact,
) -> Int {
  self.interface_count
}

///|
pub fn FixedNpcapPreflightArtifact::listing_digest(
  self : FixedNpcapPreflightArtifact,
) -> Int {
  self.listing_digest
}

///|
pub fn FixedNpcapPreflightArtifact::observation(
  self : FixedNpcapPreflightArtifact,
) -> @native.NativeNpcapInterfaceObservation? {
  self.observation
}

///|
pub fn FixedNpcapPreflightArtifact::declared_config(
  _self : FixedNpcapPreflightArtifact,
) -> @native.NativeLinkSessionConfig {
  fixed_npcap_link_config()
}

///|
pub fn FixedNpcapPreflightArtifact::loader_identity(
  _self : FixedNpcapPreflightArtifact,
) -> @native.NativeNpcapLoaderIdentity {
  try! fixed_npcap_loader_identity()
}

///|
pub fn FixedNpcapPreflightArtifact::dumpcap_identity(
  _self : FixedNpcapPreflightArtifact,
) -> @pcapng.HostToolIdentity {
  try! fixed_npcap_dumpcap_identity()
}

///|
pub fn FixedNpcapPreflightArtifact::tshark_identity(
  _self : FixedNpcapPreflightArtifact,
) -> @pcapng.HostToolIdentity {
  try! fixed_npcap_tshark_identity()
}

///|
pub fn FixedNpcapPreflightArtifact::dumpcap_verified(
  self : FixedNpcapPreflightArtifact,
) -> Bool {
  self.dumpcap_verified
}

///|
pub fn FixedNpcapPreflightArtifact::tshark_verified(
  self : FixedNpcapPreflightArtifact,
) -> Bool {
  self.tshark_verified
}

///|
pub fn FixedNpcapPreflightArtifact::binding_digest(
  self : FixedNpcapPreflightArtifact,
) -> String? {
  self.binding_digest
}

///|
pub fn FixedNpcapPreflightArtifact::catalog_digest(
  self : FixedNpcapPreflightArtifact,
) -> String? {
  self.catalog_digest
}

///|
pub fn FixedNpcapPreflightArtifact::canonical_bytes(
  self : FixedNpcapPreflightArtifact,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn FixedNpcapPreflightArtifact::digest_hex(
  self : FixedNpcapPreflightArtifact,
) -> String {
  self.digest
}

///|
pub fn FixedNpcapPreflightArtifact::passes_no_open_boundary(
  self : FixedNpcapPreflightArtifact,
) -> Bool {
  self.issues.length() <= 11 &&
  self.digest.length() == 64 &&
  (
    (
      self.status == FixedNpcapPreflightReady &&
      self.issues.is_empty() &&
      self.binding_digest is Some(_) &&
      self.catalog_digest is Some(_)
    ) ||
    (self.status == FixedNpcapPreflightRejected && !self.issues.is_empty())
  )
}

///|
/// Rebuild the exact runtime target from a persisted Ready artifact without
/// enumerating or opening the adapter. Callers must still invoke `reobserve`
/// immediately before a live session open.
pub fn FixedNpcapPreflightArtifact::ready_target(
  self : FixedNpcapPreflightArtifact,
) -> FixedNpcapHostTarget raise FixedNpcapTargetError {
  if self.status() != FixedNpcapPreflightReady ||
    !self.passes_no_open_boundary() {
    raise InvalidFixedNpcapTarget(
      "persisted preflight is not eligible to rebuild the fixed target",
    )
  }
  guard self.observation() is Some(observation) else {
    raise InvalidFixedNpcapTarget(
      "Ready preflight is missing its interface observation",
    )
  }
  let target = FixedNpcapHostTarget::from_ready_observation(
    observation,
    preflight_digest=self.digest_hex(),
  )
  if self.binding_digest() != Some(target.binding().digest().to_hex()) ||
    self.catalog_digest() != Some(target.catalog().digest().to_hex()) {
    raise InvalidFixedNpcapTarget(
      "persisted preflight no longer derives the same backend resources",
    )
  }
  target
}

///|
pub fn FixedNpcapPreflightArtifact::canonical_json(
  self : FixedNpcapPreflightArtifact,
) -> String {
  let config = fixed_npcap_link_config()
  let loader = try! fixed_npcap_loader_identity()
  let dumpcap = try! fixed_npcap_dumpcap_identity()
  let tshark = try! fixed_npcap_tshark_identity()
  let observation_available = self.observation is Some(_)
  let (
    interface_name,
    interface_guid,
    interface_luid,
    interface_index,
    current_mac,
    permanent_mac,
    media_connect_state,
    link_up,
    transmit_speed_bps,
    receive_speed_bps,
  ) = match self.observation {
    None => ("", "", "", 0, "", "", 0, false, "0", "0")
    Some(value) =>
      (
        value.npf_interface_name(),
        value.interface_guid(),
        value.interface_luid(),
        value.interface_index(),
        value.current_mac(),
        value.permanent_mac(),
        value.media_connect_state(),
        value.link_up(),
        value.transmit_speed_bps().to_string(),
        value.receive_speed_bps().to_string(),
      )
  }
  ToJson::to_json(FixedNpcapPreflightJson::{
    schema: "isochronon.fixed-npcap-preflight.v1",
    status: self.status.label(),
    issues: self.issues.map(issue => issue.label()),
    digest: self.digest,
    target_identity: fixed_npcap_target_identity,
    clock_domain: "native-monotonic",
    ethertype: config.ethertype,
    filter_expression: config.filter_expression,
    wpcap_path: loader.wpcap_path(),
    wpcap_sha256: loader.wpcap_sha256(),
    packet_path: loader.packet_path(),
    packet_sha256: loader.packet_sha256(),
    dumpcap_path: dumpcap.absolute_path(),
    dumpcap_version: dumpcap.version(),
    dumpcap_sha256: dumpcap.sha256(),
    tshark_path: tshark.absolute_path(),
    tshark_version: tshark.version(),
    tshark_sha256: tshark.sha256(),
    observed_at_ns: self.observed_at_ns.to_string(),
    loader_verified: self.loader_verified,
    interface_listed: self.interface_listed,
    interface_count: self.interface_count,
    listing_digest: self.listing_digest,
    observation_available,
    interface_name,
    interface_guid,
    interface_luid,
    interface_index,
    current_mac,
    permanent_mac,
    media_connect_state,
    link_up,
    transmit_speed_bps,
    receive_speed_bps,
    dumpcap_verified: self.dumpcap_verified,
    tshark_verified: self.tshark_verified,
    binding_digest: self.binding_digest.unwrap_or(""),
    catalog_digest: self.catalog_digest.unwrap_or(""),
    adapter_opened: false,
    capture_started: false,
    frames_transmitted: false,
    live_evidence: false,
  }).stringify()
}

///|
pub fn FixedNpcapPreflightResult::artifact(
  self : FixedNpcapPreflightResult,
) -> FixedNpcapPreflightArtifact {
  self.artifact
}

///|
pub fn FixedNpcapPreflightResult::target(
  self : FixedNpcapPreflightResult,
) -> FixedNpcapHostTarget? {
  self.target
}

///|
pub fn FixedNpcapPreflightResult::is_ready(
  self : FixedNpcapPreflightResult,
) -> Bool {
  self.target is Some(_) && self.artifact.status() == FixedNpcapPreflightReady
}
