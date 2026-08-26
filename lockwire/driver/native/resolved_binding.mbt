///|
const NATIVE_BINDING_SCHEMA : String = "lockwire.native-link-session.v2"

///|
/// Exact, immutable identity of the Npcap loader pair. Constructing this value
/// performs the same structural validation as a resolved live binding, but it
/// deliberately carries no interface facts and cannot authorize a NIC open.
pub struct NativeNpcapLoaderIdentity {
  priv wpcap_path : String
  priv wpcap_sha256 : String
  priv packet_path : String
  priv packet_sha256 : String
} derive(Eq, Debug)

///|
pub fn NativeNpcapLoaderIdentity::new(
  wpcap_path~ : String,
  wpcap_sha256~ : String,
  packet_path~ : String,
  packet_sha256~ : String,
) -> NativeNpcapLoaderIdentity raise @runtime.BackendError {
  if !valid_npcap_loader_identity(
      wpcap_path, wpcap_sha256, packet_path, packet_sha256,
    ) {
    raise @runtime.InvalidIdentity("Npcap DLL identity is invalid")
  }
  { wpcap_path, wpcap_sha256, packet_path, packet_sha256 }
}

///|
pub fn NativeNpcapLoaderIdentity::wpcap_path(
  self : NativeNpcapLoaderIdentity,
) -> String {
  self.wpcap_path
}

///|
pub fn NativeNpcapLoaderIdentity::wpcap_sha256(
  self : NativeNpcapLoaderIdentity,
) -> String {
  self.wpcap_sha256
}

///|
pub fn NativeNpcapLoaderIdentity::packet_path(
  self : NativeNpcapLoaderIdentity,
) -> String {
  self.packet_path
}

///|
pub fn NativeNpcapLoaderIdentity::packet_sha256(
  self : NativeNpcapLoaderIdentity,
) -> String {
  self.packet_sha256
}

///|
/// Windows SDK facts resolved before a run. These are declarations until the
/// native open path re-reads and compares the actual interface.
pub(all) struct NativeNpcapBindingFacts {
  npf_interface_name : String
  interface_guid : String
  interface_luid : String
  interface_index : Int
  current_mac : String
  permanent_mac : String
  interface_type : Int
  physical_medium : Int
  media_connect_state : Int
  link_up : Bool
  transmit_speed_bps : Int64
  receive_speed_bps : Int64
  wpcap_path : String
  wpcap_sha256 : String
  packet_path : String
  packet_sha256 : String
} derive(Eq, Debug)

///|
/// Fresh Windows interface observation gathered without opening Npcap. Unlike
/// `NativeNpcapBindingFacts`, this value may represent an offline adapter so a
/// preflight can preserve the actual rejection reason. Converting it into
/// binding facts remains fail closed until the link is connected with non-zero
/// transmit and receive speeds.
pub struct NativeNpcapInterfaceObservation {
  priv npf_interface_name : String
  priv interface_guid : String
  priv interface_luid : String
  priv interface_index : Int
  priv current_mac : String
  priv permanent_mac : String
  priv interface_type : Int
  priv physical_medium : Int
  priv media_connect_state : Int
  priv link_up : Bool
  priv transmit_speed_bps : Int64
  priv receive_speed_bps : Int64
  priv wpcap_path : String
  priv wpcap_sha256 : String
  priv packet_path : String
  priv packet_sha256 : String
} derive(Eq, Debug)

///|
pub fn NativeNpcapInterfaceObservation::new(
  npf_interface_name~ : String,
  interface_guid~ : String,
  interface_luid~ : String,
  interface_index~ : Int,
  current_mac~ : String,
  permanent_mac~ : String,
  interface_type~ : Int,
  physical_medium~ : Int,
  media_connect_state~ : Int,
  link_up~ : Bool,
  transmit_speed_bps~ : Int64,
  receive_speed_bps~ : Int64,
  loader : NativeNpcapLoaderIdentity,
) -> NativeNpcapInterfaceObservation raise @runtime.BackendError {
  let observation : NativeNpcapInterfaceObservation = {
    npf_interface_name,
    interface_guid,
    interface_luid,
    interface_index,
    current_mac,
    permanent_mac,
    interface_type,
    physical_medium,
    media_connect_state,
    link_up,
    transmit_speed_bps,
    receive_speed_bps,
    wpcap_path: loader.wpcap_path(),
    wpcap_sha256: loader.wpcap_sha256(),
    packet_path: loader.packet_path(),
    packet_sha256: loader.packet_sha256(),
  }
  validate_npcap_observation_shape(observation)
  observation
}

