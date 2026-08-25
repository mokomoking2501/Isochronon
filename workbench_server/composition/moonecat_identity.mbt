///|
priv enum MoonEcatIdentityCompositionContentDomain {
  MoonEcatIdentityCompositionContent
}

///|
priv enum MoonEcatProviderManifestContentDomain {
  MoonEcatProviderManifestContent
}

///|
impl @isocontent.ContentDomain for MoonEcatIdentityCompositionContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-identity"
}

///|
impl @isocontent.ContentDomain for MoonEcatProviderManifestContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-provider-manifest"
}

///|
let moonecat_profile_asset_revision : Int = 1

///|
let default_moonecat_asset_id : String = "moonecat.embedded.ex-ca20-declared-fixture.v1.xml"

///|
let default_moonecat_asset_sha256 : String = "ea09776fef7fb1dbc60b4fd65a453bac2b187103e1fadcec213639aa14687ebc"

///|
let default_moonecat_asset_xml : String = "<?xml version=\"1.0\"?><EtherCATInfo><Vendor><Id>#x00556666</Id></Vendor><Descriptions><Devices><Device Physics=\"YY\"><Type ProductCode=\"#x00009D08\" RevisionNo=\"#x78B41FA4\">EX_CA20</Type><Name>EX_CA20 declared fixture</Name><Profile><ProfileNo>402</ProfileNo></Profile></Device></Devices></Descriptions></EtherCATInfo>"

///|
pub struct MoonEcatProjectProfileBinding {
  priv requirement_id : String
  priv activated_profile : @device_profile.ActivatedDeviceProfile
  priv binding : @device_profile.ProviderDeviceInstanceBinding
}

///|
pub fn MoonEcatProjectProfileBinding::new(
  requirement_id~ : String,
  activated_profile~ : @device_profile.ActivatedDeviceProfile,
  binding~ : @device_profile.ProviderDeviceInstanceBinding,
) -> MoonEcatProjectProfileBinding raise @application.WorkbenchApplicationError {
  if requirement_id.is_empty() {
    raise @application.InvalidComposition(
      "MoonECAT profile requirement id is empty",
    )
  }
  if activated_profile.digest() != binding.profile_pin().profile_digest() {
    raise @application.InvalidComposition(
      "MoonECAT activated profile does not match its instance binding",
    )
  }
  { requirement_id, activated_profile, binding }
}

///|
fn MoonEcatProjectProfileBinding::requirement_id(
  self : MoonEcatProjectProfileBinding,
) -> String {
  self.requirement_id
}

///|
fn MoonEcatProjectProfileBinding::binding(
  self : MoonEcatProjectProfileBinding,
) -> @device_profile.ProviderDeviceInstanceBinding {
  self.binding
}

///|
fn MoonEcatProjectProfileBinding::activated_profile(
  self : MoonEcatProjectProfileBinding,
) -> @device_profile.ActivatedDeviceProfile {
  self.activated_profile
}

///|
pub struct MoonEcatIdentityComposition {
  priv project_revision_record_digest : String
  priv provider_package_id : String
  priv provider_id : String
  priv provider_manifest : MoonEcatProviderManifestPin
  priv operation_contract : @isochronon_provider.ProductionOperationContract
  priv expected_topology : @isochronon_provider.ExpectedBusTopology
  priv policy : @isochronon_provider.InspectBusIdentityPolicy
  priv selected_profile_requirement_ids : Array[String]
  priv selected_profile_digests : Array[String]
  priv digest : String
}

///|
priv struct MoonEcatProviderManifestPin {
  provider_id : String
  manifest_id : String
  revision : Int
  digest : String
}

///|
fn MoonEcatProviderManifestPin::provider_id(
  self : MoonEcatProviderManifestPin,
) -> String {
  self.provider_id
}

///|
fn MoonEcatProviderManifestPin::manifest_id(
  self : MoonEcatProviderManifestPin,
) -> String {
  self.manifest_id
}

