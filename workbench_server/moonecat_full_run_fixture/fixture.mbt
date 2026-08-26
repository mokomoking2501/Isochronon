///|
pub(all) suberror MoonEcatFullRunFixtureError {
  InvalidMoonEcatFullRunFixture(String)
}

///|
priv struct FixtureClock {
  now_ns : Int64
}

///|
impl @verification_run.VerificationAdmissionClockPort for FixtureClock with fn now_ns(
  self,
) {
  self.now_ns
}

///|
priv struct FixtureLeasePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationLeasePort for FixtureLeasePort with fn acquire(
  self,
  request,
) {
  self.log.push("lease-acquire")
  @verification_run.VerificationRunLease::new(
    "full-run-fixture-lease." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationLeasePort for FixtureLeasePort with fn release(
  self,
  _lease,
) {
  self.log.push("lease-release")
}

///|
priv struct FixtureCapturePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationCapturePort for FixtureCapturePort with fn start(
  self,
  request,
  _lease,
) {
  self.log.push("capture-start")
  @verification_run.VerificationCaptureHandle::new(
    "full-run-fixture-capture." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationCapturePort for FixtureCapturePort with fn await_ready(
  self,
  _capture,
  _deadline_ns,
) {
  self.log.push("capture-ready")
}

///|
impl @verification_run.VerificationCapturePort for FixtureCapturePort with fn finish(
  self,
  _capture,
) {
  self.log.push("capture-finish")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.capture",
    schema_id="isochronon.moonecat-full-run-fixture-capture.v1",
    canonical_bytes=b"no-live-full-run-fixture-capture",
  )
}

///|
impl @verification_run.VerificationCapturePort for FixtureCapturePort with fn abort(
  self,
  _capture,
) {
  self.log.push("capture-abort")
  Some(
    @verification_run.VerificationEvidenceArtifact::new(
      owner="fixture.capture.partial",
      schema_id="isochronon.moonecat-full-run-fixture-capture.v1",
      canonical_bytes=b"no-live-full-run-fixture-capture-partial",
    ),
  )
}

///|
priv struct FixtureEnvironmentPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationEnvironmentPort for FixtureEnvironmentPort with fn sample(
  self,
  _request,
  _lease,
) {
  self.log.push("environment")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.environment",
    schema_id="isochronon.moonecat-full-run-fixture-environment.v1",
    canonical_bytes=b"no-live-full-run-fixture-environment",
  )
}

///|
priv struct FixtureVerifierPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationVerifierPort for FixtureVerifierPort with fn assess(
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
      detail="no-live fixture cannot issue a passed assessment",
    ) catch {
      error => raise @verification_run.VerifierRejected("\{Repr(error)}")
    }
  })
}

///|
pub struct MoonEcatFullRunFixtureReport {
  priv mode : @model.RunMode
  priv terminal : String
  priv session_id : String
  priv program_digest : String
  priv run_configuration_digest : String
  priv permit_digest : String
  priv bundle_digest : String
  priv provider_artifact_digest : String
  priv trace_artifact_digest : String
  priv cycle_count : Int
  priv assessment_count : Int
  priv link_terminal : Bool
  priv lifecycle_log : Array[String]
}

///|
pub fn MoonEcatFullRunFixtureReport::mode(
  self : MoonEcatFullRunFixtureReport,
) -> @model.RunMode {
  self.mode
}

///|
pub fn MoonEcatFullRunFixtureReport::terminal(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.terminal
}

///|
pub fn MoonEcatFullRunFixtureReport::session_id(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.session_id
}

///|
pub fn MoonEcatFullRunFixtureReport::program_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.program_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::run_configuration_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.run_configuration_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::permit_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.permit_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::bundle_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.bundle_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::provider_artifact_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.provider_artifact_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::trace_artifact_digest(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  self.trace_artifact_digest
}

///|
pub fn MoonEcatFullRunFixtureReport::cycle_count(
  self : MoonEcatFullRunFixtureReport,
) -> Int {
  self.cycle_count
}

///|
pub fn MoonEcatFullRunFixtureReport::assessment_count(
  self : MoonEcatFullRunFixtureReport,
) -> Int {
  self.assessment_count
}

///|
pub fn MoonEcatFullRunFixtureReport::link_terminal(
  self : MoonEcatFullRunFixtureReport,
) -> Bool {
  self.link_terminal
}