///|
pub fn NativeNpcapInterfaceObservation::npf_interface_name(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.npf_interface_name
}

///|
pub fn NativeNpcapInterfaceObservation::interface_guid(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.interface_guid
}

///|
pub fn NativeNpcapInterfaceObservation::interface_luid(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.interface_luid
}

///|
pub fn NativeNpcapInterfaceObservation::interface_index(
  self : NativeNpcapInterfaceObservation,
) -> Int {
  self.interface_index
}

///|
pub fn NativeNpcapInterfaceObservation::current_mac(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.current_mac
}

///|
pub fn NativeNpcapInterfaceObservation::permanent_mac(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.permanent_mac
}

///|
pub fn NativeNpcapInterfaceObservation::interface_type(
  self : NativeNpcapInterfaceObservation,
) -> Int {
  self.interface_type
}

///|
pub fn NativeNpcapInterfaceObservation::physical_medium(
  self : NativeNpcapInterfaceObservation,
) -> Int {
  self.physical_medium
}

///|
pub fn NativeNpcapInterfaceObservation::media_connect_state(
  self : NativeNpcapInterfaceObservation,
) -> Int {
  self.media_connect_state
}

///|
pub fn NativeNpcapInterfaceObservation::link_up(
  self : NativeNpcapInterfaceObservation,
) -> Bool {
  self.link_up
}

///|
pub fn NativeNpcapInterfaceObservation::transmit_speed_bps(
  self : NativeNpcapInterfaceObservation,
) -> Int64 {
  self.transmit_speed_bps
}

///|
pub fn NativeNpcapInterfaceObservation::receive_speed_bps(
  self : NativeNpcapInterfaceObservation,
) -> Int64 {
  self.receive_speed_bps
}

///|
pub fn NativeNpcapInterfaceObservation::wpcap_path(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.wpcap_path
}

///|
pub fn NativeNpcapInterfaceObservation::wpcap_sha256(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.wpcap_sha256
}

///|
pub fn NativeNpcapInterfaceObservation::packet_path(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.packet_path
}

///|
pub fn NativeNpcapInterfaceObservation::packet_sha256(
  self : NativeNpcapInterfaceObservation,
) -> String {
  self.packet_sha256
}

///|
pub fn NativeNpcapInterfaceObservation::is_link_ready(
  self : NativeNpcapInterfaceObservation,
) -> Bool {
  self.media_connect_state == 1 &&
  self.link_up &&
  self.transmit_speed_bps > 0L &&
  self.receive_speed_bps > 0L
}

///|
pub fn NativeNpcapInterfaceObservation::binding_facts(
  self : NativeNpcapInterfaceObservation,
  config : NativeLinkSessionConfig,
) -> NativeNpcapBindingFacts raise @runtime.BackendError {
  validate_native_config(config)
  if config.kind != NativeSessionNpcap ||
    config.interface_name != self.npf_interface_name {
    raise @runtime.InvalidIdentity(
      "Npcap observation does not match the requested interface",
    )
  }
  validate_npcap_observation_shape(self)
  if !self.is_link_ready() {
    raise @runtime.InvalidIdentity("Npcap interface is not link ready")
  }
  let facts : NativeNpcapBindingFacts = {
    npf_interface_name: self.npf_interface_name,
    interface_guid: self.interface_guid,
    interface_luid: self.interface_luid,
    interface_index: self.interface_index,
    current_mac: self.current_mac,
    permanent_mac: self.permanent_mac,
    interface_type: self.interface_type,
    physical_medium: self.physical_medium,
    media_connect_state: self.media_connect_state,
    link_up: self.link_up,
    transmit_speed_bps: self.transmit_speed_bps,
    receive_speed_bps: self.receive_speed_bps,
    wpcap_path: self.wpcap_path,
    wpcap_sha256: self.wpcap_sha256,
    packet_path: self.packet_path,
    packet_sha256: self.packet_sha256,
  }
  facts
}