///|
fn MoonEcatProviderManifestPin::revision(
  self : MoonEcatProviderManifestPin,
) -> Int {
  self.revision
}

///|
fn MoonEcatProviderManifestPin::digest_hex(
  self : MoonEcatProviderManifestPin,
) -> String {
  self.digest
}

///|
pub fn MoonEcatIdentityComposition::project_revision_record_digest(
  self : MoonEcatIdentityComposition,
) -> String {
  self.project_revision_record_digest
}

///|
pub fn MoonEcatIdentityComposition::provider_package_id(
  self : MoonEcatIdentityComposition,
) -> String {
  self.provider_package_id
}

///|
pub fn MoonEcatIdentityComposition::provider_id(
  self : MoonEcatIdentityComposition,
) -> String {
  self.provider_id
}

///|
pub fn MoonEcatIdentityComposition::provider_manifest_id(
  self : MoonEcatIdentityComposition,
) -> String {
  self.provider_manifest.manifest_id()
}

///|
pub fn MoonEcatIdentityComposition::provider_manifest_revision(
  self : MoonEcatIdentityComposition,
) -> Int {
  self.provider_manifest.revision()
}

///|
pub fn MoonEcatIdentityComposition::provider_manifest_digest(
  self : MoonEcatIdentityComposition,
) -> String {
  self.provider_manifest.digest_hex()
}

///|
pub fn MoonEcatIdentityComposition::operation_contract(
  self : MoonEcatIdentityComposition,
) -> @isochronon_provider.ProductionOperationContract {
  self.operation_contract
}

///|
pub fn MoonEcatIdentityComposition::operation_effects(
  self : MoonEcatIdentityComposition,
) -> Array[@activation.OperationEffect] {
  moonecat_operation_effects(self.operation_contract)
}

///|
pub fn MoonEcatIdentityComposition::expected_topology(
  self : MoonEcatIdentityComposition,
) -> @isochronon_provider.ExpectedBusTopology {
  self.expected_topology
}

///|
pub fn MoonEcatIdentityComposition::policy(
  self : MoonEcatIdentityComposition,
) -> @isochronon_provider.InspectBusIdentityPolicy {
  self.policy
}

///|
pub fn MoonEcatIdentityComposition::selected_profile_requirement_ids(
  self : MoonEcatIdentityComposition,
) -> Array[String] {
  self.selected_profile_requirement_ids.copy()
}

///|
pub fn MoonEcatIdentityComposition::selected_profile_digests(
  self : MoonEcatIdentityComposition,
) -> Array[String] {
  self.selected_profile_digests.copy()
}

///|
pub fn MoonEcatIdentityComposition::digest_hex(
  self : MoonEcatIdentityComposition,
) -> String {
  self.digest
}

///|
fn moonecat_profile_asset_identity(
  profile : @device_profile.DeviceProfile,
) -> String {
  moonecat_profile_identity(
    profile.vendor_id(),
    profile.product_code(),
    profile.revision(),
  )
}

///|
fn moonecat_profile_pin_asset_identity(
  profile : @device_profile.DeviceProfilePin,
) -> String {
  moonecat_profile_identity(
    profile.vendor_id(),
    profile.product_code(),
    profile.revision(),
  )
}

///|
fn moonecat_profile_identity(
  vendor_id : UInt,
  product_code : UInt,
  revision : UInt,
) -> String {
  "moonecat.device-profile." +
  vendor_id.to_string() +
  "." +
  product_code.to_string() +
  "." +
  revision.to_string()
}

///|
fn moonecat_identity_provider_manifest(
  profile : @device_profile.DeviceProfile,
) -> MoonEcatProviderManifestPin raise @application.WorkbenchApplicationError {
  moonecat_identity_provider_manifest_from_profiles([profile])
}

