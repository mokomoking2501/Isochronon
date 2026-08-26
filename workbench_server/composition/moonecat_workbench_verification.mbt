///|
/// Builds the exact provider-neutral Workbench registration while leaving the
/// actual no-live/live launch factory with the trusted server composition.
pub fn moonecat_full_run_verification_registration(
  launch_fn~ : (String) -> @verification_run.VerificationRunResult raise @application.WorkbenchApplicationError,
) -> @application.EtherCatVerificationLaunchRegistration raise @application.WorkbenchApplicationError {
  let composition = exact_vt_ex_ca20_full_run_project_composition(@model.Native)
  let bundle = composition.asset_bundle()
  let manifest = moonecat_full_run_provider_manifest(bundle)
  let catalog = moonecat_full_run_catalog(bundle, manifest)
  @application.EtherCatVerificationLaunchRegistration::new(
    project_record=composition.revision_record(),
    runnable=composition.runnable(),
    catalog~,
    composition_digest=composition.digest_hex(),
    network_plan_digest=composition.network_plan().digest(),
    operation_digest=composition.operation_contract().digest(),
    target_identity=composition.target_identity(),
    launch_fn~,
  )
}