///|
priv struct NativeNpcapObservationDocument {
  schema : String
  interface_guid : String
  interface_luid : String
  interface_index : Int
  current_mac : String
  permanent_mac : String
  interface_type : Int
  physical_medium : Int
  media_connect_state : Int
  link_up : Bool
  transmit_speed_bps : Int64
  receive_speed_bps : Int64
} derive(ToJson, FromJson)

///|
priv struct NativeBindingDocument {
  schema : String
  version : Int
  kind : String
  interface_name : String
  bind_ip : Array[Int]
  bind_port : Int
  remote_ip : Array[Int]
  remote_port : Int
  ethertype : Int
  promiscuous : Bool
  snaplen : Int
  open_timeout_ms : Int
  receive_timeout_ms : Int
  capture_buffer_octets : Int
  immediate_mode : Bool
  timestamp_type : Int
  filter_expression : String
  allow_live_open : Bool
  npcap : NativeNpcapBindingDocument?
} derive(ToJson, FromJson)

///|
priv struct NativeNpcapBindingDocument {
  npf_interface_name : String
  interface_guid : String
  interface_luid : String
  interface_index : Int
  current_mac : String
  permanent_mac : String
  interface_type : Int
  physical_medium : Int
  media_connect_state : Int
  link_up : Bool
  transmit_speed_bps : Int64
  receive_speed_bps : Int64
  wpcap_path : String
  wpcap_sha256 : String
  packet_path : String
  packet_sha256 : String
} derive(ToJson, FromJson)

///|
priv struct DecodedNativeBinding {
  config : NativeLinkSessionConfig
  npcap : NativeNpcapBindingFacts?
}

///|
pub fn resolve_native_backend_binding(
  config : NativeLinkSessionConfig,
  npcap? : NativeNpcapBindingFacts? = None,
) -> @runtime.ResolvedBackendBinding raise @runtime.BackendError {
  validate_native_config(config)
  match (config.kind, npcap) {
    (NativeSessionNpcap, Some(facts)) => validate_npcap_facts(config, facts)
    (NativeSessionNpcap, None) =>
      raise @runtime.InvalidIdentity("Npcap binding facts are required")
    (NativeSessionRawSocket | NativeSessionUdp, None) => ()
    (NativeSessionRawSocket | NativeSessionUdp, Some(_)) =>
      raise @runtime.InvalidIdentity(
        "Npcap facts cannot bind another native backend",
      )
  }
  let document = native_binding_document(config, npcap)
  let canonical = ToJson::to_json(document).stringify()
  @runtime.ResolvedBackendBinding::new(
    backend_id=@runtime.BackendId::new(native_backend_id(config.kind)),
    interface_version=2,
    schema_id=NATIVE_BINDING_SCHEMA,
    canonical_config=@utf8.encode(canonical),
  )
}

///|
/// Re-read the exact Windows interface row without opening Npcap. Success
/// means every declared GUID/LUID/index/MAC/link/speed fact still matches the
/// OS immediately before the live backend is opened.
pub fn native_npcap_reobserve_binding(
  config : NativeLinkSessionConfig,
  facts : NativeNpcapBindingFacts,
) -> Unit raise @runtime.BackendError {
  validate_native_config(config)
  validate_npcap_facts(config, facts)
  let observed = ffi_npcap_reobserve_binding(
    @utf8.encode(facts.npf_interface_name),
    @utf8.encode(facts.interface_guid),
    @utf8.encode(facts.interface_luid),
    facts.interface_index,
    @utf8.encode(facts.current_mac),
    @utf8.encode(facts.permanent_mac),
    facts.physical_medium,
    facts.media_connect_state,
    facts.transmit_speed_bps,
    facts.receive_speed_bps,
  )
  if observed != 1 {
    raise @runtime.InvalidIdentity(
      "actual Windows interface facts changed before live open",
    )
  }
}

///|
/// Read the current Windows interface row without opening Npcap. The returned
/// facts include the caller-pinned loader identity and are suitable for an
/// exact resolved binding. A later `native_npcap_reobserve_binding` still has
/// to close the observation-to-open race.
pub fn native_npcap_observe_binding_facts(
  config : NativeLinkSessionConfig,
  loader : NativeNpcapLoaderIdentity,
) -> NativeNpcapBindingFacts raise @runtime.BackendError {
  native_npcap_observe_interface(config, loader).binding_facts(config)
}

