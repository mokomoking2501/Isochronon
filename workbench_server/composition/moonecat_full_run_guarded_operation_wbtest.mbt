///|
priv struct GuardedFixtureSessionPort {
  harness : @fixtures.MainDeviceFixtureHarness
  log : Array[String]
  fail_reobserve : Bool
  fail_open : Bool
}

///|
impl MoonEcatFullRunSessionOpenPort for GuardedFixtureSessionPort with fn reobserve(
  self,
  request,
  receipt,
  configuration,
) {
  self.log.push("target-reobserve")
  if self.fail_reobserve {
    raise StageRejected(
      BackendOpenStage,
      "injected target re-observation failure",
    )
  }
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.target-reobserve",
    schema_id="isochronon.fixture-target-reobserve.v1",
    canonical_bytes=@utf8.encode(
      request.session_id() +
      ":" +
      receipt.digest_hex() +
      ":" +
      configuration.digest().to_hex(),
    ),
  )
}

///|
impl MoonEcatFullRunSessionOpenPort for GuardedFixtureSessionPort with fn open_session(
  self,
  _configuration,
) {
  self.log.push("session-open")
  if self.fail_open {
    return MoonEcatFullRunSessionOpenResult::failed(
      [
        @verification_run.VerificationEvidenceArtifact::new(
          owner="fixture.session-open-partial",
          schema_id="isochronon.fixture-session-open-partial.v1",
          canonical_bytes=b"fixture-session-open-partial-evidence",
        ),
      ],
      detail="injected session open failure",
    )
  }
  MoonEcatFullRunSessionOpenResult::completed(self.harness.link_session())
}

///|
priv struct GuardedFixtureOraclePort {
  oracle : @profile_cia402.Cia402EffectOracleIdentity
  log : Array[String]
  observed_at_ns : Int64
  fail : Bool
}

///|
impl @profile_cia402.Cia402SafeOutputEffectOraclePort for GuardedFixtureOraclePort with fn observe(
  self,
  request,
) {
  self.log.push("oracle-observe")
  if self.fail {
    raise InvalidCia402EffectOracle("injected oracle failure")
  }
  let evidence = @profile_cia402.Cia402EffectOracleEvidence::new(
    owner="fixture.independent-motion-sensor",
    schema_id="fixture.cia402-motion-observation.v1",
    canonical_bytes=b"fixture-independent-motion-sensor-confirmed-no-motion",
  )
  let observation = @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle=self.oracle,
    status=EffectConfirmed,
    observed_at_ns=self.observed_at_ns,
    evidence_digest=Some(evidence.digest_hex()),
    detail="fixture independent sensor observed no motion",
  )
  @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation~,
    evidence=Some(evidence),
  )
}

///|
priv struct GuardedFixtureClock {
  now_ns : Int64
}

///|
impl @verification_run.VerificationAdmissionClockPort for GuardedFixtureClock with fn now_ns(
  self,
) {
  self.now_ns
}

