///|
fn guard_test_digest(byte : Char) -> String {
  String::make(64, byte)
}

///|
fn guard_test_composition() -> MoonEcatFullRunProjectComposition {
  try! exact_vt_ex_ca20_full_run_project_composition(Native)
}

///|
fn guard_test_program(
  composition : MoonEcatFullRunProjectComposition,
  nonce? : String = "guard-test-run",
) -> MoonEcatFullRunProgram {
  try! MoonEcatFullRunProgram::new(composition, cycle_count=8, run_nonce=nonce)
}

///|
fn guard_test_target_pin(byte? : Char = 'a') -> MoonEcatFullRunGuardTargetPin {
  try! MoonEcatFullRunGuardTargetPin::new(
    target_identity=@fixed_npcap_target.fixed_npcap_target_identity,
    preflight_digest=guard_test_digest(byte),
    preflight_observed_at_ns=1_000L,
    binding_digest=guard_test_digest('b'),
    catalog_digest=guard_test_digest('c'),
  )
}

///|
fn guard_test_oracle(
  evidence_class? : @profile_cia402.Cia402EffectOracleEvidenceClass = IndependentPhysicalSensor,
) -> @profile_cia402.Cia402EffectOracleIdentity {
  try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.guard.motion-sensor",
    revision=1,
    evidence_class~,
    binding_digest=guard_test_digest('d'),
  )
}

///|
fn guard_test_expectation(
  composition : MoonEcatFullRunProjectComposition,
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
  safe_output_digest? : String,
) -> @profile_cia402.Cia402SafeOutputEffectExpectation {
  try! @profile_cia402.Cia402SafeOutputEffectExpectation::new(
    axis_id="ethercat-axis",
    profile_manifest_digest=@profile_cia402.cia402_profile_manifest().digest_hex(),
    safe_output_digest=safe_output_digest.unwrap_or(
      try! moonecat_full_run_compiled_safe_output_digest(composition),
    ),
    expected_effect=NoObservedMotion,
    oracle~,
  )
}

///|
fn guard_test_manifest(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : MoonEcatFullRunGuardTargetPin,
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
  expectation? : @profile_cia402.Cia402SafeOutputEffectExpectation,
  emergency_stop_verified? : Bool = true,
  axis_mechanically_secured? : Bool = true,
  load_path_safe? : Bool = true,
  personnel_clear? : Bool = true,
  confirmed_at_ns? : Int64 = 1_500L,
  expires_at_ns? : Int64 = 10_000L,
) -> MoonEcatFullRunSafetyManifest raise MoonEcatFullRunGuardError {
  MoonEcatFullRunSafetyManifest::make(
    composition,
    program,
    target,
    expectation=expectation.unwrap_or(
      guard_test_expectation(composition, oracle),
    ),
    oracle~,
    manifest_id="fixture.guard.safety-manifest",
    revision=1,
    procedure_digest=guard_test_digest('e'),
    confirmation_evidence_digest=guard_test_digest('f'),
    operator_id="fixture-operator",
    emergency_stop_verified~,
    axis_mechanically_secured~,
    load_path_safe~,
    personnel_clear~,
    confirmed_at_ns~,
    expires_at_ns~,
  )
}

///|
fn guard_test_ready_preflight(
  target : MoonEcatFullRunGuardTargetPin,
) -> MoonEcatFullRunPreflightPin {
  try! MoonEcatFullRunPreflightPin::new(
    ready=true,
    target_identity=target.target_identity,
    preflight_digest=target.preflight_digest,
    binding_digest=target.binding_digest,
    catalog_digest=target.catalog_digest,
    observed_at_ns=target.preflight_observed_at_ns,
    upstream_issues=[],
  )
}

///|
test "full-run safety manifest pins exact compiled image and reopens" {
  let composition = guard_test_composition()
  let program = guard_test_program(composition)
  let target = guard_test_target_pin()
  let oracle = guard_test_oracle()
  let expectation = guard_test_expectation(composition, oracle)
  let manifest = try! guard_test_manifest(
    composition,
    program,
    target,
    oracle,
    expectation~,
  )
  @debug.assert_eq(manifest.composition_digest(), composition.digest_hex())
  @debug.assert_eq(
    manifest.project_revision_digest(),
    composition.revision_record().digest_hex(),
  )
  @debug.assert_eq(manifest.program_digest(), program.digest_hex())
  @debug.assert_eq(manifest.session_id(), program.session_id())
  @debug.assert_eq(manifest.preflight_observed_at_ns(), 1_000L)
  @debug.assert_eq(
    manifest.safe_output_digest(),
    moonecat_full_run_compiled_safe_output_digest(composition),
  )
  @debug.assert_eq(
    manifest.safe_output_digest(),
    "61126de1b795b976f3ac878f48e88fa77a87d7308ba57c7642b9e1068403a496",
  )
  @debug.assert_eq(
    manifest.expectation().digest_hex(),
    expectation.digest_hex(),
  )
  @debug.assert_eq(manifest.emergency_stop_verified(), true)
  @debug.assert_eq(manifest.axis_mechanically_secured(), true)
  @debug.assert_eq(manifest.load_path_safe(), true)
  @debug.assert_eq(manifest.personnel_clear(), true)
  let reopened = try! MoonEcatFullRunSafetyManifest::from_canonical_with_target(
    manifest.canonical_bytes(),
    composition,
    program,
    target,
    expectation~,
    oracle~,
    expected_digest=manifest.digest_hex(),
  )
  @debug.assert_eq(reopened.digest_hex(), manifest.digest_hex())
  let tampered = manifest.canonical_bytes().to_array()
  tampered[tampered.length() - 1] = b'1'
  try
    MoonEcatFullRunSafetyManifest::from_canonical_with_target(
      Bytes::from_array(tampered),
      composition,
      program,
      target,
      expectation~,
      oracle~,
      expected_digest=manifest.digest_hex(),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected tampered manifest rejection")
  }
}

