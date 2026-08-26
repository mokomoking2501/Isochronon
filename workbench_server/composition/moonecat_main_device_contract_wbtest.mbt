///|
test "root exposes only the final MainDevice r5 cyclic contract" {
  let catalog = @isochronon_provider.production_operation_catalog()
  @debug.assert_eq(catalog.contracts().length(), 2)
  let full = catalog.run_cyclic()
  @debug.assert_eq(full.operation_id(), "moonecat.run-cyclic")
  @debug.assert_eq(full.revision(), 5)
  @debug.assert_eq(full.result_schema_id(), "moonecat.run-cyclic-result.v4")
  @debug.assert_eq(full.assurance_scopes(), [
    "moonecat.base-coe", "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc",
    "moonecat.dc-register-configuration", "moonecat.dc-register-lock", "moonecat.esm-op",
  ])
  try {
    ignore(catalog.select("moonecat.safeop-readonly-pdo"))
    fail("retired SafeOp operation remained selectable")
    ()
  } catch {
    @isochronon_provider.UnknownProductionOperation(operation_id) =>
      @debug.assert_eq(operation_id, "moonecat.safeop-readonly-pdo")
    error => fail("unexpected retired operation error: \{Repr(error)}")
  } noraise {
    _ => fail("retired SafeOp operation was accepted")
  }
}