///|
priv struct GuardedFixtureLeasePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationLeasePort for GuardedFixtureLeasePort with fn acquire(
  self,
  request,
) {
  self.log.push("lease-acquire")
  @verification_run.VerificationRunLease::new(
    "guarded-fixture-lease." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationLeasePort for GuardedFixtureLeasePort with fn release(
  self,
  _lease,
) {
  self.log.push("lease-release")
}

///|
priv struct GuardedFixtureCapturePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationCapturePort for GuardedFixtureCapturePort with fn start(
  self,
  request,
  _lease,
) {
  self.log.push("capture-start")
  @verification_run.VerificationCaptureHandle::new(
    "guarded-fixture-capture." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationCapturePort for GuardedFixtureCapturePort with fn await_ready(
  self,
  _handle,
  _deadline_ns,
) {
  self.log.push("capture-ready")
}

///|
impl @verification_run.VerificationCapturePort for GuardedFixtureCapturePort with fn finish(
  self,
  _handle,
) {
  self.log.push("capture-finish")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.capture",
    schema_id="isochronon.fixture-guarded-capture.v1",
    canonical_bytes=b"fixture-guarded-capture-finished",
  )
}

///|
impl @verification_run.VerificationCapturePort for GuardedFixtureCapturePort with fn abort(
  self,
  _handle,
) {
  self.log.push("capture-abort")
  Some(
    @verification_run.VerificationEvidenceArtifact::new(
      owner="fixture.capture.partial",
      schema_id="isochronon.fixture-guarded-capture.v1",
      canonical_bytes=b"fixture-guarded-capture-partial",
    ),
  )
}

///|
priv struct GuardedFixtureEnvironmentPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationEnvironmentPort for GuardedFixtureEnvironmentPort with fn sample(
  self,
  request,
  _lease,
) {
  self.log.push("environment")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.environment",
    schema_id="isochronon.fixture-guarded-environment.v1",
    canonical_bytes=@utf8.encode("no-live:" + request.session_id()),
  )
}

///|
priv struct GuardedFixtureVerifierPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationVerifierPort for GuardedFixtureVerifierPort with fn assess(
  self,
  request,
  bundle,
) {
  self.log.push("verifier")
  request
  .expected_scopes()
  .map(scope => {
    @isoassurance.AssuranceAssessment::new(
      status=Incomplete,
      scope~,
      policy=request.runnable().activated().plan().assurance_policy(),
      verifier_id=request.verifier_id(),
      assessed_at_ns=request.now_ns(),
      artifact_digests=[bundle.digest_hex()],
      detail="V1C3 fixture does not run the V1C4 independent verifier",
    ) catch {
      error => raise @verification_run.VerifierRejected("\{Repr(error)}")
    }
  })
}

///|
priv struct GuardedFixtureSetup {
  composition : MoonEcatFullRunProjectComposition
  program : MoonEcatFullRunProgram
  harness : @fixtures.MainDeviceFixtureHarness
  configuration : @runtime.RunConfiguration
  target : MoonEcatFullRunGuardTargetPin
  oracle : @profile_cia402.Cia402EffectOracleIdentity
  verifier_deployment : MoonEcatFullRunVerifierDeployment
  manifest : MoonEcatFullRunSafetyManifest
  execute_guard : MoonEcatFullRunExecuteGuard
  permit : @activation.RunPermit
  request : @verification_run.VerificationRunRequest
  log : Array[String]
}

///|
fn guarded_fixture_setup(
  nonce? : String = "guarded-native-fixture",
) -> GuardedFixtureSetup {
  let composition = guard_test_composition()
  let program = guard_test_program(composition, nonce~)
  let domain = @clock.DomainId::new(name="guarded-native-fixture-clock")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan=composition.network_plan(),
    source=RuntimeUnverified,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="native.npcap",
    session_id=program.session_id(),
  )
  let configuration = harness.link_session().configuration()
  let target = try! MoonEcatFullRunGuardTargetPin::new(
    target_identity=@fixed_npcap_target.fixed_npcap_target_identity,
    preflight_digest=guard_test_digest('a'),
    preflight_observed_at_ns=1_000L,
    binding_digest=configuration.backend_binding().digest().to_hex(),
    catalog_digest=configuration.backend_catalog_digest().to_hex(),
  )
  let oracle = guard_test_oracle()
  let verifier_deployment = try! MoonEcatFullRunVerifierDeployment::new(
    try! @pcapng.HostToolIdentity::windows_independent_verifier(
      absolute_path="C:\\fixture\\isochronon-ar7v-verifier.exe",
      sha256=guard_test_digest('7'),
    ),
    try! @pcapng.HostToolIdentity::windows_tshark(
      absolute_path="C:\\fixture\\tshark.exe",
      version="4.6.3",
      sha256=guard_test_digest('8'),
    ),
    public_key=Bytes::make(32, b'k'),
  )
  let manifest = try! guard_test_manifest(
    composition,
    program,
    target,
    oracle,
    confirmed_at_ns=1_500L,
    expires_at_ns=10_000_000_000L,
  )
  let execute_guard = try! MoonEcatFullRunExecuteGuard::make(
    composition,
    program,
    target,
    manifest~,
    oracle~,
    execute_nonce="guarded-fixture-execute-once",
    armed_at_ns=1_600L,
  )
  let resolved = composition
    .runnable()
    .activated()
    .inspection()
    .resolved_links()[0]
  let effects = composition.operation_effects()
  let permit = try! @activation.RunPermit::new(
    purpose=VerificationRun,
    activated_pin=composition.runnable().activated().pin(),
    runnable_digest=composition.runnable().pin().digest_hex(),
    backend_id=resolved.backend_id(),
    subject=@activation.RunPermitSubject::provider_operation(
      composition.operation_contract().operation_id(),
    ),
    resolved_backend_binding_digest=configuration
      .backend_binding()
      .digest()
      .to_hex(),
    run_configuration_digest=configuration.digest().to_hex(),
    target_identity=composition.target_identity(),
    effects~,
    expires_at_ns=9_500_000_000L,
    nonce=program.session_id(),
  )
  let request = try! @verification_run.VerificationRunRequest::new(
    session_id=program.session_id(),
    runnable=composition.runnable(),
    permit~,
    operation_id=composition.operation_contract().operation_id(),
    backend_id=resolved.backend_id(),
    resolved_backend_binding_digest=configuration
      .backend_binding()
      .digest()
      .to_hex(),
    run_configuration_digest=configuration.digest().to_hex(),
    target_identity=composition.target_identity(),
    verifier_id=composition.verifier_id(),
    expected_scopes=composition
      .live_assurance_plan()
      .assurance_scopes(composition.runnable().pin().digest_hex()),
    effects~,
    now_ns=2_000L,
    deadline_ns=9_000_000_000L,
  )
  {
    composition,
    program,
    harness,
    configuration,
    target,
    oracle,
    verifier_deployment,
    manifest,
    execute_guard,
    permit,
    request,
    log: [],
  }
}

///|
fn guarded_fixture_authority(
  setup : GuardedFixtureSetup,
) -> @isochronon_provider.EtherCatOutputAuthority {
  @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
    plan_digest,
    provider_session_digest,
    effects,
  ) => {
    if plan_digest != setup.composition.network_plan().digest() ||
      provider_session_digest.length() != 64 ||
      effects != setup.composition.operation_contract().effects() {
      raise InvalidProviderOutputAuthority("guarded fixture authority drift")
    }
    setup.permit.digest_hex()
  })
}