///|
fn moonecat_identity_provider_manifest_from_profiles(
  profiles : Array[@device_profile.DeviceProfile],
) -> MoonEcatProviderManifestPin raise @application.WorkbenchApplicationError {
  let operation = moonecat_identity_operation_contract()
  let capture_filter = operation.capture_filter()
  if profiles.is_empty() {
    raise @application.InvalidComposition(
      "MoonECAT provider manifest has no selected profile",
    )
  }
  let provider_id = capture_filter.provider_id()
  let manifest_id = "moonecat.inspect-bus-identity.manifest.v1"
  let revision = 1
  let policy = @isochronon_provider.InspectBusIdentityPolicy::verification_default()
  let profile_fields = profiles.map(profile => {
    moonecat_profile_asset_identity(profile) +
    "|" +
    profile.source_asset_id() +
    "|" +
    profile.source_sha256() +
    "|" +
    profile.digest()
  })
  profile_fields.sort_by((left, right) => left.compare(right))
  let unique_profile_fields : Array[String] = []
  for field in profile_fields {
    if unique_profile_fields.is_empty() ||
      unique_profile_fields[unique_profile_fields.length() - 1] != field {
      unique_profile_fields.push(field)
    }
  }
  let builder = StringBuilder::new()
  for
    field in [
      @isochronon_provider.isochronon_provider_package_id(),
      provider_id,
      manifest_id,
      revision.to_string(),
      operation.operation_id(),
      operation.revision().to_string(),
      operation.digest(),
      policy.digest(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  for field in unique_profile_fields {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatProviderManifestContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  { provider_id, manifest_id, revision, digest }
}

///|
pub fn resolve_moonecat_identity_composition(
  record : @storage.ProjectRevisionRecord,
  selections : Array[MoonEcatProjectProfileBinding],
) -> MoonEcatIdentityComposition raise @application.WorkbenchApplicationError {
  if selections.is_empty() {
    raise @application.InvalidComposition(
      "MoonECAT identity composition requires an ordered profile closure",
    )
  }
  let document = record.document()
  let selected_assets = record.selected_assets()
  let requirement_ids : Array[String] = []
  let provider_requirement_ids : Array[String] = []
  let profile_digests : Array[String] = []
  let profiles : Array[@device_profile.DeviceProfile] = []
  let bindings : Array[@device_profile.ProviderDeviceInstanceBinding] = []
  for selection in selections {
    let binding = selection.binding()
    let profile_pin = binding.profile_pin()
    guard document.protocol_role_binding(binding.protocol_role_binding_id())
      is Some(role) &&
      role.device_id() == binding.device_node_id() else {
      raise @application.InvalidComposition(
        "MoonECAT binding is not owned by the project revision",
      )
    }
    if !provider_requirement_ids.contains(role.provider_requirement_id()) {
      provider_requirement_ids.push(role.provider_requirement_id())
    }
    let requirements = document
      .dependencies()
      .profiles()
      .filter(item => item.id() == selection.requirement_id())
    guard requirements is [requirement] else {
      raise @application.InvalidComposition(
        "MoonECAT profile requirement is missing or ambiguous",
      )
    }
    if !document
      .applications()
      .any(application => {
        application
        .profile_requirement_ids()
        .contains(selection.requirement_id())
      }) {
      raise @application.InvalidComposition(
        "MoonECAT profile requirement is not consumed by an application",
      )
    }
    let asset_identity = moonecat_profile_pin_asset_identity(profile_pin)
    if requirement.profile_id() != asset_identity ||
      requirement.revision() != moonecat_profile_asset_revision ||
      requirement.profile_digest() != profile_pin.profile_digest() {
      raise @application.InvalidComposition(
        "MoonECAT binding does not match the project profile requirement",
      )
    }
    let persisted = selected_assets.filter(asset => {
      asset.kind() == @activation.ProfileDependency &&
      asset.requirement_id() == selection.requirement_id()
    })
    guard persisted is [asset] else {
      raise @application.InvalidComposition(
        "MoonECAT selected profile is absent from ProjectRevisionRecord",
      )
    }
    if !asset.owner_identity().is_empty() ||
      asset.asset_identity() != asset_identity ||
      asset.revision() != moonecat_profile_asset_revision ||
      asset.digest() != profile_pin.profile_digest() {
      raise @application.InvalidComposition(
        "MoonECAT persisted profile closure does not match the binding",
      )
    }
    let activated_profile = selection.activated_profile()
    if activated_profile.profile().source_asset_id() !=
      profile_pin.source_asset_id() ||
      activated_profile.profile().source_sha256() != profile_pin.source_sha256() ||
      activated_profile.profile().vendor_id() != profile_pin.vendor_id() ||
      activated_profile.profile().product_code() != profile_pin.product_code() ||
      activated_profile.profile().revision() != profile_pin.revision() ||
      activated_profile.profile().serial() != profile_pin.serial() ||
      activated_profile.digest() != profile_pin.profile_digest() {
      raise @application.InvalidComposition(
        "MoonECAT activated profile bytes do not match the binding pin",
      )
    }
    profiles.push(activated_profile.profile())
    if !requirement_ids.contains(selection.requirement_id()) {
      requirement_ids.push(selection.requirement_id())
      profile_digests.push(profile_pin.profile_digest())
    }
    bindings.push(binding)
  }
  for asset in selected_assets {
    let identity = asset.asset_identity()
    if asset.kind() == @activation.ProfileDependency &&
      identity.length() >= "moonecat.device-profile.".length() &&
      identity[:"moonecat.device-profile.".length()] ==
      "moonecat.device-profile." &&
      !requirement_ids.contains(asset.requirement_id()) {
      raise @application.InvalidComposition(
        "MoonECAT ProjectRevisionRecord contains an unconsumed selected profile",
      )
    }
  }
  let expected_topology = @isochronon_provider.ExpectedBusTopology::new(
    bindings,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT expected topology: \{Repr(error)}",
      )
  }
  let operation_contract = moonecat_identity_operation_contract()
  let policy = @isochronon_provider.InspectBusIdentityPolicy::verification_default()
  validate_moonecat_identity_operation(
    operation_contract,
    policy,
    bindings.length(),
  )
  let manifest = moonecat_identity_provider_manifest_from_profiles(profiles)
  for provider_requirement_id in provider_requirement_ids {
    let requirements = document
      .dependencies()
      .providers()
      .filter(item => item.id() == provider_requirement_id)
    guard requirements is [requirement] else {
      raise @application.InvalidComposition(
        "MoonECAT provider requirement is missing or ambiguous",
      )
    }
    if requirement.provider_id().value() != manifest.provider_id() ||
      requirement.manifest_id().value() != manifest.manifest_id() ||
      requirement.manifest_revision() != manifest.revision() ||
      requirement.manifest_digest() != manifest.digest_hex() {
      raise @application.InvalidComposition(
        "MoonECAT provider requirement does not match stack-owned assets",
      )
    }
    let persisted = selected_assets.filter(asset => {
      asset.kind() == @activation.ProviderManifestDependency &&
      asset.requirement_id() == provider_requirement_id
    })
    guard persisted is [asset] else {
      raise @application.InvalidComposition(
        "MoonECAT provider manifest is absent from ProjectRevisionRecord",
      )
    }
    if asset.owner_identity() != manifest.provider_id() ||
      asset.asset_identity() != manifest.manifest_id() ||
      asset.revision() != manifest.revision() ||
      asset.digest() != manifest.digest_hex() {
      raise @application.InvalidComposition(
        "MoonECAT persisted provider manifest does not match stack-owned assets",
      )
    }
  }
  let provider_package_id = @isochronon_provider.isochronon_provider_package_id()
  let builder = StringBuilder::new()
  for
    field in [
      record.digest_hex(),
      provider_package_id,
      manifest.digest_hex(),
      operation_contract.operation_id(),
      operation_contract.revision().to_string(),
      operation_contract.digest(),
      expected_topology.digest(),
      policy.digest(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  for index, requirement_id in requirement_ids {
    write_moonecat_composition_field(builder, requirement_id)
    write_moonecat_composition_field(builder, profile_digests[index])
  }
  for binding in bindings {
    write_moonecat_composition_field(builder, binding.digest())
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatIdentityCompositionContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  {
    project_revision_record_digest: record.digest_hex(),
    provider_package_id,
    provider_id: operation_contract.capture_filter().provider_id(),
    provider_manifest: manifest,
    operation_contract,
    expected_topology,
    policy,
    selected_profile_requirement_ids: requirement_ids.copy(),
    selected_profile_digests: profile_digests.copy(),
    digest,
  }
}

///|
fn write_moonecat_composition_field(
  builder : StringBuilder,
  value : String,
) -> Unit {
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
}

///|
fn default_moonecat_activated_profile() -> @device_profile.ActivatedDeviceProfile {
  let candidate = try! device_profile_candidate_from_embedded_esi(
    default_moonecat_asset_id, default_moonecat_asset_sha256, default_moonecat_asset_xml,
  )
  let preview = try! @device_profile.DeviceProfilePreview::new([candidate])
  guard candidate.profiles() is [profile] else {
    abort("default MoonECAT asset did not resolve exactly one profile")
  }
  let selection = try! @device_profile.DeviceProfileSelection::new(
    source_asset_id=profile.source_asset_id(),
    vendor_id=profile.vendor_id(),
    product_code=profile.product_code(),
    revision=profile.revision(),
    expected_profile_digest=profile.digest(),
  )
  try! @device_profile.DeviceProfileCatalog::activate(preview, [selection]).resolve_exact(
    selection,
  )
}

///|
fn device_profile_candidate_from_embedded_esi(
  asset_id : String,
  declared_source_sha256 : String,
  xml : String,
) -> @device_profile.DeviceProfileCandidate raise Error {
  let root = @device_description.DeviceDescriptionTextAsset::new(
    asset_id~,
    kind=@device_description.DeviceDescriptionAssetKind::EsiRoot,
    declared_sha256=declared_source_sha256,
    content=@utf8.encode(xml),
  )
  let bundle = @device_description.DeviceDescriptionBundle::from_esi(root~, companions=[])
  @device_profile.DeviceProfileCandidate::from_bundle(bundle)
}

///|
fn default_moonecat_binding() -> @device_profile.ProviderDeviceInstanceBinding {
  try! @device_profile.ProviderDeviceInstanceBinding::new(
    device_node_id="ethercat-axis",
    protocol_role_binding_id="ethercat-controller",
    activated_profile=default_moonecat_activated_profile(),
    physical_position=0,
    config=try! @device_profile.MoonEcatDeviceConfig::new(
      configured_station_address=4097U,
      cycle_time_ns=1_000_000L,
      watchdog_timeout_ns=100_000_000L,
      startup_target=@device_profile.MoonEcatStartupTarget::pre_operational(),
      dc_selection=@device_profile.MoonEcatDeviceDcSelection::free_run(),
    ),
  )
}

///|
fn default_moonecat_profile() -> @device_profile.DeviceProfile {
  default_moonecat_activated_profile().profile()
}

///|
fn default_moonecat_identity_selection(
  record : @storage.ProjectRevisionRecord,
) -> MoonEcatIdentityComposition raise @application.WorkbenchApplicationError {
  resolve_moonecat_identity_composition(record, [
    try! MoonEcatProjectProfileBinding::new(
      requirement_id="moonecat-device-profile",
      activated_profile=default_moonecat_activated_profile(),
      binding=default_moonecat_binding(),
    ),
  ])
}