///|
pub fn MoonEcatFullRunFixtureReport::lifecycle_log(
  self : MoonEcatFullRunFixtureReport,
) -> Array[String] {
  self.lifecycle_log.copy()
}

///|
pub fn MoonEcatFullRunFixtureReport::text(
  self : MoonEcatFullRunFixtureReport,
) -> String {
  "schema=isochronon.moonecat-full-run-fixture.v1" +
  " mode=" +
  self.mode.label() +
  " terminal=" +
  self.terminal +
  " session=" +
  self.session_id +
  " program=" +
  self.program_digest +
  " config=" +
  self.run_configuration_digest +
  " permit=" +
  self.permit_digest +
  " cycles=" +
  self.cycle_count.to_string() +
  " assessments=" +
  self.assessment_count.to_string() +
  " bundle=" +
  self.bundle_digest +
  " provider=" +
  self.provider_artifact_digest +
  " trace=" +
  self.trace_artifact_digest +
  " link_terminal=" +
  self.link_terminal.to_string() +
  " live_connected=false runtime_verified=false physical_output_verified=false wire_timing_verified=false"
}

///|
priv struct MoonEcatFullRunFixtureExecution {
  mode : @model.RunMode
  result : @verification_run.VerificationRunResult
  harness : @fixtures.MainDeviceFixtureHarness
  log : Array[String]
  binding : @composition.MoonEcatFullRunOperationBinding
  program : @composition.MoonEcatFullRunProgram
  permit_digest : String
}

///|
/// Server-owned entry factory. The nonce is a fresh identity input only; this
/// function constructs the fresh program, session, permit and application
/// entry internally and always validates the no-live result before returning.
pub fn execute_moonecat_full_run_fixture(
  mode : @model.RunMode,
  run_nonce~ : String,
) -> @verification_run.VerificationRunResult raise MoonEcatFullRunFixtureError {
  let execution = execute_moonecat_full_run_fixture_with_nonce(mode, run_nonce)
  ignore(moonecat_full_run_fixture_report(execution))
  execution.result
}

///|
pub fn run_moonecat_full_run_fixture(
  mode : @model.RunMode,
) -> MoonEcatFullRunFixtureReport raise MoonEcatFullRunFixtureError {
  moonecat_full_run_fixture_report(
    execute_moonecat_full_run_fixture_with_nonce(
      mode,
      "full-run-cli-" + mode.label(),
    ),
  )
}

///|
fn execute_moonecat_full_run_fixture_with_nonce(
  mode : @model.RunMode,
  run_nonce : String,
) -> MoonEcatFullRunFixtureExecution raise MoonEcatFullRunFixtureError {
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    mode,
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("composition: \{Repr(error)}")
  }
  let plan = composition.network_plan()
  let program = @composition.MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce~,
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("program: \{Repr(error)}")
  }
  let domain = @clock.DomainId::new(
    name="full-run-fixture." + program.digest_hex(),
  )
  let session_id = program.session_id()
  let harness = @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=fixture_source(mode),
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id=fixture_backend_id(mode),
    session_id~,
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("session: \{Repr(error)}")
  }
  let binding = @composition.MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("binding: \{Repr(error)}")
  }
  let permit = @activation.RunPermit::new(
    purpose=VerificationRun,
    activated_pin=binding.runnable().activated().pin(),
    runnable_digest=binding.runnable().pin().digest_hex(),
    backend_id=binding.backend_id(),
    subject=@activation.RunPermitSubject::provider_operation(
      binding.operation_id(),
    ) catch {
      error => raise InvalidMoonEcatFullRunFixture("subject: \{Repr(error)}")
    },
    resolved_backend_binding_digest=binding.resolved_backend_binding_digest(),
    run_configuration_digest=binding.run_configuration_digest(),
    target_identity=binding.target_identity(),
    effects=binding.effects(),
    expires_at_ns=10_000_000_000L,
    nonce=binding.session_id(),
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("permit: \{Repr(error)}")
  }
  let permit_digest = permit.digest_hex()
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      plan_digest,
      provider_session_digest,
      effects,
    ) => {
      if plan_digest != plan.digest() ||
        provider_session_digest.length() != 64 ||
        effects != composition.operation_contract().effects() {
        raise InvalidProviderOutputAuthority(
          "fixture authority binding changed",
        )
      }
      permit_digest
    },
  )
  let operation = @composition.MoonEcatFullRunOperationPort::new(
    composition,
    harness.link_session(),
    authority,
    program~,
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("operation: \{Repr(error)}")
  }
  let now_ns = harness.now().ns()
  let request = operation
    .binding()
    .verification_request(permit, now_ns~, deadline_ns=9_000_000_000L) catch {
      error => raise InvalidMoonEcatFullRunFixture("request: \{Repr(error)}")
    }
  let log : Array[String] = []
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=FixtureClock::{ now_ns, },
    lease_port=FixtureLeasePort::{ log, },
    capture_port=FixtureCapturePort::{ log, },
    environment_port=FixtureEnvironmentPort::{ log, },
    operation_port=operation,
    persistence_port=@verification_run.InMemoryVerificationPersistence::new(),
    verifier_port=FixtureVerifierPort::{ log, },
    claim_issuer=@verification_run.NoVerificationClaimIssuer::new(),
  )
  let result = @verification_run.execute_verification_from_cli(entry, request) catch {
    error => raise InvalidMoonEcatFullRunFixture("entry: \{Repr(error)}")
  }
  { mode, result, harness, log, binding, program, permit_digest }
}