///|
/// Read the current Windows interface row without opening an adapter. Offline
/// rows are returned as observations; callers must explicitly convert a ready
/// observation into binding facts before constructing a live backend binding.
pub fn native_npcap_observe_interface(
  config : NativeLinkSessionConfig,
  loader : NativeNpcapLoaderIdentity,
) -> NativeNpcapInterfaceObservation raise @runtime.BackendError {
  validate_native_config(config)
  if config.kind != NativeSessionNpcap {
    raise @runtime.InvalidIdentity("Npcap observation requires Npcap config")
  }
  let bytes = ffi_npcap_observe_binding(@utf8.encode(config.interface_name))
  decode_native_npcap_observation(config, loader, bytes)
}

///|
fn decode_native_npcap_observation(
  config : NativeLinkSessionConfig,
  loader : NativeNpcapLoaderIdentity,
  bytes : Bytes,
) -> NativeNpcapInterfaceObservation raise @runtime.BackendError {
  if bytes.is_empty() || bytes.length() > 4096 {
    raise @runtime.InvalidIdentity("Windows Npcap observation is unavailable")
  }
  let text = @utf8.decode(bytes) catch {
    _ =>
      raise @runtime.InvalidIdentity("Windows Npcap observation is not UTF-8")
  }
  let parsed = @json.parse(text[:]) catch {
    _ =>
      raise @runtime.InvalidIdentity(
        "Windows Npcap observation JSON is invalid",
      )
  }
  let document : NativeNpcapObservationDocument = @json.from_json(parsed) catch {
    _ =>
      raise @runtime.InvalidIdentity(
        "Windows Npcap observation shape is invalid",
      )
  }
  if document.schema != "lockwire.native-npcap-observation.v1" ||
    ToJson::to_json(document).stringify() != text {
    raise @runtime.InvalidIdentity("Windows Npcap observation is non-canonical")
  }
  NativeNpcapInterfaceObservation::new(
    npf_interface_name=config.interface_name,
    interface_guid=document.interface_guid,
    interface_luid=document.interface_luid,
    interface_index=document.interface_index,
    current_mac=document.current_mac,
    permanent_mac=document.permanent_mac,
    interface_type=document.interface_type,
    physical_medium=document.physical_medium,
    media_connect_state=document.media_connect_state,
    link_up=document.link_up,
    transmit_speed_bps=document.transmit_speed_bps,
    receive_speed_bps=document.receive_speed_bps,
    loader,
  )
}

///|
fn decode_native_backend_binding(
  binding : @runtime.ResolvedBackendBinding,
  expected_kind : NativeLinkSessionKind,
) -> DecodedNativeBinding raise @runtime.BackendError {
  if binding.schema_id() != NATIVE_BINDING_SCHEMA ||
    binding.interface_version() != 2 ||
    binding.backend_id().value() != native_backend_id(expected_kind) {
    raise @runtime.InvalidIdentity("native backend binding schema mismatch")
  }
  let config_bytes = binding.canonical_config()
  let text = @utf8.decode(config_bytes) catch {
    _ => raise @runtime.InvalidIdentity("native backend binding is not UTF-8")
  }
  let parsed = @json.parse(text[:]) catch {
    _ =>
      raise @runtime.InvalidIdentity("native backend binding JSON is invalid")
  }
  let document : NativeBindingDocument = @json.from_json(parsed) catch {
    _ =>
      raise @runtime.InvalidIdentity("native backend binding shape is invalid")
  }
  if ToJson::to_json(document).stringify() != text ||
    document.schema != NATIVE_BINDING_SCHEMA ||
    document.version != 2 ||
    document.kind != expected_kind.label() {
    raise @runtime.InvalidIdentity("native backend binding is non-canonical")
  }
  let config = native_config_from_document(document)
  validate_native_config(config)
  let facts = document.npcap.map(npcap_facts_from_document)
  match (expected_kind, facts) {
    (NativeSessionNpcap, Some(value)) => validate_npcap_facts(config, value)
    (NativeSessionNpcap, None) =>
      raise @runtime.InvalidIdentity("Npcap binding facts are missing")
    (NativeSessionRawSocket | NativeSessionUdp, None) => ()
    (NativeSessionRawSocket | NativeSessionUdp, Some(_)) =>
      raise @runtime.InvalidIdentity("unexpected Npcap binding facts")
  }
  { config, npcap: facts }
}

