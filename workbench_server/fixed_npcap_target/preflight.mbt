///|
priv enum FixedNpcapPreflightContentDomain {
  FixedNpcapPreflightContent
}

///|
impl @isocontent.ContentDomain for FixedNpcapPreflightContentDomain with fn separator(
  _,
) {
  "isochronon.fixed-npcap-preflight"
}

///|
pub(all) enum FixedNpcapPreflightStatus {
  FixedNpcapPreflightReady
  FixedNpcapPreflightRejected
} derive(Eq, Debug)

///|
pub fn FixedNpcapPreflightStatus::label(
  self : FixedNpcapPreflightStatus,
) -> String {
  match self {
    FixedNpcapPreflightReady => "ready"
    FixedNpcapPreflightRejected => "rejected"
  }
}

///|
pub(all) enum FixedNpcapPreflightIssue {
  UnsupportedPlatform
  LoaderRejected
  InventoryRejected
  InterfaceNotListed
  ObservationUnavailable
  TargetIdentityMismatch
  LinkOffline
  LinkSpeedMismatch
  DumpcapIdentityMismatch
  TsharkIdentityMismatch
  BindingRejected
} derive(Eq, Debug)

///|
pub fn FixedNpcapPreflightIssue::label(
  self : FixedNpcapPreflightIssue,
) -> String {
  match self {
    UnsupportedPlatform => "unsupported-platform"
    LoaderRejected => "loader-rejected"
    InventoryRejected => "inventory-rejected"
    InterfaceNotListed => "interface-not-listed"
    ObservationUnavailable => "observation-unavailable"
    TargetIdentityMismatch => "target-identity-mismatch"
    LinkOffline => "link-offline"
    LinkSpeedMismatch => "link-speed-mismatch"
    DumpcapIdentityMismatch => "dumpcap-identity-mismatch"
    TsharkIdentityMismatch => "tshark-identity-mismatch"
    BindingRejected => "binding-rejected"
  }
}

///|
pub struct FixedNpcapPreflightArtifact {
  priv status : FixedNpcapPreflightStatus
  priv issues : Array[FixedNpcapPreflightIssue]
  priv observed_at_ns : Int64
  priv loader_verified : Bool
  priv interface_listed : Bool
  priv interface_count : Int
  priv listing_digest : Int
  priv observation : @native.NativeNpcapInterfaceObservation?
  priv dumpcap_verified : Bool
  priv tshark_verified : Bool
  priv binding_digest : String?
  priv catalog_digest : String?
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub struct FixedNpcapPreflightResult {
  priv artifact : FixedNpcapPreflightArtifact
  priv target : FixedNpcapHostTarget?
}

///|
priv struct FixedNpcapPreflightJson {
  schema : String
  status : String
  issues : Array[String]
  digest : String
  target_identity : String
  clock_domain : String
  ethertype : Int
  filter_expression : String
  wpcap_path : String
  wpcap_sha256 : String
  packet_path : String
  packet_sha256 : String
  dumpcap_path : String
  dumpcap_version : String
  dumpcap_sha256 : String
  tshark_path : String
  tshark_version : String
  tshark_sha256 : String
  observed_at_ns : String
  loader_verified : Bool
  interface_listed : Bool
  interface_count : Int
  listing_digest : Int
  observation_available : Bool
  interface_name : String
  interface_guid : String
  interface_luid : String
  interface_index : Int
  current_mac : String
  permanent_mac : String
  media_connect_state : Int
  link_up : Bool
  transmit_speed_bps : String
  receive_speed_bps : String
  dumpcap_verified : Bool
  tshark_verified : Bool
  binding_digest : String
  catalog_digest : String
  adapter_opened : Bool
  capture_started : Bool
  frames_transmitted : Bool
  live_evidence : Bool
} derive(ToJson)

///|
fn fixed_npcap_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    let order = left_bytes[index].to_int() - right_bytes[index].to_int()
    if order != 0 {
      return order
    }
  }
  left_bytes.length() - right_bytes.length()
}

///|
fn fixed_npcap_issue_compare(
  left : FixedNpcapPreflightIssue,
  right : FixedNpcapPreflightIssue,
) -> Int {
  fixed_npcap_text_compare(left.label(), right.label())
}

///|
fn fixed_npcap_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
}

///|
fn fixed_npcap_config_fields(
  builder : StringBuilder,
  config : @native.NativeLinkSessionConfig,
) -> Unit {
  for value in fixed_npcap_config_values(config) {
    fixed_npcap_field(builder, value)
  }
}