///|
fn moonecat_full_run_fixture_report(
  execution : MoonEcatFullRunFixtureExecution,
) -> MoonEcatFullRunFixtureReport raise MoonEcatFullRunFixtureError {
  let result = execution.result
  guard result.bundle() is Some(bundle) else {
    raise InvalidMoonEcatFullRunFixture("fixture produced no terminal bundle")
  }
  let evidence = bundle.evidence()
  guard evidence.filter(item => {
      item.owner() == @isochronon_provider.isochronon_provider_package_id()
    })
    is [provider] &&
    evidence.filter(item => item.owner() == "lockwire.trace") is [trace] else {
    raise InvalidMoonEcatFullRunFixture(
      "fixture did not preserve exact provider and trace artifacts",
    )
  }
  let reopened = @isochronon_provider.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    provider.canonical_bytes(),
    expected_digest=provider.digest_hex(),
  ) catch {
    error => raise InvalidMoonEcatFullRunFixture("evidence: \{Repr(error)}")
  }
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    execution.mode,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunFixture("composition reopen: \{Repr(error)}")
  }
  if bundle.terminal() != VerificationCompleted ||
    !result.authorization().accepted() ||
    result.authorization().permit_digest() != execution.permit_digest ||
    execution.binding.session_id() != execution.program.session_id() ||
    execution.binding.program_digest() != execution.program.digest_hex() ||
    execution.program.base_coe_probe_digest() !=
    composition.base_coe_probe().digest() ||
    !composition
    .base_coe_probe()
    .matches_success_artifact(
      reopened,
      expected_plan_digest=composition.network_plan().digest(),
    ) ||
    bundle.permit_digest() != execution.permit_digest ||
    reopened.disposition() != "completed" ||
    reopened.external_evidence_complete() ||
    reopened.live_connected() ||
    reopened.runtime_verified() ||
    reopened.physical_output_verified() ||
    reopened.wire_timing_verified() ||
    result.claims().length() != 0 ||
    result.assessments().length() != 9 ||
    result.assessments().any(item => item.status() != Incomplete) ||
    execution.harness.session_state() != SessionTerminal {
    raise InvalidMoonEcatFullRunFixture(
      "fixture crossed its no-live or terminal boundary",
    )
  }
  {
    mode: execution.mode,
    terminal: bundle.terminal().label(),
    session_id: execution.binding.session_id(),
    program_digest: execution.binding.program_digest(),
    run_configuration_digest: execution.binding.run_configuration_digest(),
    permit_digest: execution.permit_digest,
    bundle_digest: bundle.digest_hex(),
    provider_artifact_digest: provider.digest_hex(),
    trace_artifact_digest: trace.digest_hex(),
    cycle_count: reopened.cycles().length(),
    assessment_count: result.assessments().length(),
    link_terminal: true,
    lifecycle_log: execution.log.copy(),
  }
}

///|
fn fixture_source(
  mode : @model.RunMode,
) -> @isochronon_provider.ProviderExecutionSource {
  match mode {
    Simulation => SimulationFixture
    Replay => ReplayFixture
    Fault => FaultFixture
    Native => RuntimeUnverified
  }
}

///|
fn fixture_backend_id(mode : @model.RunMode) -> String {
  match mode {
    Simulation => "lockwire.simulation"
    Replay => "lockwire.replay"
    Fault => "lockwire.fault-over-simulation"
    Native => "native.npcap"
  }
}