///|
fn native_backend_id(kind : NativeLinkSessionKind) -> String {
  match kind {
    NativeSessionNpcap => "native.npcap"
    NativeSessionRawSocket => "native.raw-socket"
    NativeSessionUdp => "native.udp"
  }
}

///|
fn validate_native_config(
  config : NativeLinkSessionConfig,
) -> Unit raise @runtime.BackendError {
  let interface_bytes = @utf8.encode(config.interface_name)
  let filter_bytes = @utf8.encode(config.filter_expression)
  if config.snaplen <= 0 ||
    config.snaplen > 65_535 ||
    config.bind_ip.length() != 4 ||
    config.remote_ip.length() != 4 ||
    config.bind_port < 0 ||
    config.bind_port > 65_535 ||
    config.remote_port < 0 ||
    config.remote_port > 65_535 ||
    config.ethertype < 0 ||
    config.ethertype > 65_535 ||
    config.open_timeout_ms < 0 ||
    config.receive_timeout_ms < 0 ||
    config.capture_buffer_octets <= 0 ||
    config.capture_buffer_octets > 64 * 1024 * 1024 ||
    config.timestamp_type < 0 ||
    config.timestamp_type > 255 ||
    interface_bytes.length() >= 1024 ||
    filter_bytes.length() >= 4096 ||
    contains_nul(interface_bytes) ||
    contains_nul(filter_bytes) {
    raise @runtime.InvalidCapabilities("native link configuration is invalid")
  }
  if config.kind != NativeSessionUdp && config.interface_name == "" {
    raise @runtime.InvalidIdentity("native interface identity is required")
  }
}

///|
fn validate_npcap_facts(
  config : NativeLinkSessionConfig,
  facts : NativeNpcapBindingFacts,
) -> Unit raise @runtime.BackendError {
  validate_native_config(config)
  if config.kind != NativeSessionNpcap ||
    config.interface_name != facts.npf_interface_name {
    raise @runtime.InvalidIdentity(
      "Npcap binding facts do not match the requested interface",
    )
  }
  let observation = NativeNpcapInterfaceObservation::new(
    npf_interface_name=facts.npf_interface_name,
    interface_guid=facts.interface_guid,
    interface_luid=facts.interface_luid,
    interface_index=facts.interface_index,
    current_mac=facts.current_mac,
    permanent_mac=facts.permanent_mac,
    interface_type=facts.interface_type,
    physical_medium=facts.physical_medium,
    media_connect_state=facts.media_connect_state,
    link_up=facts.link_up,
    transmit_speed_bps=facts.transmit_speed_bps,
    receive_speed_bps=facts.receive_speed_bps,
    NativeNpcapLoaderIdentity::new(
      wpcap_path=facts.wpcap_path,
      wpcap_sha256=facts.wpcap_sha256,
      packet_path=facts.packet_path,
      packet_sha256=facts.packet_sha256,
    ),
  )
  if !observation.is_link_ready() {
    raise @runtime.InvalidIdentity("Npcap interface is not link ready")
  }
}

///|
fn validate_npcap_observation_shape(
  observation : NativeNpcapInterfaceObservation,
) -> Unit raise @runtime.BackendError {
  if !valid_npf_name(observation.npf_interface_name, observation.interface_guid) ||
    !valid_decimal_luid(observation.interface_luid) ||
    observation.interface_index <= 0 ||
    observation.interface_type != 6 ||
    observation.physical_medium < 0 ||
    observation.media_connect_state < 0 ||
    observation.media_connect_state > 2 ||
    observation.transmit_speed_bps < 0L ||
    observation.receive_speed_bps < 0L ||
    (observation.link_up && observation.media_connect_state != 1) {
    raise @runtime.InvalidIdentity("Npcap interface observation is invalid")
  }
  if !valid_mac(observation.current_mac) ||
    observation.current_mac != observation.current_mac.to_lower() ||
    observation.current_mac != observation.permanent_mac {
    raise @runtime.InvalidIdentity(
      "Npcap observed current/permanent MAC must be the same six-byte address",
    )
  }
  if !valid_npcap_loader_identity(
      observation.wpcap_path,
      observation.wpcap_sha256,
      observation.packet_path,
      observation.packet_sha256,
    ) {
    raise @runtime.InvalidIdentity("Npcap observed DLL identity is invalid")
  }
}