///|
test "safety manifest rejects non-native mismatch unsafe or stale inputs" {
  let composition = guard_test_composition()
  let program = guard_test_program(composition)
  let target = guard_test_target_pin()
  let oracle = guard_test_oracle()
  try
    guard_test_manifest(
      composition,
      program,
      target,
      oracle,
      emergency_stop_verified=false,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected missing emergency stop confirmation rejection")
  }
  try
    guard_test_manifest(
      composition,
      program,
      target,
      oracle,
      confirmed_at_ns=999L,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected pre-preflight confirmation rejection")
  }
  try
    guard_test_manifest(
      composition,
      program,
      target,
      oracle,
      expires_at_ns=900_000_001_501L,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected excessive manifest lifetime rejection")
  }
  let other_program = guard_test_program(composition, nonce="different-run")
  try
    guard_test_manifest(
      composition,
      other_program,
      target,
      oracle,
      expectation=guard_test_expectation(composition, oracle),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) =>
      fail("matching alternate program is valid")
  } noraise {
    _ => ()
  }
  let simulation = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  try
    guard_test_manifest(
      simulation,
      guard_test_program(simulation),
      target,
      oracle,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected non-native manifest rejection")
  }
  let wrong_expectation = guard_test_expectation(
    composition,
    oracle,
    safe_output_digest=guard_test_digest('9'),
  )
  try
    guard_test_manifest(
      composition,
      program,
      target,
      oracle,
      expectation=wrong_expectation,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected safe-image mismatch rejection")
  }
  let transport_oracle = guard_test_oracle(evidence_class=TransportEvidenceOnly)
  let transport_expectation = guard_test_expectation(
    composition, transport_oracle,
  )
  try
    guard_test_manifest(
      composition,
      program,
      target,
      transport_oracle,
      expectation=transport_expectation,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected transport-only oracle rejection")
  }
}

///|
test "dry-run report is canonical no-live preview for rejected and ready pins" {
  let composition = guard_test_composition()
  let program = guard_test_program(composition)
  let rejected = try! MoonEcatFullRunPreflightPin::new(
    ready=false,
    target_identity=@fixed_npcap_target.fixed_npcap_target_identity,
    preflight_digest=guard_test_digest('7'),
    binding_digest="",
    catalog_digest="",
    observed_at_ns=1_000L,
    upstream_issues=["link-offline"],
  )
  let blocked = try! MoonEcatFullRunGuardedDryRunReport::make(
    composition,
    program,
    rejected,
    manifest=None,
    oracle=None,
    now_ns=1_100L,
  )
  @debug.assert_eq(blocked.ready_for_execute_once(), false)
  @debug.assert_eq(blocked.live_executed(), false)
  @debug.assert_eq(blocked.issues().map(issue => issue.label()), [
    "effect-oracle-missing", "preflight-not-ready", "safety-manifest-missing",
  ])
  let issue_copy = blocked.issues()
  issue_copy.clear()
  @debug.assert_eq(blocked.issues().length(), 3)
  let blocked_reopened = try! MoonEcatFullRunGuardedDryRunReport::from_canonical_bytes(
    blocked.canonical_bytes(),
    expected_digest=blocked.digest_hex(),
  )
  @debug.assert_eq(blocked_reopened.digest_hex(), blocked.digest_hex())
  let tampered_blocked = blocked.canonical_bytes().to_array()
  tampered_blocked[tampered_blocked.length() - 1] = b'1'
  try
    MoonEcatFullRunGuardedDryRunReport::from_canonical_bytes(
      Bytes::from_array(tampered_blocked),
      expected_digest=blocked.digest_hex(),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected tampered dry-run report rejection")
  }
  let target = guard_test_target_pin()
  let oracle = guard_test_oracle()
  let manifest = try! guard_test_manifest(composition, program, target, oracle)
  let ready = try! MoonEcatFullRunGuardedDryRunReport::make(
    composition,
    program,
    guard_test_ready_preflight(target),
    manifest=Some(manifest),
    oracle=Some(oracle),
    now_ns=2_000L,
  )
  @debug.assert_eq(ready.ready_for_execute_once(), true)
  @debug.assert_eq(ready.live_executed(), false)
  @debug.assert_eq(ready.issues(), [])
  @debug.assert_eq(ready.preflight_observed_at_ns(), 1_000L)
  let ready_reopened = try! MoonEcatFullRunGuardedDryRunReport::from_canonical_bytes(
    ready.canonical_bytes(),
    expected_digest=ready.digest_hex(),
  )
  @debug.assert_eq(ready_reopened.ready_for_execute_once(), true)
  @debug.assert_eq(ready_reopened.live_executed(), false)
  let forged_builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-dry-run-report.v1",
      composition.digest_hex(),
      program.digest_hex(),
      program.session_id(),
      target.target_identity,
      target.preflight_digest,
      target.preflight_observed_at_ns.to_string(),
      target.binding_digest,
      target.catalog_digest,
      moonecat_full_run_compiled_safe_output_digest(composition),
      "",
      "",
      "2000",
      "true",
      "false",
      "0",
      "0",
    ] {
    moonecat_full_run_guard_write_field(forged_builder, field)
  }
  let forged = try! moonecat_full_run_guard_canonical(
    MoonEcatFullRunDryRunReportContent,
    forged_builder,
  )
  try
    MoonEcatFullRunGuardedDryRunReport::from_canonical_bytes(
      forged.bytes(),
      expected_digest=forged.digest().to_hex(),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected self-digested report without manifest/oracle rejection")
  }
}

