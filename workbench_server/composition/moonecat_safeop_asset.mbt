///|
priv enum MoonEcatSafeOpAssetContentDomain {
  MoonEcatSafeOpAssetContent
}

///|
impl @isocontent.ContentDomain for MoonEcatSafeOpAssetContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-safeop-asset"
}

///|
pub struct MoonEcatSafeOpAssetBundle {
  priv asset : @device_profile.DeviceProfileProjectionAsset
  priv profile : @device_profile.ActivatedDeviceProfile
  priv binding : @device_profile.ProviderDeviceInstanceBinding
  priv policy : @isochronon_provider.SafeOpPdoPolicy
  priv operation_contract : @isochronon_provider.ProductionOperationContract
  priv digest : String
}

///|
pub fn exact_vt_ex_ca20_safeop_asset_bundle() -> MoonEcatSafeOpAssetBundle raise @application.WorkbenchApplicationError {
  let asset = @device_profile.vt_ex_ca20_20250705_projection_asset() catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT ESI projection asset: \{Repr(error)}",
      )
  }
  let candidate = asset.candidate()
  guard candidate.profiles() is [declared_profile] else {
    raise @application.InvalidComposition(
      "MoonECAT ESI projection must contain exactly one selected profile",
    )
  }
  let selection = @device_profile.DeviceProfileSelection::new(
    source_asset_id=declared_profile.source_asset_id(),
    vendor_id=declared_profile.vendor_id(),
    product_code=declared_profile.product_code(),
    revision=declared_profile.revision(),
    expected_profile_digest=declared_profile.digest(),
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT ESI profile selection: \{Repr(error)}",
      )
  }
  let profile = @device_profile.DeviceProfileCatalog::activate(
    @device_profile.DeviceProfilePreview::new([candidate]),
    [selection],
  ).resolve_exact(selection) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT ESI profile activation: \{Repr(error)}",
      )
  }
  let binding = @device_profile.ProviderDeviceInstanceBinding::new(
    device_node_id="ethercat-axis",
    protocol_role_binding_id="ethercat-controller",
    activated_profile=profile,
    physical_position=0,
    config=@device_profile.MoonEcatDeviceConfig::with_pdo_download(
      configured_station_address=4097U,
      cycle_time_ns=4_000_000L,
      watchdog_timeout_ns=100_000_000L,
      startup_target=@device_profile.MoonEcatStartupTarget::safe_operational(),
      pdo_download=@device_profile.MoonEcatPdoDownloadSelection::assignment_and_configuration(),
      dc_selection=@device_profile.MoonEcatDeviceDcSelection::free_run(),
    ),
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp binding: \{Repr(error)}",
      )
  }
  let policy = @isochronon_provider.SafeOpPdoPolicy::verification_with_evidence_events(
    @ar7v_contract.ar7m7_safeop_max_evidence_events,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp evidence policy: \{Repr(error)}",
      )
  }
  let operation_contract = moonecat_safeop_operation_contract()
  validate_moonecat_safeop_operation(operation_contract, policy)
  let builder = StringBuilder::new()
  for
    field in [
      asset.digest(),
      profile.digest(),
      binding.digest(),
      policy.digest(),
      operation_contract.operation_id(),
      operation_contract.revision().to_string(),
      operation_contract.digest(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatSafeOpAssetContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  { asset, profile, binding, policy, operation_contract, digest }
}

///|
pub fn MoonEcatSafeOpAssetBundle::asset(
  self : MoonEcatSafeOpAssetBundle,
) -> @device_profile.DeviceProfileProjectionAsset {
  self.asset
}

///|
pub fn MoonEcatSafeOpAssetBundle::profile(
  self : MoonEcatSafeOpAssetBundle,
) -> @device_profile.ActivatedDeviceProfile {
  self.profile
}

///|
pub fn MoonEcatSafeOpAssetBundle::binding(
  self : MoonEcatSafeOpAssetBundle,
) -> @device_profile.ProviderDeviceInstanceBinding {
  self.binding
}

///|
pub fn MoonEcatSafeOpAssetBundle::policy(
  self : MoonEcatSafeOpAssetBundle,
) -> @isochronon_provider.SafeOpPdoPolicy {
  self.policy
}

///|
pub fn MoonEcatSafeOpAssetBundle::operation_contract(
  self : MoonEcatSafeOpAssetBundle,
) -> @isochronon_provider.ProductionOperationContract {
  self.operation_contract
}

///|
pub fn MoonEcatSafeOpAssetBundle::operation_effects(
  self : MoonEcatSafeOpAssetBundle,
) -> Array[@activation.OperationEffect] {
  moonecat_operation_effects(self.operation_contract)
}

///|
pub fn MoonEcatSafeOpAssetBundle::digest_hex(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.digest
}