///|
fn guarded_fixture_operation(
  setup : GuardedFixtureSetup,
  explicit_execute_once? : Bool = true,
  fail_reobserve? : Bool = false,
  fail_open? : Bool = false,
  fail_oracle? : Bool = false,
) -> MoonEcatFullRunGuardedOperationPort[
  GuardedFixtureSessionPort,
  GuardedFixtureOraclePort,
] {
  try! MoonEcatFullRunGuardedOperationPort::new(
    setup.composition,
    setup.program,
    setup.configuration,
    manifest=setup.manifest,
    oracle=setup.oracle,
    verifier_deployment=setup.verifier_deployment,
    execute_guard=setup.execute_guard,
    explicit_execute_once~,
    session_port={
      harness: setup.harness,
      log: setup.log,
      fail_reobserve,
      fail_open,
    },
    oracle_port={
      oracle: setup.oracle,
      log: setup.log,
      observed_at_ns: 3_500L,
      fail: fail_oracle,
    },
    authority=guarded_fixture_authority(setup),
    now_ns=() => 3_000L,
  )
}

///|
fn guarded_fixture_consumed_permit(
  setup : GuardedFixtureSetup,
) -> @activation.ConsumedRunPermit {
  try! setup.permit.consume_for_provider_operation(
    purpose=VerificationRun,
    runnable=setup.composition.runnable(),
    operation_id=setup.composition.operation_contract().operation_id(),
    backend_id=setup.request.backend_id(),
    resolved_backend_binding_digest=setup.request.resolved_backend_binding_digest(),
    run_configuration_digest=setup.request.run_configuration_digest(),
    target_identity=setup.request.target_identity(),
    effects=setup.request.effects(),
    now_ns=2_000L,
  )
}

