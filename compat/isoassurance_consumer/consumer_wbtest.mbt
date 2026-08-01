///|
test "external consumer uses assurance contracts without signer dependency" {
  assert_true(external_assurance_contract_gate())
}

///|
test "production admission remains fail closed without an exact grant" {
  let policy = external_policy()
  try
    @isoassurance.admit_assurance(
      purpose=@isoassurance.ProductionRun,
      policy=policy.reference(),
      runnable_digest=digest_fixture('c'),
      operation="fixture.operation",
      environment="fixture.environment",
      now_ns=12L,
    )
  catch {
    @isoassurance.GrantRequired => ()
    error => fail("unexpected production admission error: \{Repr(error)}")
  } noraise {
    _ => fail("production admission accepted no grant")
  }
}
