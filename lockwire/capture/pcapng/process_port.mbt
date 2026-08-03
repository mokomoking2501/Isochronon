///|
pub(all) enum HostToolKind {
  DumpcapTool
  TsharkTool
  IndependentVerifierTool
} derive(Eq, Debug)

///|
pub fn HostToolKind::label(self : HostToolKind) -> String {
  match self {
    DumpcapTool => "dumpcap"
    TsharkTool => "tshark"
    IndependentVerifierTool => "independent-verifier"
  }
}

///|
/// Provider-owned immutable BPF asset. Project documents and generic Lockwire
/// configuration select this identity; they never carry editable BPF text.
pub struct ProviderCaptureFilterAsset {
  priv provider_id : String
  priv operation_id : String
  priv asset_id : String
  priv canonical_bpf : String
  priv digest : @isocontent.ContentDigest[ProviderCaptureFilterDomain]
}

///|
pub fn ProviderCaptureFilterAsset::new(
  provider_id~ : String,
  operation_id~ : String,
  asset_id~ : String,
  canonical_bpf~ : String,
) -> ProviderCaptureFilterAsset raise PcapngError {
  if !valid_capture_asset_identity(provider_id) ||
    !valid_capture_asset_identity(operation_id) ||
    !valid_capture_asset_identity(asset_id) ||
    canonical_bpf.is_empty() ||
    canonical_bpf.length() > 4096 ||
    contains_nul(canonical_bpf) {
    raise InvalidProcessPlan("provider capture filter asset is invalid")
  }
  let builder = StringBuilder::new()
  capture_canonical_field(builder, "provider", provider_id)
  capture_canonical_field(builder, "operation", operation_id)
  capture_canonical_field(builder, "asset", asset_id)
  capture_canonical_field(builder, "bpf", canonical_bpf)
  let canonical = try! @isocontent.CanonicalBytes::new(
    ProviderCaptureFilterContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  {
    provider_id,
    operation_id,
    asset_id,
    canonical_bpf,
    digest: canonical.digest(),
  }
}

///|
pub fn ProviderCaptureFilterAsset::provider_id(
  self : ProviderCaptureFilterAsset,
) -> String {
  self.provider_id
}

///|
pub fn ProviderCaptureFilterAsset::operation_id(
  self : ProviderCaptureFilterAsset,
) -> String {
  self.operation_id
}

///|
pub fn ProviderCaptureFilterAsset::asset_id(
  self : ProviderCaptureFilterAsset,
) -> String {
  self.asset_id
}

///|
pub fn ProviderCaptureFilterAsset::canonical_bpf(
  self : ProviderCaptureFilterAsset,
) -> String {
  self.canonical_bpf
}

///|
pub fn ProviderCaptureFilterAsset::digest_hex(
  self : ProviderCaptureFilterAsset,
) -> String {
  self.digest.to_hex()
}

///|
/// Composition-owned exact executable identity. The path is never searched;
/// a concrete adapter must verify the declared version and full lowercase
/// SHA-256 against the executable it is about to run.
pub struct HostToolIdentity {
  priv kind : HostToolKind
  priv absolute_path : String
  priv version : String
  priv sha256 : String
  priv digest : @isocontent.ContentDigest[HostToolIdentityDomain]
}

///|
pub fn HostToolIdentity::windows(
  kind~ : HostToolKind,
  absolute_path~ : String,
  version~ : String,
  sha256~ : String,
) -> HostToolIdentity raise PcapngError {
  if !valid_windows_tool_path(absolute_path) ||
    version.is_empty() ||
    version.length() > 128 ||
    contains_nul(version) ||
    !valid_printable_text(version) ||
    !valid_lower_sha256(sha256) {
    raise InvalidProcessPlan("host tool identity is invalid")
  }
  if (kind == IndependentVerifierTool) != (version == "sha256-only") {
    raise InvalidProcessPlan("host tool verification policy is invalid")
  }
  let expected_basename = match kind {
    DumpcapTool => "dumpcap.exe"
    TsharkTool => "tshark.exe"
    IndependentVerifierTool => "isochronon-ar7v-verifier.exe"
  }
  if windows_basename(absolute_path).to_lower() != expected_basename {
    raise InvalidProcessPlan("host tool basename does not match tool kind")
  }
  let builder = StringBuilder::new()
  capture_canonical_field(builder, "kind", kind.label())
  capture_canonical_field(builder, "path", absolute_path)
  capture_canonical_field(builder, "version", version)
  capture_canonical_field(builder, "sha256", sha256)
  let canonical = try! @isocontent.CanonicalBytes::new(
    HostToolIdentityContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  { kind, absolute_path, version, sha256, digest: canonical.digest() }
}

///|
pub fn HostToolIdentity::windows_dumpcap(
  absolute_path~ : String,
  version~ : String,
  sha256~ : String,
) -> HostToolIdentity raise PcapngError {
  HostToolIdentity::windows(kind=DumpcapTool, absolute_path~, version~, sha256~)
}

///|
pub fn HostToolIdentity::windows_tshark(
  absolute_path~ : String,
  version~ : String,
  sha256~ : String,
) -> HostToolIdentity raise PcapngError {
  HostToolIdentity::windows(kind=TsharkTool, absolute_path~, version~, sha256~)
}

///|
pub fn HostToolIdentity::windows_independent_verifier(
  absolute_path~ : String,
  sha256~ : String,
) -> HostToolIdentity raise PcapngError {
  HostToolIdentity::windows(
    kind=IndependentVerifierTool,
    absolute_path~,
    version="sha256-only",
    sha256~,
  )
}

///|
pub fn HostToolIdentity::kind(self : HostToolIdentity) -> HostToolKind {
  self.kind
}

///|
pub fn HostToolIdentity::absolute_path(self : HostToolIdentity) -> String {
  self.absolute_path
}

///|
pub fn HostToolIdentity::sha256(self : HostToolIdentity) -> String {
  self.sha256
}

///|
pub fn HostToolIdentity::version(self : HostToolIdentity) -> String {
  self.version
}

///|
pub fn HostToolIdentity::digest_hex(self : HostToolIdentity) -> String {
  self.digest.to_hex()
}

///|
pub struct HostProcessRequest {
  priv tool : HostToolIdentity
  priv argv : Array[String]
  priv stdin : Bytes
  priv stdout_limit : Int
  priv stderr_limit : Int
  priv deadline : @clock.DomainInstant
}

///|
pub fn HostProcessRequest::new(
  tool~ : HostToolIdentity,
  argv~ : Array[String],
  stdin~ : Bytes,
  stdout_limit~ : Int,
  stderr_limit~ : Int,
  deadline~ : @clock.DomainInstant,
) -> HostProcessRequest raise PcapngError {
  if argv.is_empty() ||
    argv.length() > 64 ||
    stdout_limit <= 0 ||
    stdout_limit > 16 * 1024 * 1024 ||
    stderr_limit <= 0 ||
    stderr_limit > 64 * 1024 ||
    stdin.length() > 16 * 1024 * 1024 {
    raise InvalidProcessPlan("host process bounds are invalid")
  }
  let copied_argv = argv.copy()
  for argument in copied_argv {
    if argument.length() > 4096 || contains_nul(argument) {
      raise InvalidProcessPlan("host process argv contains invalid argument")
    }
  }
  {
    tool,
    argv: copied_argv,
    stdin: copy_capture_bytes(stdin),
    stdout_limit,
    stderr_limit,
    deadline,
  }
}

///|
pub fn HostProcessRequest::tool(self : HostProcessRequest) -> HostToolIdentity {
  self.tool
}

///|
pub fn HostProcessRequest::argv(self : HostProcessRequest) -> Array[String] {
  self.argv.copy()
}

///|
pub fn HostProcessRequest::stdin(self : HostProcessRequest) -> Bytes {
  copy_capture_bytes(self.stdin)
}

///|
pub fn HostProcessRequest::stdout_limit(self : HostProcessRequest) -> Int {
  self.stdout_limit
}

///|
pub fn HostProcessRequest::stderr_limit(self : HostProcessRequest) -> Int {
  self.stderr_limit
}

///|
pub fn HostProcessRequest::deadline(
  self : HostProcessRequest,
) -> @clock.DomainInstant {
  self.deadline
}

///|
pub fn HostProcessRequest::uses_shell(_self : HostProcessRequest) -> Bool {
  false
}

///|
pub fn HostProcessRequest::inherits_environment(
  _self : HostProcessRequest,
) -> Bool {
  false
}

///|
pub struct HostProcessId {
  priv value : Int64
}

///|
pub fn HostProcessId::new(value : Int64) -> HostProcessId raise PcapngError {
  if value <= 0L {
    raise InvalidProcessPlan("host process id must be positive")
  }
  { value, }
}

///|
pub fn HostProcessId::value(self : HostProcessId) -> Int64 {
  self.value
}

///|
pub struct HostProcessExit {
  priv exit_code : Int
  priv timed_out : Bool
  priv stdout_complete : Bool
  priv stderr_complete : Bool
}

///|
pub fn HostProcessExit::new(
  exit_code~ : Int,
  timed_out~ : Bool,
  stdout_complete~ : Bool,
  stderr_complete~ : Bool,
) -> HostProcessExit {
  { exit_code, timed_out, stdout_complete, stderr_complete }
}

///|
pub fn HostProcessExit::exit_code(self : HostProcessExit) -> Int {
  self.exit_code
}

///|
pub fn HostProcessExit::timed_out(self : HostProcessExit) -> Bool {
  self.timed_out
}

///|
pub fn HostProcessExit::stdout_complete(self : HostProcessExit) -> Bool {
  self.stdout_complete
}

///|
pub fn HostProcessExit::stderr_complete(self : HostProcessExit) -> Bool {
  self.stderr_complete
}

///|
pub fn HostProcessExit::succeeded(self : HostProcessExit) -> Bool {
  self.exit_code == 0 &&
  !self.timed_out &&
  self.stdout_complete &&
  self.stderr_complete
}

///|
/// Infrastructure port only. Implementations must execute the exact path with
/// the argv array directly; no method accepts a command line or shell string.
pub(open) trait HostProcessPort {
  fn spawn(Self, HostProcessRequest) -> HostProcessId raise PcapngError
  fn read_stdout(Self, HostProcessId, Int) -> Bytes raise PcapngError
  fn read_stderr(Self, HostProcessId, Int) -> Bytes raise PcapngError
  fn wait(Self, HostProcessId, @clock.DomainInstant) -> HostProcessExit? raise PcapngError
  fn terminate(Self, HostProcessId) -> Unit raise PcapngError
}

///|
pub struct DumpcapCapturePlan {
  priv tool : HostToolIdentity
  priv policy : PcapngCapturePolicy
  priv capture_filter : ProviderCaptureFilterAsset
}

///|
pub fn DumpcapCapturePlan::new(
  tool~ : HostToolIdentity,
  policy~ : PcapngCapturePolicy,
  capture_filter~ : ProviderCaptureFilterAsset,
) -> DumpcapCapturePlan raise PcapngError {
  if tool.kind() != DumpcapTool {
    raise InvalidProcessPlan("dumpcap plan identity/filter is invalid")
  }
  { tool, policy, capture_filter }
}

///|
pub fn DumpcapCapturePlan::capture_filter(
  self : DumpcapCapturePlan,
) -> ProviderCaptureFilterAsset {
  self.capture_filter
}

///|
pub fn DumpcapCapturePlan::policy(
  self : DumpcapCapturePlan,
) -> PcapngCapturePolicy {
  self.policy
}

///|
pub fn DumpcapCapturePlan::request(
  self : DumpcapCapturePlan,
  deadline : @clock.DomainInstant,
) -> HostProcessRequest raise PcapngError {
  HostProcessRequest::new(
    tool=self.tool,
    argv=[
      "-i",
      self.policy.target_interface_name(),
      "-f",
      self.capture_filter.canonical_bpf(),
      "-F",
      "pcapng",
      "-s",
      "0",
      "-a",
      "duration:\{self.policy.max_duration_seconds()}",
      "-a",
      "packets:\{self.policy.max_packets()}",
      "-Q",
      "-w",
      "-",
    ],
    stdin=b"",
    stdout_limit=self.policy.max_capture_bytes(),
    stderr_limit=64 * 1024,
    deadline~,
  )
}

///|
pub struct TsharkOraclePlan {
  priv tool : HostToolIdentity
  priv capture : PcapngCaptureArtifact
  priv fields : Array[String]
}

///|
pub fn TsharkOraclePlan::new(
  tool~ : HostToolIdentity,
  capture~ : PcapngCaptureArtifact,
  fields? : Array[String] = [
    "frame.number", "frame.interface_id", "frame.cap_len", "frame.len", "frame.time_epoch",
  ],
) -> TsharkOraclePlan raise PcapngError {
  if tool.kind() != TsharkTool || fields.is_empty() || fields.length() > 32 {
    raise InvalidProcessPlan("tshark plan requires tshark identity")
  }
  let copied = fields.copy()
  for field in copied {
    if !valid_tshark_field(field) {
      raise InvalidProcessPlan("tshark field is invalid")
    }
  }
  { tool, capture, fields: copied }
}

///|
pub fn TsharkOraclePlan::fields(self : TsharkOraclePlan) -> Array[String] {
  self.fields.copy()
}

///|
fn valid_tshark_field(value : String) -> Bool {
  if value.is_empty() || value.length() > 128 {
    return false
  }
  for char in value {
    if !((char >= 'a' && char <= 'z') ||
      (char >= '0' && char <= '9') ||
      char == '.' ||
      char == '_') {
      return false
    }
  }
  true
}

///|
pub fn TsharkOraclePlan::request(
  self : TsharkOraclePlan,
  deadline : @clock.DomainInstant,
) -> HostProcessRequest raise PcapngError {
  let argv : Array[String] = [
    "-n", "-r", "-", "-T", "fields", "-E", "separator=/t", "-E", "quote=n",
  ]
  for field in self.fields() {
    argv.push("-e")
    argv.push(field)
  }
  HostProcessRequest::new(
    tool=self.tool,
    argv~,
    stdin=self.capture.raw_bytes(),
    stdout_limit=1024 * 1024,
    stderr_limit=64 * 1024,
    deadline~,
  )
}

///|
fn valid_lower_sha256(value : String) -> Bool {
  if value.length() != 64 {
    return false
  }
  for char in value {
    if !((char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')) {
      return false
    }
  }
  true
}

///|
fn valid_windows_tool_path(value : String) -> Bool {
  if value.length() < 4 ||
    value.length() > 1024 ||
    value[1] != ':' ||
    value[2] != '\\' ||
    contains_nul(value) ||
    value.contains("/") ||
    value.contains("..") ||
    value.contains("\\.\\") ||
    value.contains("\\\\") ||
    value.has_suffix("\\") ||
    value.has_suffix(".") ||
    value.has_suffix(" ") {
    return false
  }
  let drive = value[0]
  if !((drive >= 'A' && drive <= 'Z') || (drive >= 'a' && drive <= 'z')) {
    return false
  }
  for index, char in value {
    if char.to_int() < 0x20 || (char == ':' && index != 1) {
      return false
    }
  }
  true
}

///|
fn valid_capture_asset_identity(value : String) -> Bool {
  if value.is_empty() || value.length() > 256 {
    return false
  }
  for char in value {
    if !((char >= 'a' && char <= 'z') ||
      (char >= 'A' && char <= 'Z') ||
      (char >= '0' && char <= '9') ||
      char == '.' ||
      char == '-' ||
      char == '_' ||
      char == ':' ||
      char == '/') {
      return false
    }
  }
  true
}

///|
fn valid_printable_text(value : String) -> Bool {
  for char in value {
    if char.to_int() < 0x20 || char == '\u007f' {
      return false
    }
  }
  true
}

///|
fn windows_basename(value : String) -> String {
  let mut start = 0
  for index, char in value {
    if char == '\\' {
      start = index + 1
    }
  }
  value[start:].to_owned()
}
