///|
priv enum MoonEcatFullRunExecutionContextDomain {
  MoonEcatFullRunExecutionContext
}

///|
/// Fixed bounded program used by the V1 native verifier entry.
pub let moonecat_full_run_verification_cycle_count : Int = 8

///|
priv enum MoonEcatFullRunProgramDomain {
  MoonEcatFullRunProgramContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunExecutionContextDomain with fn separator(
  _,
) {
  "isochronon.workbench.moonecat-full-run-execution-context"
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunProgramDomain with fn separator(
  _,
) {
  "isochronon.workbench.moonecat-full-run-program"
}

///|
/// Exact pre-session program pin for one bounded provider-owned safe-cycle
/// execution. Its digest becomes the Lockwire session identity, so the same
/// digest is transitively covered by RunConfiguration and RunPermit.
pub struct MoonEcatFullRunProgram {
  priv composition_digest : String
  priv runnable_digest : String
  priv operation_digest : String
  priv network_plan_digest : String
  priv base_coe_probe_digest : String
  priv cycle_count : Int
  priv canonical_bytes : Bytes
  priv digest : String
  priv session_id : String
}

///|
pub fn MoonEcatFullRunProgram::new(
  composition : MoonEcatFullRunProjectComposition,
  cycle_count~ : Int,
  run_nonce~ : String,
) -> MoonEcatFullRunProgram raise @application.WorkbenchApplicationError {
  let operation = composition.operation_contract()
  let base_coe_probe = composition.base_coe_probe()
  guard operation.budget().max_cycles() is Some(max_cycles) &&
    cycle_count > 0 &&
    cycle_count <= max_cycles &&
    cycle_count <=
    @main_device.MainDevicePolicy::verification_default().max_cycles() &&
    cycle_count == base_coe_probe.completion_cycle_budget() else {
    raise InvalidComposition(
      "MoonECAT full-run cycle program must equal the provider-owned Base CoE completion budget",
    )
  }
  let nonce_bytes = @utf8.encode(run_nonce)
  if nonce_bytes.is_empty() || nonce_bytes.length() > 128 {
    raise InvalidComposition(
      "MoonECAT full-run program nonce must contain 1..128 UTF-8 bytes",
    )
  }
  let composition_digest = composition.digest_hex()
  let runnable_digest = composition.runnable().pin().digest_hex()
  let operation_digest = operation.digest()
  let network_plan_digest = composition.network_plan().digest()
  let base_coe_probe_digest = base_coe_probe.digest()
  let builder = StringBuilder::new()
  for
    field in [
      composition_digest,
      runnable_digest,
      operation.operation_id(),
      operation.revision().to_string(),
      operation_digest,
      network_plan_digest,
      base_coe_probe.probe_id(),
      base_coe_probe_digest,
      base_coe_probe.request_deadline_cycle_budget().to_string(),
      base_coe_probe.completion_cycle_budget().to_string(),
      cycle_count.to_string(),
      run_nonce,
    ] {
    moonecat_full_run_guard_write_field(builder, field)
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    MoonEcatFullRunProgramContent,
    schema_version=2,
    @utf8.encode(builder.to_string()),
  )
  let digest = canonical.digest().to_hex()
  {
    composition_digest,
    runnable_digest,
    operation_digest,
    network_plan_digest,
    base_coe_probe_digest,
    cycle_count,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest,
    session_id: "moonecat-full-run." + digest,
  }
}

///|
/// Strictly reopen the exact pre-session program. The original fresh nonce is
/// recovered only from this content-addressed artifact; it is never inferred
/// from the derived session id.
pub fn MoonEcatFullRunProgram::from_canonical_bytes(
  canonical_bytes : Bytes,
  composition : MoonEcatFullRunProjectComposition,
  expected_digest~ : String,
) -> MoonEcatFullRunProgram raise @application.WorkbenchApplicationError {
  let fields = moonecat_full_run_guard_parse_fields(canonical_bytes, 12) catch {
    error =>
      raise InvalidComposition(
        "MoonECAT full-run program canonical fields: \{Repr(error)}",
      )
  }
  let cycle_count = moonecat_full_run_guard_parse_int(
    "program cycle count",
    fields[10],
  ) catch {
    error =>
      raise InvalidComposition(
        "MoonECAT full-run program cycle count: \{Repr(error)}",
      )
  }
  let reopened = MoonEcatFullRunProgram::new(
    composition,
    cycle_count~,
    run_nonce=fields[11],
  )
  if reopened.canonical_bytes != canonical_bytes ||
    reopened.digest_hex() != expected_digest ||
    reopened.session_id() != "moonecat-full-run." + expected_digest {
    raise InvalidComposition(
      "MoonECAT full-run program canonical content or digest is not exact",
    )
  }
  reopened
}

///|
pub fn MoonEcatFullRunProgram::cycle_count(
  self : MoonEcatFullRunProgram,
) -> Int {
  self.cycle_count
}

///|
pub fn MoonEcatFullRunProgram::base_coe_probe_digest(
  self : MoonEcatFullRunProgram,
) -> String {
  self.base_coe_probe_digest
}

///|
pub fn MoonEcatFullRunProgram::canonical_bytes(
  self : MoonEcatFullRunProgram,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunProgram::digest_hex(
  self : MoonEcatFullRunProgram,
) -> String {
  self.digest
}

///|
pub fn MoonEcatFullRunProgram::session_id(
  self : MoonEcatFullRunProgram,
) -> String {
  self.session_id
}

///|
fn MoonEcatFullRunProgram::matches(
  self : MoonEcatFullRunProgram,
  composition : MoonEcatFullRunProjectComposition,
) -> Bool {
  self.composition_digest == composition.digest_hex() &&
  self.runnable_digest == composition.runnable().pin().digest_hex() &&
  self.operation_digest == composition.operation_contract().digest() &&
  self.network_plan_digest == composition.network_plan().digest() &&
  self.base_coe_probe_digest == composition.base_coe_probe().digest()
}

///|
/// Immutable exact binding between one full-run composition and one already
/// running caller-owned Lockwire session. It contains no output authority.
pub struct MoonEcatFullRunOperationBinding {
  priv composition : MoonEcatFullRunProjectComposition
  priv session_id : String
  priv runnable : @activation.RunnableRevision
  priv operation_id : String
  priv backend_id : @model.BackendId
  priv resolved_backend_binding_digest : String
  priv run_configuration_digest : String
  priv target_identity : String
  priv verifier_id : String
  priv expected_scopes : Array[@isoassurance.AssuranceScope]
  priv effects : Array[@activation.OperationEffect]
  priv program : MoonEcatFullRunProgram
}

///|
pub fn MoonEcatFullRunOperationBinding::new(
  composition : MoonEcatFullRunProjectComposition,
  session : @runtime.LinkSession,
  program : MoonEcatFullRunProgram,
) -> MoonEcatFullRunOperationBinding raise @application.WorkbenchApplicationError {
  if session.state() != SessionRunning {
    raise InvalidComposition(
      "MoonECAT full-run requires an already-running LinkSession",
    )
  }
  if !program.matches(composition) {
    raise InvalidComposition(
      "MoonECAT full-run program does not match the exact composition",
    )
  }
  let operation = composition.operation_contract()
  let configuration = session.configuration()
  guard composition.runnable().activated().inspection().resolved_links()
    is [resolved] else {
    raise InvalidComposition(
      "MoonECAT full-run does not have one exact resolved link",
    )
  }
  if configuration.backend_id().value() != resolved.backend_id().value() ||
    configuration.backend_binding().backend_id().value() !=
    configuration.backend_id().value() ||
    configuration.session_id() != program.session_id() ||
    !moonecat_full_run_mode_matches_configuration(
      composition.selected_mode(),
      configuration,
    ) {
    raise InvalidComposition(
      "MoonECAT full-run session does not match the selected backend mode or exact program",
    )
  }
  let scopes = composition
    .live_assurance_plan()
    .assurance_scopes(composition.runnable().pin().digest_hex())
  {
    composition,
    session_id: configuration.session_id(),
    runnable: composition.runnable(),
    operation_id: operation.operation_id(),
    backend_id: resolved.backend_id(),
    resolved_backend_binding_digest: configuration
    .backend_binding()
    .digest()
    .to_hex(),
    run_configuration_digest: configuration.digest().to_hex(),
    target_identity: composition.target_identity(),
    verifier_id: composition.verifier_id(),
    expected_scopes: scopes,
    effects: composition.operation_effects(),
    program,
  }
}

///|
fn moonecat_full_run_mode_matches_configuration(
  mode : @model.RunMode,
  configuration : @runtime.RunConfiguration,
) -> Bool {
  match mode {
    Simulation =>
      configuration.backend_mode() == SimulationMode &&
      !configuration.fault_enabled()
    Replay =>
      configuration.backend_mode() == ReplayMode &&
      !configuration.fault_enabled()
    Fault =>
      configuration.backend_mode() == SimulationMode &&
      configuration.fault_enabled()
    Native =>
      configuration.backend_mode() == NativeMode &&
      !configuration.fault_enabled()
  }
}

///|
pub fn MoonEcatFullRunOperationBinding::session_id(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.session_id
}

///|
pub fn MoonEcatFullRunOperationBinding::runnable(
  self : MoonEcatFullRunOperationBinding,
) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn MoonEcatFullRunOperationBinding::operation_id(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.operation_id
}

///|
pub fn MoonEcatFullRunOperationBinding::backend_id(
  self : MoonEcatFullRunOperationBinding,
) -> @model.BackendId {
  self.backend_id
}

///|
pub fn MoonEcatFullRunOperationBinding::resolved_backend_binding_digest(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn MoonEcatFullRunOperationBinding::run_configuration_digest(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.run_configuration_digest
}

///|
pub fn MoonEcatFullRunOperationBinding::target_identity(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.target_identity
}

///|
pub fn MoonEcatFullRunOperationBinding::verifier_id(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.verifier_id
}

///|
pub fn MoonEcatFullRunOperationBinding::expected_scopes(
  self : MoonEcatFullRunOperationBinding,
) -> Array[@isoassurance.AssuranceScope] {
  self.expected_scopes.copy()
}

///|
pub fn MoonEcatFullRunOperationBinding::effects(
  self : MoonEcatFullRunOperationBinding,
) -> Array[@activation.OperationEffect] {
  self.effects.copy()
}

///|
pub fn MoonEcatFullRunOperationBinding::cycle_count(
  self : MoonEcatFullRunOperationBinding,
) -> Int {
  self.program.cycle_count()
}

///|
pub fn MoonEcatFullRunOperationBinding::program_digest(
  self : MoonEcatFullRunOperationBinding,
) -> String {
  self.program.digest_hex()
}

///|
pub fn MoonEcatFullRunOperationBinding::verification_request(
  self : MoonEcatFullRunOperationBinding,
  permit : @activation.RunPermit,
  now_ns~ : Int64,
  deadline_ns~ : Int64,
) -> @verification_run.VerificationRunRequest raise @verification_run.VerificationRunError {
  if deadline_ns - now_ns >
    self.runnable.activated().plan().resolved_budget().max_duration_ns() {
    raise InvalidVerificationRequest(
      "MoonECAT full-run deadline exceeds the runnable budget",
    )
  }
  @verification_run.VerificationRunRequest::new(
    session_id=self.session_id,
    runnable=self.runnable,
    permit~,
    operation_id=self.operation_id,
    backend_id=self.backend_id,
    resolved_backend_binding_digest=self.resolved_backend_binding_digest,
    run_configuration_digest=self.run_configuration_digest,
    target_identity=self.target_identity,
    verifier_id=self.verifier_id,
    expected_scopes=self.expected_scopes,
    effects=self.effects,
    now_ns~,
    deadline_ns~,
  )
}

///|
priv struct MoonEcatFullRunOperationState {
  handle : @verification_run.VerificationBackendHandle
  mut provider : @isochronon_provider.ProviderMainDeviceSession?
  mut provider_terminal : Bool
  mut provider_artifact_emitted : Bool
  mut execute_started : Bool
}

///|
/// Root lifecycle adapter. EtherCAT plan/output/cycle semantics remain in the
/// provider-owned session; this type owns only exact admission joins and the
/// caller-owned LinkSession finish/abort boundary.
pub struct MoonEcatFullRunOperationPort {
  priv binding : MoonEcatFullRunOperationBinding
  priv session : @runtime.LinkSession
  priv authority : @isochronon_provider.EtherCatOutputAuthority
  priv states : Array[MoonEcatFullRunOperationState]
}

///|
pub fn MoonEcatFullRunOperationPort::new(
  composition : MoonEcatFullRunProjectComposition,
  session : @runtime.LinkSession,
  authority : @isochronon_provider.EtherCatOutputAuthority,
  program~ : MoonEcatFullRunProgram,
) -> MoonEcatFullRunOperationPort raise @application.WorkbenchApplicationError {
  if authority.is_consumed() {
    raise InvalidComposition(
      "MoonECAT full-run output authority was already consumed",
    )
  }
  {
    binding: MoonEcatFullRunOperationBinding::new(composition, session, program),
    session,
    authority,
    states: [],
  }
}

///|
pub fn MoonEcatFullRunOperationPort::binding(
  self : MoonEcatFullRunOperationPort,
) -> MoonEcatFullRunOperationBinding {
  self.binding
}

///|
pub impl @verification_run.VerificationOperationPort for MoonEcatFullRunOperationPort with fn open_backend(
  self,
  request,
  _lease,
) {
  self.validate_request(request, BackendOpenStage)
  if !self.states.is_empty() || self.authority.is_consumed() {
    raise StageRejected(
      BackendOpenStage,
      "MoonECAT full-run operation port is single-use",
    )
  }
  let handle = @verification_run.VerificationBackendHandle::new(
    "moonecat-full-run." + request.session_id(),
  )
  self.states.push({
    handle,
    provider: None,
    provider_terminal: false,
    provider_artifact_emitted: false,
    execute_started: false,
  })
  @verification_run.VerificationBackendOpenResult::completed(handle)
}

///|
pub impl @verification_run.VerificationOperationPort for MoonEcatFullRunOperationPort with fn execute(
  self,
  request,
  consumed,
  handle,
) {
  let state = self.find(handle, ProviderOperationStage)
  if state.execute_started {
    return moonecat_full_run_failed_step(
      [],
      detail="MoonECAT full-run execute is single-use",
    )
  }
  state.execute_started = true
  let binding_error = self.request_or_consumed_mismatch(request, consumed)
  match binding_error {
    Some(detail) => return moonecat_full_run_failed_step([], detail~)
    None => ()
  }
  let context_digest = moonecat_full_run_execution_context_digest(
    self.binding,
    consumed,
  )
  let provider = @isochronon_provider.prepare_ethercat_main_device_session(
    plan=self.binding.composition.network_plan(),
    link_session=self.session,
    operation_deadline=@clock.DomainInstant::new(
      domain=self.session.configuration().clock_domain(),
      ns=request.deadline_ns(),
    ),
    execution_context_digest=context_digest,
    policy=@main_device.MainDevicePolicy::verification_default(),
  ) catch {
    error =>
      return moonecat_full_run_failed_step(
        [],
        detail="MoonECAT prepare: " + error.text(),
      )
  }
  state.provider = Some(provider)
  let outcome : Result[
    @isochronon_provider.ProviderMainDeviceRunResult,
    @main_device.MainDeviceError,
  ] = Ok(
    provider.run_bounded_safe_cycles_with_base_coe_probe(
      self.authority,
      first_cycle_at=self.session
        .now()
        .add(
          @core.Duration::from_ns(
            self.binding.composition.network_plan().cycle_time_ns(),
          ),
        ),
      cycle_count=self.binding.program.cycle_count(),
      probe=self.binding.composition.base_coe_probe(),
    ),
  ) catch {
    error => Err(error)
  }
  match outcome {
    Ok(result) => {
      state.provider_terminal = true
      self.provider_step_from_result(
        state,
        result,
        moonecat_full_run_authority_receipt_failure(result, consumed),
      )
    }
    Err(error) =>
      match provider.recover_run_result(error) {
        Some(result) => {
          state.provider_terminal = true
          self.provider_step_from_result(
            state,
            result,
            Some(
              moonecat_full_run_join_failure(
                "MoonECAT run: " + error.text(),
                moonecat_full_run_authority_receipt_failure(result, consumed).unwrap_or(
                  "",
                ),
              ),
            ),
          )
        }
        None => {
          state.provider_terminal = provider.state() == Stopped ||
            provider.state() == Incomplete
          moonecat_full_run_failed_step(
            [],
            detail="MoonECAT run: " + error.text(),
          )
        }
      }
  }
}

///|
pub impl @verification_run.VerificationOperationPort for MoonEcatFullRunOperationPort with fn reach_terminal(
  self,
  handle,
) {
  let state = self.find(handle, BackendTerminalStage)
  if !state.provider_terminal {
    return moonecat_full_run_failed_step(
      [],
      detail="MoonECAT provider session is not terminal",
    )
  }
  let trace = self.session.finish() catch {
    error =>
      return moonecat_full_run_failed_step(
        [],
        detail="Lockwire finish: \{Repr(error)}",
      )
  }
  let artifact = moonecat_full_run_trace_artifact(trace)
  self.remove(handle)
  moonecat_full_run_completed_step([artifact])
}

///|
pub impl @verification_run.VerificationOperationPort for MoonEcatFullRunOperationPort with fn abort_backend(
  self,
  handle,
) {
  let state = self.find(handle, BackendTerminalStage)
  let artifacts : Array[@verification_run.VerificationEvidenceArtifact] = []
  let failures : Array[String] = []
  match state.provider {
    Some(provider) if !state.provider_terminal => {
      let cleanup : Result[
        @isochronon_provider.ProviderMainDeviceRunResult?,
        @main_device.MainDeviceError,
      ] = Ok(
        match provider.state() {
          CyclicOperational => Some(provider.cancel_cyclic())
          Stopped | Incomplete => None
          _ => {
            ignore(provider.stop(reason=CancelledStop))
            None
          }
        },
      ) catch {
        error => Err(error)
      }
      match cleanup {
        Ok(Some(result)) =>
          self.push_provider_artifact(state, result, artifacts) catch {
            error => failures.push("provider evidence: \{Repr(error)}")
          }
        Ok(None) => ()
        Err(error) =>
          match provider.recover_run_result(error) {
            Some(result) =>
              self.push_provider_artifact(state, result, artifacts) catch {
                evidence_error =>
                  failures.push("provider evidence: \{Repr(evidence_error)}")
              }
            None => failures.push("provider cleanup: " + error.text())
          }
      }
      state.provider_terminal = true
    }
    _ => ()
  }
  if self.session.state() != SessionTerminal {
    let trace = self.session.abort("moonecat-full-run-verification-abort") catch {
      error => {
        failures.push("Lockwire abort: \{Repr(error)}")
        self.remove(handle)
        return moonecat_full_run_failed_step(
          artifacts,
          detail=failures.join(" | "),
        )
      }
    }
    artifacts.push(moonecat_full_run_trace_artifact(trace))
  }
  self.remove(handle)
  if failures.is_empty() {
    moonecat_full_run_completed_step(artifacts)
  } else {
    moonecat_full_run_failed_step(artifacts, detail=failures.join(" | "))
  }
}

///|
fn MoonEcatFullRunOperationPort::validate_request(
  self : MoonEcatFullRunOperationPort,
  request : @verification_run.VerificationRunRequest,
  stage : @verification_run.VerificationRunStage,
) -> Unit raise @verification_run.VerificationRunError {
  let configuration = self.session.configuration()
  let scopes = request.expected_scopes()
  let expected_scopes = self.binding.expected_scopes
  if self.session.state() != SessionRunning ||
    configuration.session_id() != self.binding.session_id ||
    configuration.backend_id().value() != self.binding.backend_id.value() ||
    configuration.backend_binding().digest().to_hex() !=
    self.binding.resolved_backend_binding_digest ||
    configuration.digest().to_hex() != self.binding.run_configuration_digest ||
    request.session_id() != self.binding.session_id ||
    request.runnable().pin().digest_hex() !=
    self.binding.runnable.pin().digest_hex() ||
    request.operation_id() != self.binding.operation_id ||
    request.backend_id() != self.binding.backend_id ||
    request.resolved_backend_binding_digest() !=
    self.binding.resolved_backend_binding_digest ||
    request.run_configuration_digest() != self.binding.run_configuration_digest ||
    request.target_identity() != self.binding.target_identity ||
    request.verifier_id() != self.binding.verifier_id ||
    request.effects().length() != self.binding.effects.length() ||
    request.effects().any(effect => !self.binding.effects.contains(effect)) ||
    scopes.length() != expected_scopes.length() ||
    scopes.any(scope => !expected_scopes.contains(scope)) {
    raise StageRejected(
      stage, "MoonECAT full-run request does not match the exact operation binding",
    )
  }
}

///|
fn MoonEcatFullRunOperationPort::request_or_consumed_mismatch(
  self : MoonEcatFullRunOperationPort,
  request : @verification_run.VerificationRunRequest,
  consumed : @activation.ConsumedRunPermit,
) -> String? {
  let mismatch = Result::Ok(
    self.validate_request(request, ProviderOperationStage),
  ) catch {
    error => Err(error)
  }
  if mismatch is Err(_) ||
    consumed.permit_digest() != request.permit_digest() ||
    consumed.purpose() != VerificationRun ||
    !consumed.activated_pin().equals(self.binding.runnable.activated().pin()) ||
    consumed.runnable_digest() != self.binding.runnable.pin().digest_hex() ||
    consumed.backend_id() != self.binding.backend_id ||
    consumed.subject().operation_id() != Some(self.binding.operation_id) ||
    consumed.resolved_backend_binding_digest() !=
    self.binding.resolved_backend_binding_digest ||
    consumed.run_configuration_digest() != self.binding.run_configuration_digest ||
    consumed.target_identity() != self.binding.target_identity ||
    consumed.nonce() != self.binding.session_id ||
    consumed.effects().length() != self.binding.effects.length() ||
    consumed.effects().any(effect => !self.binding.effects.contains(effect)) {
    Some("MoonECAT consumed permit does not match the exact operation binding")
  } else {
    None
  }
}

///|
fn MoonEcatFullRunOperationPort::provider_step_from_result(
  self : MoonEcatFullRunOperationPort,
  state : MoonEcatFullRunOperationState,
  result : @isochronon_provider.ProviderMainDeviceRunResult,
  failure : String?,
) -> @verification_run.VerificationOperationStepResult {
  let artifacts : Array[@verification_run.VerificationEvidenceArtifact] = []
  self.push_provider_artifact(state, result, artifacts) catch {
    error =>
      return moonecat_full_run_failed_step(
        [],
        detail="MoonECAT evidence: \{Repr(error)}",
      )
  }
  match failure {
    Some(detail) => moonecat_full_run_failed_step(artifacts, detail~)
    None => moonecat_full_run_completed_step(artifacts)
  }
}

///|
fn moonecat_full_run_completed_step(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
) -> @verification_run.VerificationOperationStepResult {
  try! @verification_run.VerificationOperationStepResult::completed(artifacts)
}

///|
fn moonecat_full_run_failed_step(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
  detail~ : String,
) -> @verification_run.VerificationOperationStepResult {
  try! @verification_run.VerificationOperationStepResult::failed(
    artifacts,
    detail=moonecat_full_run_bounded_failure_detail(detail),
  )
}

///|
fn moonecat_full_run_bounded_failure_detail(detail : String) -> String {
  let bytes = @utf8.encode(detail)
  if !bytes.is_empty() && bytes.length() <= 4_096 {
    return detail
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatFullRunExecutionContext,
      schema_version=2,
      bytes,
    )
    .digest()
    .to_hex()
  "MoonECAT failure detail was empty or exceeded 4096 UTF-8 bytes; digest=" +
  digest
}

///|
fn moonecat_full_run_authority_receipt_failure(
  result : @isochronon_provider.ProviderMainDeviceRunResult,
  consumed : @activation.ConsumedRunPermit,
) -> String? {
  if result.core().terminal().authority_receipt_digest() ==
    Some(consumed.permit_digest()) {
    None
  } else {
    Some("MoonECAT output authority receipt does not match the consumed permit")
  }
}

///|
fn moonecat_full_run_join_failure(left : String, right : String) -> String {
  if left.is_empty() {
    right
  } else if right.is_empty() {
    left
  } else {
    left + " | " + right
  }
}

///|
fn MoonEcatFullRunOperationPort::push_provider_artifact(
  _self : MoonEcatFullRunOperationPort,
  state : MoonEcatFullRunOperationState,
  result : @isochronon_provider.ProviderMainDeviceRunResult,
  output : Array[@verification_run.VerificationEvidenceArtifact],
) -> Unit raise @verification_run.VerificationRunError {
  if state.provider_artifact_emitted {
    return
  }
  let evidence = result.evidence_artifact() catch {
    error =>
      raise StageRejected(
        ProviderOperationStage,
        "MoonECAT evidence: \{Repr(error)}",
      )
  }
  output.push(
    @verification_run.VerificationEvidenceArtifact::from_content_address(
      owner=@isochronon_provider.isochronon_provider_package_id(),
      schema_id=evidence.schema_id(),
      content_digest=evidence.digest(),
      canonical_bytes=evidence.canonical_bytes(),
    ),
  )
  state.provider_artifact_emitted = true
}

///|
fn MoonEcatFullRunOperationPort::find(
  self : MoonEcatFullRunOperationPort,
  handle : @verification_run.VerificationBackendHandle,
  stage : @verification_run.VerificationRunStage,
) -> MoonEcatFullRunOperationState raise @verification_run.VerificationRunError {
  for state in self.states {
    if state.handle.identity() == handle.identity() {
      return state
    }
  }
  raise StageRejected(stage, "MoonECAT backend handle is unknown")
}

///|
fn MoonEcatFullRunOperationPort::remove(
  self : MoonEcatFullRunOperationPort,
  handle : @verification_run.VerificationBackendHandle,
) -> Unit {
  for index, state in self.states {
    if state.handle.identity() == handle.identity() {
      ignore(self.states.remove(index))
      return
    }
  }
}

///|
fn moonecat_full_run_execution_context_digest(
  binding : MoonEcatFullRunOperationBinding,
  consumed : @activation.ConsumedRunPermit,
) -> String {
  let builder = StringBuilder::new()
  for
    field in [
      binding.composition.digest_hex(),
      binding.runnable.pin().digest_hex(),
      binding.composition.network_plan().digest(),
      binding.run_configuration_digest,
      consumed.permit_digest(),
      binding.program.digest_hex(),
      binding.program.cycle_count().to_string(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  try! @isocontent.CanonicalBytes::new(
    MoonEcatFullRunExecutionContext,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  .digest()
  .to_hex()
}

///|
fn moonecat_full_run_trace_artifact(
  trace : @trace.RunTraceArtifact,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="lockwire.trace",
    schema_id="lockwire.run-trace-artifact.v2",
    content_digest=trace.digest_hex(),
    canonical_bytes=trace.canonical_bytes(),
  )
}
