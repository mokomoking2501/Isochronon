///|
test "verification run exposes one fixed application stage order" {
  assert_eq(verification_run_stage_order().map(stage => stage.label()), [
    "admission", "capture-start", "environment-sample", "capture-ready", "backend-open",
    "provider-operation", "backend-terminal", "capture-finalize", "bundle-commit",
    "verifier", "assessment-append", "claim-append",
  ])
}