///|
fn fixed_npcap_config_values(
  config : @native.NativeLinkSessionConfig,
) -> Array[String] {
  [
    config.interface_name,
    config.bind_ip.to_array().map(byte => byte.to_int().to_string()).join("."),
    config.bind_port.to_string(),
    config.remote_ip.to_array().map(byte => byte.to_int().to_string()).join("."),
    config.remote_port.to_string(),
    config.ethertype.to_string(),
    config.promiscuous.to_string(),
    config.snaplen.to_string(),
    config.open_timeout_ms.to_string(),
    config.receive_timeout_ms.to_string(),
    config.capture_buffer_octets.to_string(),
    config.immediate_mode.to_string(),
    config.timestamp_type.to_string(),
    config.filter_expression,
    config.allow_live_open.to_string(),
  ]
}

///|
fn fixed_npcap_observation_fields(
  builder : StringBuilder,
  observation : @native.NativeNpcapInterfaceObservation?,
) -> Unit {
  match observation {
    None => fixed_npcap_field(builder, "none")
    Some(value) => {
      fixed_npcap_field(builder, "some")
      for
        field in [
          value.npf_interface_name(),
          value.interface_guid(),
          value.interface_luid(),
          value.interface_index().to_string(),
          value.current_mac(),
          value.permanent_mac(),
          value.interface_type().to_string(),
          value.physical_medium().to_string(),
          value.media_connect_state().to_string(),
          value.link_up().to_string(),
          value.transmit_speed_bps().to_string(),
          value.receive_speed_bps().to_string(),
          value.wpcap_path(),
          value.wpcap_sha256(),
          value.packet_path(),
          value.packet_sha256(),
        ] {
        fixed_npcap_field(builder, field)
      }
    }
  }
}