///|
fn guarded_fixture_foreign_consumed_permit(
  setup : GuardedFixtureSetup,
) -> @activation.ConsumedRunPermit {
  let foreign = try! @activation.RunPermit::new(
    purpose=VerificationRun,
    activated_pin=setup.composition.runnable().activated().pin(),
    runnable_digest=setup.composition.runnable().pin().digest_hex(),
    backend_id=setup.request.backend_id(),
    subject=@activation.RunPermitSubject::provider_operation(
      setup.request.operation_id(),
    ),
    resolved_backend_binding_digest=setup.request.resolved_backend_binding_digest(),
    run_configuration_digest=setup.request.run_configuration_digest(),
    target_identity=setup.request.target_identity(),
    effects=setup.request.effects(),
    expires_at_ns=9_400_000_000L,
    nonce=setup.request.session_id(),
  )
  if foreign.digest_hex() == setup.permit.digest_hex() {
    abort("foreign fixture permit did not change its content address")
  }
  try! foreign.consume_for_provider_operation(
    purpose=VerificationRun,
    runnable=setup.composition.runnable(),
    operation_id=setup.request.operation_id(),
    backend_id=setup.request.backend_id(),
    resolved_backend_binding_digest=setup.request.resolved_backend_binding_digest(),
    run_configuration_digest=setup.request.run_configuration_digest(),
    target_identity=setup.request.target_identity(),
    effects=setup.request.effects(),
    now_ns=2_000L,
  )
}

///|
test "guarded operation preserves exact open and terminal evidence" {
  let setup = guarded_fixture_setup()
  let operation = guarded_fixture_operation(setup)
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    setup.request,
    @verification_run.VerificationRunLease::new("guarded-direct-lease"),
  )
  @debug.assert_eq(opened.failure_detail(), None)
  @debug.assert_eq(opened.artifacts().length(), 7)
  assert_true(
    opened
    .artifacts()
    .any(item => {
      item.schema_id() == "isochronon.moonecat-full-run-execute-receipt.v1"
    }),
  )
  @debug.assert_eq(operation.guard_consumed(), true)
  @debug.assert_eq(setup.log, ["target-reobserve", "session-open"])
  let handle = opened.handle().unwrap()
  let execute = try! @verification_run.VerificationOperationPort::execute(
    operation,
    setup.request,
    guarded_fixture_consumed_permit(setup),
    handle,
  )
  @debug.assert_eq(execute.failure_detail(), None)
  @debug.assert_eq(execute.artifacts().length(), 4)
  assert_true(
    execute
    .artifacts()
    .any(item => {
      item.schema_id() == "isochronon.cia402-effect-oracle-request.v1"
    }),
  )
  assert_true(
    execute
    .artifacts()
    .any(item => item.owner() == "fixture.independent-motion-sensor"),
  )
  let terminal = try! @verification_run.VerificationOperationPort::reach_terminal(
    operation, handle,
  )
  @debug.assert_eq(terminal.failure_detail(), None)
  @debug.assert_eq(terminal.artifacts().length(), 1)
  assert_true(
    terminal.artifacts().any(item => item.owner() == "lockwire.trace"),
  )
  @debug.assert_eq(setup.log, [
    "target-reobserve", "session-open", "oracle-observe",
  ])
  @debug.assert_eq(setup.harness.session_state(), SessionTerminal)
}

///|
test "guarded operation fails closed before session open and retains receipt" {
  let missing_explicit = guarded_fixture_setup(nonce="guarded-missing-explicit")
  let missing_operation = guarded_fixture_operation(
    missing_explicit,
    explicit_execute_once=false,
  )
  let missing = try! @verification_run.VerificationOperationPort::open_backend(
    missing_operation,
    missing_explicit.request,
    @verification_run.VerificationRunLease::new("guarded-missing-explicit"),
  )
  assert_true(missing.failure_detail() is Some(_))
  @debug.assert_eq(missing.artifacts().length(), 5)
  @debug.assert_eq(missing_operation.guard_consumed(), false)
  @debug.assert_eq(missing_explicit.log, [])
  missing_explicit.harness.finish()

  let reobserve_failure = guarded_fixture_setup(
    nonce="guarded-reobserve-failure",
  )
  let reobserve_operation = guarded_fixture_operation(
    reobserve_failure,
    fail_reobserve=true,
  )
  let failed = try! @verification_run.VerificationOperationPort::open_backend(
    reobserve_operation,
    reobserve_failure.request,
    @verification_run.VerificationRunLease::new("guarded-reobserve-failure"),
  )
  assert_true(failed.failure_detail().unwrap().contains("re-observation"))
  assert_true(failed.handle() is None)
  @debug.assert_eq(failed.artifacts().length(), 6)
  @debug.assert_eq(reobserve_operation.guard_consumed(), true)
  @debug.assert_eq(reobserve_failure.log, ["target-reobserve"])
  @debug.assert_eq(reobserve_failure.harness.session_state(), SessionRunning)
  reobserve_failure.harness.finish()

  let open_failure = guarded_fixture_setup(nonce="guarded-open-failure")
  let open_operation = guarded_fixture_operation(open_failure, fail_open=true)
  let open_failed = try! @verification_run.VerificationOperationPort::open_backend(
    open_operation,
    open_failure.request,
    @verification_run.VerificationRunLease::new("guarded-open-failure"),
  )
  assert_true(open_failed.failure_detail().unwrap().contains("session open"))
  assert_true(open_failed.handle() is None)
  @debug.assert_eq(open_failed.artifacts().length(), 8)
  assert_true(
    open_failed
    .artifacts()
    .any(item => item.owner() == "fixture.session-open-partial"),
  )
  @debug.assert_eq(open_failure.log, ["target-reobserve", "session-open"])
  open_failure.harness.finish()
}

