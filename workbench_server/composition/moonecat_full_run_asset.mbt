///|
priv enum MoonEcatFullRunAssetContentDomain {
  MoonEcatFullRunAssetContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunAssetContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-full-run-asset"
}

///|
/// Root-owned composition value over one provider-owned immutable plan
/// template. It does not expose the embedded ENI text and performs no I/O.
pub struct MoonEcatFullRunAssetBundle {
  priv plan_template : @isochronon_provider.ProviderMainDevicePlanTemplate
  priv operation_contract : @isochronon_provider.ProductionOperationContract
  priv digest : String
}

///|
pub fn exact_vt_ex_ca20_full_run_asset_bundle() -> MoonEcatFullRunAssetBundle raise @application.WorkbenchApplicationError {
  let plan_template = @isochronon_provider.vt_ex_ca20_20250705_full_run_plan_template() catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run plan template: \{Repr(error)}",
      )
  }
  let operation_contract = plan_template.operation_contract()
  validate_moonecat_full_run_operation(operation_contract)
  let fields = [
    @isochronon_provider.isochronon_provider_package_id(),
    operation_contract.operation_id(),
    operation_contract.revision().to_string(),
    operation_contract.digest(),
    plan_template.digest(),
    plan_template.eni_asset_id(),
    plan_template.eni_source_sha256(),
    plan_template.eni_document_sha256(),
    plan_template.eni_digest(),
    plan_template.network_policy_digest(),
    plan_template.link_digest(),
  ]
  let profiles = plan_template.profiles()
  fields.push(profiles.length().to_string())
  for profile in profiles {
    fields.push(profile.digest())
  }
  let bindings = plan_template.bindings()
  fields.push(bindings.length().to_string())
  for binding in bindings {
    fields.push(binding.digest())
  }
  let builder = StringBuilder::new()
  for field in fields {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatFullRunAssetContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  { plan_template, operation_contract, digest }
}

///|
pub fn MoonEcatFullRunAssetBundle::plan_template(
  self : MoonEcatFullRunAssetBundle,
) -> @isochronon_provider.ProviderMainDevicePlanTemplate {
  self.plan_template
}

///|
pub fn MoonEcatFullRunAssetBundle::operation_contract(
  self : MoonEcatFullRunAssetBundle,
) -> @isochronon_provider.ProductionOperationContract {
  self.operation_contract
}

///|
pub fn MoonEcatFullRunAssetBundle::operation_effects(
  self : MoonEcatFullRunAssetBundle,
) -> Array[@activation.OperationEffect] {
  moonecat_operation_effects(self.operation_contract)
}

///|
pub fn MoonEcatFullRunAssetBundle::profiles(
  self : MoonEcatFullRunAssetBundle,
) -> Array[@device_profile.ActivatedDeviceProfile] {
  self.plan_template.profiles()
}

///|
pub fn MoonEcatFullRunAssetBundle::bindings(
  self : MoonEcatFullRunAssetBundle,
) -> Array[@device_profile.ProviderDeviceInstanceBinding] {
  self.plan_template.bindings()
}

///|
pub fn MoonEcatFullRunAssetBundle::digest_hex(
  self : MoonEcatFullRunAssetBundle,
) -> String {
  self.digest
}