///|
fn FixedNpcapPreflightArtifact::make(
  issues : Array[FixedNpcapPreflightIssue],
  observed_at_ns~ : Int64,
  loader_verified~ : Bool,
  interface_listed~ : Bool,
  interface_count~ : Int,
  listing_digest~ : Int,
  observation~ : @native.NativeNpcapInterfaceObservation?,
  dumpcap_verified~ : Bool,
  tshark_verified~ : Bool,
  binding_digest~ : String?,
  catalog_digest~ : String?,
) -> FixedNpcapPreflightArtifact raise FixedNpcapTargetError {
  let sorted = issues.copy()
  sorted.sort_by(fixed_npcap_issue_compare)
  if sorted.length() > 11 {
    raise InvalidFixedNpcapTarget("preflight issue bound exceeded")
  }
  for index in 1..<sorted.length() {
    if sorted[index - 1] == sorted[index] {
      raise InvalidFixedNpcapTarget("duplicate preflight issue")
    }
  }
  let status = if sorted.is_empty() {
    FixedNpcapPreflightReady
  } else {
    FixedNpcapPreflightRejected
  }
  if (status == FixedNpcapPreflightReady) !=
    (
      observation is Some(_) &&
      binding_digest is Some(_) &&
      catalog_digest is Some(_) &&
      loader_verified &&
      interface_listed &&
      dumpcap_verified &&
      tshark_verified
    ) {
    raise InvalidFixedNpcapTarget("preflight ready closure is inconsistent")
  }
  let config = fixed_npcap_link_config()
  let loader = fixed_npcap_loader_identity()
  let dumpcap = fixed_npcap_dumpcap_identity()
  let tshark = fixed_npcap_tshark_identity()
  let builder = StringBuilder()
  for
    value in [
      "isochronon.fixed-npcap-preflight.v1",
      fixed_npcap_target_identity,
      "native-monotonic",
      status.label(),
      observed_at_ns.to_string(),
      loader_verified.to_string(),
      interface_listed.to_string(),
      interface_count.to_string(),
      listing_digest.to_string(),
      dumpcap_verified.to_string(),
      tshark_verified.to_string(),
      binding_digest.unwrap_or(""),
      catalog_digest.unwrap_or(""),
      "false",
      "false",
      "false",
      "false",
      loader.wpcap_path(),
      loader.wpcap_sha256(),
      loader.packet_path(),
      loader.packet_sha256(),
      dumpcap.absolute_path(),
      dumpcap.version(),
      dumpcap.sha256(),
      tshark.absolute_path(),
      tshark.version(),
      tshark.sha256(),
      sorted.length().to_string(),
    ] {
    fixed_npcap_field(builder, value)
  }
  for issue in sorted {
    fixed_npcap_field(builder, issue.label())
  }
  fixed_npcap_config_fields(builder, config)
  fixed_npcap_observation_fields(builder, observation)
  let canonical = @isocontent.CanonicalBytes::new(
    FixedNpcapPreflightContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise InvalidFixedNpcapTarget("preflight canonical: \{Repr(error)}")
  }
  {
    status,
    issues: sorted,
    observed_at_ns,
    loader_verified,
    interface_listed,
    interface_count,
    listing_digest,
    observation,
    dumpcap_verified,
    tshark_verified,
    binding_digest,
    catalog_digest,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
fn fixed_npcap_preflight_from_observation(
  observed_at_ns~ : Int64,
  loader_verified~ : Bool,
  interface_listed~ : Bool,
  interface_count~ : Int,
  listing_digest~ : Int,
  observation~ : @native.NativeNpcapInterfaceObservation?,
  dumpcap_verified~ : Bool,
  tshark_verified~ : Bool,
) -> FixedNpcapPreflightResult raise FixedNpcapTargetError {
  let issues : Array[FixedNpcapPreflightIssue] = []
  if observed_at_ns < 0L {
    issues.push(UnsupportedPlatform)
  }
  if !loader_verified {
    issues.push(LoaderRejected)
  }
  if interface_count < 0 ||
    interface_count > 128 ||
    listing_digest < 0 ||
    (interface_listed && interface_count == 0) {
    issues.push(InventoryRejected)
  }
  if !interface_listed {
    issues.push(InterfaceNotListed)
  }
  match observation {
    None => issues.push(ObservationUnavailable)
    Some(value) =>
      if !fixed_npcap_observation_matches_identity(value) {
        issues.push(TargetIdentityMismatch)
      } else if !value.is_link_ready() {
        issues.push(LinkOffline)
      } else if !fixed_npcap_observation_has_exact_speed(value) {
        issues.push(LinkSpeedMismatch)
      }
  }
  if !dumpcap_verified {
    issues.push(DumpcapIdentityMismatch)
  }
  if !tshark_verified {
    issues.push(TsharkIdentityMismatch)
  }
  let mut binding_digest : String? = None
  let mut catalog_digest : String? = None
  if issues.is_empty() {
    guard observation is Some(value) else {
      raise InvalidFixedNpcapTarget("ready preflight lost observation")
    }
    try fixed_npcap_resolved_digest_pair(value) catch {
      _ => issues.push(BindingRejected)
    } noraise {
      pair => {
        binding_digest = Some(pair.0)
        catalog_digest = Some(pair.1)
      }
    }
  }
  let artifact = FixedNpcapPreflightArtifact::make(
    issues,
    observed_at_ns~,
    loader_verified~,
    interface_listed~,
    interface_count~,
    listing_digest~,
    observation~,
    dumpcap_verified~,
    tshark_verified~,
    binding_digest~,
    catalog_digest~,
  )
  let target = if artifact.status() == FixedNpcapPreflightReady {
    guard observation is Some(value) else {
      raise InvalidFixedNpcapTarget("ready artifact lost observation")
    }
    Some(
      FixedNpcapHostTarget::from_ready_observation(
        value,
        preflight_digest=artifact.digest_hex(),
      ),
    )
  } else {
    None
  }
  { artifact, target }
}

///|
/// Execute a bounded read-only Windows preflight. This verifies fixed DLL and
/// tool identities and reads the SDK interface row, but never opens an adapter,
/// starts capture, launches a child process, transmits a frame or creates live
/// evidence.
pub fn run_fixed_npcap_preflight() -> FixedNpcapPreflightResult raise FixedNpcapTargetError {
  let loader = fixed_npcap_loader_identity()
  let config = fixed_npcap_link_config()
  let report = @native.native_npcap_resolved_interface_list_report(loader)
  let loader_verified = report.passes_no_live_boundary() &&
    report.npcap_runtime_available &&
    report.interface_listing_supported
  let interface_listed = report.interfaces.any(item => {
    item.name == fixed_npcap_interface_name
  })
  let observation = try
    @native.native_npcap_observe_interface(config, loader)
  catch {
    _ => None
  } noraise {
    value => Some(value)
  }
  fixed_npcap_preflight_from_observation(
    observed_at_ns=@native_process.host_process_now_ns(),
    loader_verified~,
    interface_listed~,
    interface_count=report.interface_count,
    listing_digest=report.listing_digest,
    observation~,
    dumpcap_verified=@native_process.native_host_tool_identity_matches(
      fixed_npcap_dumpcap_identity(),
    ),
    tshark_verified=@native_process.native_host_tool_identity_matches(
      fixed_npcap_tshark_identity(),
    ),
  )
}