///|
test "oracle failure remains before terminal and application cleanup owns abort" {
  let setup = guarded_fixture_setup(nonce="guarded-oracle-failure")
  let operation = guarded_fixture_operation(setup, fail_oracle=true)
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    setup.request,
    @verification_run.VerificationRunLease::new("guarded-oracle-failure"),
  )
  let handle = opened.handle().unwrap()
  let execute = try! @verification_run.VerificationOperationPort::execute(
    operation,
    setup.request,
    guarded_fixture_consumed_permit(setup),
    handle,
  )
  assert_true(execute.failure_detail().unwrap().contains("oracle observe"))
  @debug.assert_eq(execute.artifacts().length(), 2)
  @debug.assert_eq(setup.harness.session_state(), SessionRunning)
  let abort = try! @verification_run.VerificationOperationPort::abort_backend(
    operation, handle,
  )
  @debug.assert_eq(abort.failure_detail(), None)
  assert_true(abort.artifacts().any(item => item.owner() == "lockwire.trace"))
  @debug.assert_eq(setup.harness.session_state(), SessionTerminal)
}

///|
test "post-capture cancellation consumes guard but skips provider and oracle" {
  let setup = guarded_fixture_setup(nonce="guarded-post-capture-cancel")
  let operation = guarded_fixture_operation(setup)
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    setup.request,
    @verification_run.VerificationRunLease::new("guarded-post-capture-cancel"),
  )
  @debug.assert_eq(operation.guard_consumed(), true)
  let abort = try! @verification_run.VerificationOperationPort::abort_backend(
    operation,
    opened.handle().unwrap(),
  )
  @debug.assert_eq(abort.failure_detail(), None)
  assert_true(abort.artifacts().any(item => item.owner() == "lockwire.trace"))
  @debug.assert_eq(setup.log, ["target-reobserve", "session-open"])
  @debug.assert_eq(setup.harness.session_state(), SessionTerminal)
  try
    @verification_run.VerificationOperationPort::open_backend(
      operation,
      setup.request,
      @verification_run.VerificationRunLease::new(
        "guarded-post-capture-cancel-replay",
      ),
    )
  catch {
    error =>
      fail("cancel replay should return a failed open result: \{Repr(error)}")
  } noraise {
    result => {
      assert_true(result.failure_detail().unwrap().contains("single-use"))
      assert_true(result.handle() is None)
    }
  }
}

///|
test "provider failure still runs and retains the independent oracle" {
  let setup = guarded_fixture_setup(nonce="guarded-provider-failure-oracle")
  let operation = guarded_fixture_operation(setup)
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    setup.request,
    @verification_run.VerificationRunLease::new(
      "guarded-provider-failure-oracle",
    ),
  )
  let handle = opened.handle().unwrap()
  let execute = try! @verification_run.VerificationOperationPort::execute(
    operation,
    setup.request,
    guarded_fixture_foreign_consumed_permit(setup),
    handle,
  )
  assert_true(execute.failure_detail().unwrap().contains("consumed permit"))
  @debug.assert_eq(execute.artifacts().length(), 3)
  assert_true(
    execute
    .artifacts()
    .any(item => {
      item.schema_id() == "isochronon.cia402-effect-oracle-observation.v1"
    }),
  )
  @debug.assert_eq(setup.log, [
    "target-reobserve", "session-open", "oracle-observe",
  ])
  let abort = try! @verification_run.VerificationOperationPort::abort_backend(
    operation, handle,
  )
  @debug.assert_eq(abort.failure_detail(), None)
  assert_true(abort.artifacts().any(item => item.owner() == "lockwire.trace"))
  @debug.assert_eq(setup.harness.session_state(), SessionTerminal)
}