///|
fn valid_npcap_loader_identity(
  wpcap_path : String,
  wpcap_sha256 : String,
  packet_path : String,
  packet_sha256 : String,
) -> Bool {
  valid_fixed_dll_path(wpcap_path, "wpcap.dll") &&
  valid_fixed_dll_path(packet_path, "packet.dll") &&
  dll_parent(wpcap_path) == dll_parent(packet_path) &&
  valid_sha256(wpcap_sha256) &&
  valid_sha256(packet_sha256)
}

///|
fn native_binding_document(
  config : NativeLinkSessionConfig,
  facts : NativeNpcapBindingFacts?,
) -> NativeBindingDocument {
  {
    schema: NATIVE_BINDING_SCHEMA,
    version: 2,
    kind: config.kind.label(),
    interface_name: config.interface_name,
    bind_ip: byte_ints(config.bind_ip),
    bind_port: config.bind_port,
    remote_ip: byte_ints(config.remote_ip),
    remote_port: config.remote_port,
    ethertype: config.ethertype,
    promiscuous: config.promiscuous,
    snaplen: config.snaplen,
    open_timeout_ms: config.open_timeout_ms,
    receive_timeout_ms: config.receive_timeout_ms,
    capture_buffer_octets: config.capture_buffer_octets,
    immediate_mode: config.immediate_mode,
    timestamp_type: config.timestamp_type,
    filter_expression: config.filter_expression,
    allow_live_open: config.allow_live_open,
    npcap: facts.map(npcap_document),
  }
}

///|
fn native_config_from_document(
  document : NativeBindingDocument,
) -> NativeLinkSessionConfig raise @runtime.BackendError {
  let kind = match document.kind {
    "npcap" => NativeSessionNpcap
    "raw-socket" => NativeSessionRawSocket
    "udp" => NativeSessionUdp
    _ => raise @runtime.InvalidIdentity("unknown native backend kind")
  }
  {
    kind,
    interface_name: document.interface_name,
    bind_ip: bytes_from_ints(document.bind_ip),
    bind_port: document.bind_port,
    remote_ip: bytes_from_ints(document.remote_ip),
    remote_port: document.remote_port,
    ethertype: document.ethertype,
    promiscuous: document.promiscuous,
    snaplen: document.snaplen,
    open_timeout_ms: document.open_timeout_ms,
    receive_timeout_ms: document.receive_timeout_ms,
    capture_buffer_octets: document.capture_buffer_octets,
    immediate_mode: document.immediate_mode,
    timestamp_type: document.timestamp_type,
    filter_expression: document.filter_expression,
    allow_live_open: document.allow_live_open,
  }
}

///|
fn npcap_document(
  facts : NativeNpcapBindingFacts,
) -> NativeNpcapBindingDocument {
  {
    npf_interface_name: facts.npf_interface_name,
    interface_guid: facts.interface_guid,
    interface_luid: facts.interface_luid,
    interface_index: facts.interface_index,
    current_mac: facts.current_mac,
    permanent_mac: facts.permanent_mac,
    interface_type: facts.interface_type,
    physical_medium: facts.physical_medium,
    media_connect_state: facts.media_connect_state,
    link_up: facts.link_up,
    transmit_speed_bps: facts.transmit_speed_bps,
    receive_speed_bps: facts.receive_speed_bps,
    wpcap_path: facts.wpcap_path,
    wpcap_sha256: facts.wpcap_sha256,
    packet_path: facts.packet_path,
    packet_sha256: facts.packet_sha256,
  }
}

///|
fn npcap_facts_from_document(
  document : NativeNpcapBindingDocument,
) -> NativeNpcapBindingFacts {
  {
    npf_interface_name: document.npf_interface_name,
    interface_guid: document.interface_guid,
    interface_luid: document.interface_luid,
    interface_index: document.interface_index,
    current_mac: document.current_mac,
    permanent_mac: document.permanent_mac,
    interface_type: document.interface_type,
    physical_medium: document.physical_medium,
    media_connect_state: document.media_connect_state,
    link_up: document.link_up,
    transmit_speed_bps: document.transmit_speed_bps,
    receive_speed_bps: document.receive_speed_bps,
    wpcap_path: document.wpcap_path,
    wpcap_sha256: document.wpcap_sha256,
    packet_path: document.packet_path,
    packet_sha256: document.packet_sha256,
  }
}

