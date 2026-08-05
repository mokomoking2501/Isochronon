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
  priv capture_filter : @pcapng.ProviderCaptureFilterAsset
  priv operation_id : String
  priv result_schema_id : String
  priv pdo_scope : String
  priv wkc_scope : String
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
  let capture_filter = @isochronon_provider.safeop_readonly_pdo_capture_filter() catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp capture filter: \{Repr(error)}",
      )
  }
  let operation_id = @isochronon_provider.safeop_readonly_pdo_operation_id
  let result_schema_id = @isochronon_provider.safeop_readonly_pdo_result_schema_id
  let pdo_scope = @moonecat_assurance.safeop_pdo_assurance_scope
  let wkc_scope = @moonecat_assurance.safeop_wkc_assurance_scope
  let builder = StringBuilder::new()
  for
    field in [
      asset.digest(),
      profile.digest(),
      binding.digest(),
      policy.digest(),
      capture_filter.digest_hex(),
      operation_id,
      result_schema_id,
      pdo_scope,
      wkc_scope,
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
  {
    asset,
    profile,
    binding,
    policy,
    capture_filter,
    operation_id,
    result_schema_id,
    pdo_scope,
    wkc_scope,
    digest,
  }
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
pub fn MoonEcatSafeOpAssetBundle::capture_filter(
  self : MoonEcatSafeOpAssetBundle,
) -> @pcapng.ProviderCaptureFilterAsset {
  self.capture_filter
}

///|
pub fn MoonEcatSafeOpAssetBundle::operation_id(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.operation_id
}

///|
pub fn MoonEcatSafeOpAssetBundle::result_schema_id(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.result_schema_id
}

///|
pub fn MoonEcatSafeOpAssetBundle::pdo_scope(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.pdo_scope
}

///|
pub fn MoonEcatSafeOpAssetBundle::wkc_scope(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.wkc_scope
}

///|
pub fn MoonEcatSafeOpAssetBundle::digest_hex(
  self : MoonEcatSafeOpAssetBundle,
) -> String {
  self.digest
}