///|
test "server-owned execute guard requires explicit flag and is single-use" {
  let composition = guard_test_composition()
  let program = guard_test_program(composition)
  let target = guard_test_target_pin()
  let oracle = guard_test_oracle()
  let manifest = try! guard_test_manifest(composition, program, target, oracle)
  let execute_guard = try! MoonEcatFullRunExecuteGuard::make(
    composition,
    program,
    target,
    manifest~,
    oracle~,
    execute_nonce="server-owned-execute-once",
    armed_at_ns=2_000L,
  )
  try
    execute_guard.consume_once(explicit_execute_once=false, now_ns=2_500L)
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected missing execute-once flag rejection")
  }
  @debug.assert_eq(execute_guard.is_consumed(), false)
  let receipt = try! execute_guard.consume_once(
    explicit_execute_once=true,
    now_ns=2_500L,
  )
  @debug.assert_eq(execute_guard.is_consumed(), true)
  @debug.assert_eq(receipt.guard_digest(), execute_guard.digest_hex())
  @debug.assert_eq(receipt.manifest_digest(), manifest.digest_hex())
  @debug.assert_eq(receipt.program_digest(), program.digest_hex())
  @debug.assert_eq(receipt.preflight_digest(), target.preflight_digest)
  @debug.assert_eq(receipt.preflight_observed_at_ns(), 1_000L)
  let reopened = try! MoonEcatFullRunExecuteReceipt::from_canonical_bytes(
    receipt.canonical_bytes(),
    expected_digest=receipt.digest_hex(),
  )
  @debug.assert_eq(reopened.digest_hex(), receipt.digest_hex())
  let tampered_receipt = receipt.canonical_bytes().to_array()
  tampered_receipt[tampered_receipt.length() - 1] = b'1'
  try
    MoonEcatFullRunExecuteReceipt::from_canonical_bytes(
      Bytes::from_array(tampered_receipt),
      expected_digest=receipt.digest_hex(),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected tampered receipt rejection")
  }
  try
    execute_guard.consume_once(explicit_execute_once=true, now_ns=2_600L)
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected execute guard replay rejection")
  }
  let expiring = try! MoonEcatFullRunExecuteGuard::make(
    composition,
    program,
    target,
    manifest~,
    oracle~,
    execute_nonce="server-owned-expired",
    armed_at_ns=2_000L,
  )
  try expiring.consume_once(explicit_execute_once=true, now_ns=10_000L) catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected expired execute guard rejection")
  }
  @debug.assert_eq(expiring.is_consumed(), false)
  let early = try! MoonEcatFullRunExecuteGuard::make(
    composition,
    program,
    target,
    manifest~,
    oracle~,
    execute_nonce="server-owned-early",
    armed_at_ns=2_000L,
  )
  try early.consume_once(explicit_execute_once=true, now_ns=1_999L) catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected pre-arm consume rejection")
  }
  @debug.assert_eq(early.is_consumed(), false)
  let other_program = guard_test_program(composition, nonce="other-program")
  try
    MoonEcatFullRunExecuteGuard::make(
      composition,
      other_program,
      target,
      manifest~,
      oracle~,
      execute_nonce="server-owned-program-mismatch",
      armed_at_ns=2_000L,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected program/manifest mismatch rejection")
  }
  let mismatched_target = guard_test_target_pin(byte='8')
  try
    MoonEcatFullRunExecuteGuard::make(
      composition,
      program,
      mismatched_target,
      manifest~,
      oracle~,
      execute_nonce="server-owned-mismatch",
      armed_at_ns=2_000L,
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("expected target/manifest mismatch rejection")
  }
}