///|
fn byte_ints(bytes : Bytes) -> Array[Int] {
  let values : Array[Int] = []
  for byte in bytes {
    values.push(byte.to_int())
  }
  values
}

///|
fn bytes_from_ints(values : Array[Int]) -> Bytes raise @runtime.BackendError {
  if values.length() != 4 {
    raise @runtime.InvalidIdentity(
      "native IPv4 address must contain four octets",
    )
  }
  let bytes : Array[Byte] = []
  for value in values {
    if value < 0 || value > 255 {
      raise @runtime.InvalidIdentity("native IPv4 octet is invalid")
    }
    bytes.push(value.to_byte())
  }
  Bytes::from_array(bytes)
}

///|
fn valid_npf_name(name : String, guid : String) -> Bool {
  valid_guid(guid) && name == "\\Device\\NPF_" + guid
}

///|
fn valid_guid(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.length() != 38 || bytes[0] != b'{' || bytes[37] != b'}' {
    return false
  }
  for index in 1..<37 {
    if index == 9 || index == 14 || index == 19 || index == 24 {
      if bytes[index] != b'-' {
        return false
      }
    } else if !hex(bytes[index]) {
      return false
    }
  }
  true
}

///|
fn valid_decimal_luid(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.length() == 0 || bytes.length() > 20 || bytes[0] == b'0' {
    return false
  }
  for byte in bytes {
    if byte < b'0' || byte > b'9' {
      return false
    }
  }
  if bytes.length() == 20 {
    let maximum = @utf8.encode("18446744073709551615")
    for index in 0..<20 {
      if bytes[index] < maximum[index] {
        return true
      }
      if bytes[index] > maximum[index] {
        return false
      }
    }
  }
  true
}

///|
fn valid_mac(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.length() != 17 {
    return false
  }
  for index in 0..<17 {
    if index % 3 == 2 {
      if bytes[index] != b':' {
        return false
      }
    } else if !lower_hex(bytes[index]) {
      return false
    }
  }
  true
}

///|
fn valid_sha256(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    return false
  }
  for byte in bytes {
    if !lower_hex(byte) {
      return false
    }
  }
  true
}

///|
fn lower_hex(byte : Byte) -> Bool {
  (byte >= b'0' && byte <= b'9') || (byte >= b'a' && byte <= b'f')
}

///|
fn hex(byte : Byte) -> Bool {
  lower_hex(byte) || (byte >= b'A' && byte <= b'F')
}

///|
fn valid_fixed_dll_path(path : String, basename : String) -> Bool {
  let bytes = @utf8.encode(path)
  if bytes.length() <= 3 ||
    bytes.length() >= 1024 ||
    !((bytes[0] >= b'A' && bytes[0] <= b'Z') ||
    (bytes[0] >= b'a' && bytes[0] <= b'z')) ||
    bytes[1] != b':' ||
    bytes[2] != b'\\' ||
    path.contains("..") ||
    path.contains("\\.\\") ||
    path.contains("\\\\") ||
    dll_basename(path).to_lower() != basename {
    return false
  }
  for index, byte in bytes {
    if byte < 32 || byte == b'/' || (byte == b':' && index != 1) {
      return false
    }
  }
  true
}

///|
fn contains_nul(bytes : Bytes) -> Bool {
  for byte in bytes {
    if byte == b'\x00' {
      return true
    }
  }
  false
}

///|
fn dll_basename(path : String) -> String {
  let bytes = @utf8.encode(path)
  let mut start = 0
  for index, byte in bytes {
    if byte == b'\\' {
      start = index + 1
    }
  }
  @utf8.decode_lossy(bytes[start:])
}

///|
fn dll_parent(path : String) -> String {
  let bytes = @utf8.encode(path)
  let mut end = 0
  for index, byte in bytes {
    if byte == b'\\' {
      end = index
    }
  }
  @utf8.decode_lossy(bytes[:end]).to_lower()
}
