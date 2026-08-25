///|
test "root distinguishes final MainDevice r4 from historical SafeOp r2" {
  let catalog = @isochronon_provider.production_operation_catalog()
  let full = catalog.run_cyclic()
  @debug.assert_eq(full.operation_id(), "moonecat.run-cyclic")
  @debug.assert_eq(full.revision(), 4)
  @debug.assert_eq(full.result_schema_id(), "moonecat.run-cyclic-result.v4")
  @debug.assert_eq(full.assurance_scopes(), [
    "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
    "moonecat.dc-register-lock",
  ])
  let safeop = catalog.safeop_readonly_pdo()
  @debug.assert_eq(safeop.operation_id(), "moonecat.safeop-readonly-pdo")
  @debug.assert_eq(safeop.revision(), 2)
  @debug.assert_eq(
    safeop.result_schema_id(),
    "moonecat.safeop-readonly-pdo-result.v2",
  )
  // The existing root project/manifest remains the historical SafeOp
  // verification composition. ECAT2-R2 must explicitly add a full-run
  // project binding instead of silently reinterpreting that manifest as r4.
  let composition = try! exact_vt_ex_ca20_safeop_project_composition()
  @debug.assert_eq(
    composition.provider_manifest_id(),
    "moonecat.safeop-readonly-pdo.manifest.v1",
  )
  @debug.assert_eq(
    composition.asset_bundle().operation_contract().digest(),
    safeop.digest(),
  )
}