///|
test "verification application orders capture before guard and persists file CAS graph" {
  let setup = guarded_fixture_setup(nonce="guarded-application-file-cas")
  let operation = guarded_fixture_operation(setup)
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let persistence = @verification_run.FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem),
  )
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=GuardedFixtureClock::{ now_ns: 2_000L },
    lease_port=GuardedFixtureLeasePort::{ log: setup.log },
    capture_port=GuardedFixtureCapturePort::{ log: setup.log },
    environment_port=GuardedFixtureEnvironmentPort::{ log: setup.log },
    operation_port=operation,
    persistence_port=persistence,
    verifier_port=GuardedFixtureVerifierPort::{ log: setup.log },
    claim_issuer=@verification_run.NoVerificationClaimIssuer::new(),
  )
  let result = try! @verification_run.execute_verification_from_cli(
    entry,
    setup.request,
  )
  guard result.bundle() is Some(bundle) else {
    fail("guarded application did not produce a terminal bundle")
  }
  @debug.assert_eq(bundle.terminal(), VerificationCompleted)
  @debug.assert_eq(bundle.evidence().length(), 14)
  @debug.assert_eq(result.assessments().length(), 9)
  assert_true(result.assessments().all(item => item.status() == Incomplete))
  assert_true(result.claims().is_empty())
  @debug.assert_eq(setup.log, [
    "lease-acquire", "capture-start", "environment", "capture-ready", "target-reobserve",
    "session-open", "oracle-observe", "capture-finish", "lease-release", "verifier",
  ])
  let reopened = @verification_run.FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem.reboot()),
  )
  assert_true((try! reopened.artifact(bundle.digest_hex())) is Some(_))
  for artifact in bundle.evidence() {
    guard (try! reopened.artifact(artifact.digest_hex())) is Some(stored) else {
      fail("file CAS lost one guarded evidence artifact")
    }
    @debug.assert_eq(stored.canonical_payload(), artifact.canonical_bytes())
  }
  let program_artifact = guarded_fixture_evidence(
    bundle, "isochronon.moonecat-full-run-program.v2",
  )
  let reopened_program = try! MoonEcatFullRunProgram::from_canonical_bytes(
    program_artifact.canonical_bytes(),
    setup.composition,
    expected_digest=program_artifact.digest_hex(),
  )
  @debug.assert_eq(reopened_program.digest_hex(), setup.program.digest_hex())
  @debug.assert_eq(reopened_program.session_id(), setup.program.session_id())
  let identity_artifact = guarded_fixture_evidence(
    bundle, "isochronon.cia402-effect-oracle-identity.v1",
  )
  let reopened_identity = try! @profile_cia402.Cia402EffectOracleIdentity::from_canonical_bytes(
    identity_artifact.canonical_bytes(),
    expected_digest=identity_artifact.digest_hex(),
  )
  let expectation_artifact = guarded_fixture_evidence(
    bundle, "isochronon.cia402-safe-output-effect-expectation.v1",
  )
  let reopened_expectation = try! @profile_cia402.Cia402SafeOutputEffectExpectation::from_canonical_bytes(
    expectation_artifact.canonical_bytes(),
    oracle=reopened_identity,
    expected_digest=expectation_artifact.digest_hex(),
  )
  let manifest_artifact = guarded_fixture_evidence(
    bundle, "isochronon.moonecat-full-run-safety-manifest.v1",
  )
  let reopened_manifest = try! MoonEcatFullRunSafetyManifest::from_canonical_with_target(
    manifest_artifact.canonical_bytes(),
    setup.composition,
    setup.program,
    setup.target,
    expectation=reopened_expectation,
    oracle=reopened_identity,
    expected_digest=manifest_artifact.digest_hex(),
  )
  let receipt_artifact = guarded_fixture_evidence(
    bundle, "isochronon.moonecat-full-run-execute-receipt.v1",
  )
  let reopened_receipt = try! MoonEcatFullRunExecuteReceipt::from_canonical_bytes(
    receipt_artifact.canonical_bytes(),
    expected_digest=receipt_artifact.digest_hex(),
  )
  @debug.assert_eq(
    reopened_receipt.manifest_digest(),
    reopened_manifest.digest_hex(),
  )
  let request_artifact = guarded_fixture_evidence(
    bundle, "isochronon.cia402-effect-oracle-request.v1",
  )
  let reopened_request = try! @profile_cia402.Cia402SafeOutputEffectOracleRequest::from_canonical_bytes(
    request_artifact.canonical_bytes(),
    expectation=reopened_expectation,
    expected_digest=request_artifact.digest_hex(),
  )
  let observation_artifact = guarded_fixture_evidence(
    bundle, "isochronon.cia402-effect-oracle-observation.v1",
  )
  let reopened_observation = try! @profile_cia402.Cia402SafeOutputEffectObservation::from_canonical_bytes(
    observation_artifact.canonical_bytes(),
    request=reopened_request,
    oracle=reopened_identity,
    expected_digest=observation_artifact.digest_hex(),
  )
  let external_artifact = guarded_fixture_evidence(
    bundle, "fixture.cia402-motion-observation.v1",
  )
  let reopened_external = try! @profile_cia402.Cia402EffectOracleEvidence::from_canonical_bytes(
    owner=external_artifact.owner(),
    schema_id=external_artifact.schema_id(),
    canonical_bytes=external_artifact.canonical_bytes(),
    expected_digest=external_artifact.digest_hex(),
  )
  let reopened_result = try! @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation=reopened_observation,
    evidence=Some(reopened_external),
  )
  assert_true(
    reopened_result.physical_effect_pass_eligible(
      reopened_request, reopened_identity,
    ),
  )
  try
    @verification_run.VerificationPersistencePort::ensure_session_available(
      reopened,
      setup.request,
    )
  catch {
    PersistenceRejected(detail) => assert_true(detail.contains("already used"))
    error => fail("unexpected CAS replay error: \{Repr(error)}")
  } noraise {
    _ => fail("file CAS accepted a persisted session replay")
  }
}

