///|
test "full-run live assurance plan fixes nine scopes owners and evidence tracks" {
  let plan = moonecat_full_run_live_assurance_plan() catch {
    error => abort(@debug.to_string(error))
  }
  @debug.assert_eq(
    plan.schema_id(),
    "isochronon.moonecat-full-run-live-assurance-plan.v1",
  )
  @debug.assert_eq(plan.environment(), "windows-npcap.i226v-2")
  @debug.assert_eq(plan.verifier_id(), "moonecat.full-run.verifier.v1")
  @debug.assert_eq(plan.protocol_operation_id(), "moonecat.run-cyclic")
  @debug.assert_eq(plan.protocol_operation_revision(), 5)
  @debug.assert_eq(
    plan.protocol_result_schema_id(),
    "moonecat.run-cyclic-result.v4",
  )
  @debug.assert_eq(plan.protocol_operation_digest().length(), 64)
  @debug.assert_eq(plan.profile_id(), "cia402")
  @debug.assert_eq(plan.profile_revision(), 1)
  @debug.assert_eq(plan.profile_digest().length(), 64)
  let entries = plan.entries()
  @debug.assert_eq(entries.length(), 9)
  @debug.assert_eq(entries.map(entry => entry.operation()), [
    "cia402.safe-output-effect", "lockwire.windows-npcap.link-io", "moonecat.base-coe",
    "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
    "moonecat.dc-register-lock", "moonecat.esm-op",
  ])
  @debug.assert_eq(
    entries.filter(entry => entry.owner() == LockwireLinkOwner).length(),
    1,
  )
  @debug.assert_eq(
    entries.filter(entry => entry.owner() == MoonEcatProtocolOwner).length(),
    7,
  )
  @debug.assert_eq(
    entries.filter(entry => entry.owner() == Cia402ProfileEffectOwner).length(),
    1,
  )
  @debug.assert_eq(plan.entries_for_track(V1OpPdoCoeTrack).length(), 7)
  @debug.assert_eq(
    plan
    .entries_for_track(V2DistributedClocksTrack)
    .map(entry => entry.operation()),
    ["moonecat.dc-register-configuration", "moonecat.dc-register-lock"],
  )
  let scopes = try! plan.assurance_scopes(
    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  )
  @debug.assert_eq(scopes.length(), 9)
  @debug.assert_eq(
    scopes.map(scope => scope.operation()),
    entries.map(entry => entry.operation()),
  )
  entries.clear()
  scopes.clear()
  @debug.assert_eq(plan.entries().length(), 9)
  @debug.assert_eq(
    (try! plan.assurance_scopes(
      "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    )).length(),
    9,
  )
  let canonical = plan.canonical_bytes()
  @debug.assert_eq(plan.canonical_bytes(), canonical)
  @debug.assert_eq(plan.digest_hex().length(), 64)
  inspect(
    plan.digest_hex(),
    content=(
      #|9254ace2dc3c95a308b387179134e70442f0908c9b8a453ceda83c1804ebcffb
    ),
  )
}

///|
test "full-run live assurance plan is order independent and rejects owner drift" {
  let plan = try! moonecat_full_run_live_assurance_plan()
  let operation = moonecat_full_run_operation_contract()
  let entries = plan.entries()
  let reversed : Array[MoonEcatFullRunAssuranceScopeEntry] = []
  for index in 0..<entries.length() {
    reversed.push(entries[entries.length() - index - 1])
  }
  let reordered = try! MoonEcatFullRunLiveAssurancePlan::make(
    operation, reversed,
  )
  @debug.assert_eq(reordered.digest_hex(), plan.digest_hex())

  let duplicate = plan.entries()
  duplicate.push(duplicate[0])
  try {
    ignore(MoonEcatFullRunLiveAssurancePlan::make(operation, duplicate))
    fail("duplicate live assurance scope was accepted")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected duplicate scope error: \{Repr(error)}")
  }

  let missing = plan
    .entries()
    .filter(entry => entry.operation() != "moonecat.base-coe")
  try {
    ignore(MoonEcatFullRunLiveAssurancePlan::make(operation, missing))
    fail("missing live assurance scope was accepted")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected missing scope error: \{Repr(error)}")
  }

  let unknown = plan
    .entries()
    .map(entry => {
      if entry.operation() == "moonecat.base-coe" {
        MoonEcatFullRunAssuranceScopeEntry::make(
          MoonEcatProtocolOwner,
          V1OpPdoCoeTrack,
          "moonecat.unknown",
        )
      } else {
        entry
      }
    })
  try {
    ignore(MoonEcatFullRunLiveAssurancePlan::make(operation, unknown))
    fail("unknown live assurance scope was accepted")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected unknown scope error: \{Repr(error)}")
  }

  let wrong_owner = plan
    .entries()
    .map(entry => {
      if entry.operation() == "moonecat.base-coe" {
        MoonEcatFullRunAssuranceScopeEntry::make(
          LockwireLinkOwner,
          V1OpPdoCoeTrack,
          entry.operation(),
        )
      } else {
        entry
      }
    })
  try {
    ignore(MoonEcatFullRunLiveAssurancePlan::make(operation, wrong_owner))
    fail("protocol scope owner drift was accepted")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected owner drift error: \{Repr(error)}")
  }

  let wrong_track = plan
    .entries()
    .map(entry => {
      if entry.operation() == "moonecat.dc-register-lock" {
        MoonEcatFullRunAssuranceScopeEntry::make(
          MoonEcatProtocolOwner,
          V1OpPdoCoeTrack,
          entry.operation(),
        )
      } else {
        entry
      }
    })
  try {
    ignore(MoonEcatFullRunLiveAssurancePlan::make(operation, wrong_track))
    fail("DC evidence track drift was accepted")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected track drift error: \{Repr(error)}")
  }
}

///|
test "full-run verifier deployment pins executable tshark trust and scope plan" {
  let deployment = try! MoonEcatFullRunVerifierDeployment::new(
    try! @pcapng.HostToolIdentity::windows_independent_verifier(
      absolute_path="C:\\fixed\\isochronon-ar7v-verifier.exe",
      sha256=guard_test_digest('7'),
    ),
    try! @pcapng.HostToolIdentity::windows_tshark(
      absolute_path="C:\\fixed\\tshark.exe",
      version="4.6.3",
      sha256=guard_test_digest('8'),
    ),
    public_key=Bytes::make(32, b'k'),
  )
  let reopened = try! MoonEcatFullRunVerifierDeployment::from_canonical_bytes(
    deployment.canonical_bytes(),
    expected_digest=deployment.digest_hex(),
  )
  @debug.assert_eq(
    reopened.verifier_id(),
    moonecat_full_run_verifier_identity(),
  )
  @debug.assert_eq(reopened.tool().sha256(), guard_test_digest('7'))
  @debug.assert_eq(reopened.tshark().sha256(), guard_test_digest('8'))
  @debug.assert_eq(reopened.public_key(), Bytes::make(32, b'k'))
  @debug.assert_eq(
    reopened.assurance_plan_digest(),
    (try! moonecat_full_run_live_assurance_plan()).digest_hex(),
  )
  @debug.assert_eq(moonecat_full_run_tshark_fields().length(), 21)
  let key = reopened.public_key().to_array()
  key[0] = b'x'
  @debug.assert_eq(reopened.public_key()[0], b'k')
  let tampered = reopened.canonical_bytes().to_array()
  tampered[tampered.length() - 1] = b'x'
  try
    MoonEcatFullRunVerifierDeployment::from_canonical_bytes(
      Bytes::from_array(tampered),
      expected_digest=reopened.digest_hex(),
    )
  catch {
    InvalidMoonEcatFullRunGuard(_) => ()
  } noraise {
    _ => fail("tampered verifier deployment was accepted")
  }
}