///|
test "verification application preserves guard receipt and capture on reobserve failure" {
  let setup = guarded_fixture_setup(
    nonce="guarded-application-reobserve-failure",
  )
  let operation = guarded_fixture_operation(setup, fail_reobserve=true)
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let persistence = @verification_run.FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem),
  )
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=GuardedFixtureClock::{ now_ns: 2_000L },
    lease_port=GuardedFixtureLeasePort::{ log: setup.log },
    capture_port=GuardedFixtureCapturePort::{ log: setup.log },
    environment_port=GuardedFixtureEnvironmentPort::{ log: setup.log },
    operation_port=operation,
    persistence_port=persistence,
    verifier_port=GuardedFixtureVerifierPort::{ log: setup.log },
    claim_issuer=@verification_run.NoVerificationClaimIssuer::new(),
  )
  let result = try! @verification_run.execute_verification_from_cli(
    entry,
    setup.request,
  )
  guard result.bundle() is Some(bundle) else {
    fail("reobserve failure did not produce an incomplete bundle")
  }
  @debug.assert_eq(bundle.terminal(), VerificationIncomplete)
  @debug.assert_eq(bundle.failure_stage(), Some(BackendOpenStage))
  assert_true(bundle.failure_detail().contains("re-observation"))
  assert_true(
    bundle
    .evidence()
    .any(item => {
      item.schema_id() == "isochronon.moonecat-full-run-execute-receipt.v1"
    }),
  )
  assert_true(
    bundle.evidence().any(item => item.owner() == "fixture.capture.partial"),
  )
  @debug.assert_eq(result.assessments().length(), 9)
  assert_true(result.assessments().all(item => item.status() == Incomplete))
  assert_true(result.claims().is_empty())
  @debug.assert_eq(setup.log, [
    "lease-acquire", "capture-start", "environment", "capture-ready", "target-reobserve",
    "capture-abort", "lease-release", "verifier",
  ])
  assert_true((try! persistence.artifact(bundle.digest_hex())) is Some(_))
  @debug.assert_eq(setup.harness.session_state(), SessionRunning)
  setup.harness.finish()
}

///|
fn guarded_fixture_evidence(
  bundle : @verification_run.VerificationRunBundle,
  schema_id : String,
) -> @verification_run.VerificationEvidenceArtifact {
  guard bundle.evidence().filter(item => item.schema_id() == schema_id)
    is [artifact] else {
    abort("guarded fixture evidence is missing or ambiguous: " + schema_id)
  }
  artifact
}
