///|
/// Evidence-preserving result of one caller-owned LinkSession open attempt.
pub struct MoonEcatFullRunSessionOpenResult {
  priv session : @runtime.LinkSession?
  priv step : @verification_run.VerificationOperationStepResult
}

///|
pub fn MoonEcatFullRunSessionOpenResult::completed(
  session : @runtime.LinkSession,
  artifacts? : Array[@verification_run.VerificationEvidenceArtifact] = [],
) -> MoonEcatFullRunSessionOpenResult raise @verification_run.VerificationRunError {
  {
    session: Some(session),
    step: @verification_run.VerificationOperationStepResult::completed(
      artifacts,
    ),
  }
}

///|
pub fn MoonEcatFullRunSessionOpenResult::failed(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
  detail~ : String,
) -> MoonEcatFullRunSessionOpenResult raise @verification_run.VerificationRunError {
  {
    session: None,
    step: @verification_run.VerificationOperationStepResult::failed(
      artifacts,
      detail~,
    ),
  }
}

///|
pub fn MoonEcatFullRunSessionOpenResult::session(
  self : MoonEcatFullRunSessionOpenResult,
) -> @runtime.LinkSession? {
  self.session
}

///|
pub fn MoonEcatFullRunSessionOpenResult::artifacts(
  self : MoonEcatFullRunSessionOpenResult,
) -> Array[@verification_run.VerificationEvidenceArtifact] {
  self.step.artifacts()
}

///|
pub fn MoonEcatFullRunSessionOpenResult::failure_detail(
  self : MoonEcatFullRunSessionOpenResult,
) -> String? {
  self.step.failure_detail()
}

///|
/// Supplies the post-capture target re-observation and caller-owned session.
/// Implementations must not open the session from `reobserve`; `open_session`
/// owns partial-open cleanup and returns its evidence without a live handle.
pub(open) trait MoonEcatFullRunSessionOpenPort {
  fn reobserve(
    Self,
    @verification_run.VerificationRunRequest,
    MoonEcatFullRunExecuteReceipt,
    @runtime.RunConfiguration,
  ) -> @verification_run.VerificationEvidenceArtifact raise @verification_run.VerificationRunError
  fn open_session(Self, @runtime.RunConfiguration) -> MoonEcatFullRunSessionOpenResult raise @verification_run.VerificationRunError
}

///|
priv struct MoonEcatFullRunGuardedOperationState {
  handle : @verification_run.VerificationBackendHandle
  inner : MoonEcatFullRunOperationPort
  request : @verification_run.VerificationRunRequest
  mut oracle_observed : Bool
}

///|
/// Post-capture wrapper around the R3B1 operation adapter. It owns only the
/// V1C2 guard, fresh target/session open and V1C1 oracle join.
pub struct MoonEcatFullRunGuardedOperationPort[S, O] {
  priv composition : MoonEcatFullRunProjectComposition
  priv program : MoonEcatFullRunProgram
  priv configuration : @runtime.RunConfiguration
  priv manifest : MoonEcatFullRunSafetyManifest
  priv oracle : @profile_cia402.Cia402EffectOracleIdentity
  priv verifier_deployment : MoonEcatFullRunVerifierDeployment
  priv execute_guard : MoonEcatFullRunExecuteGuard
  priv explicit_execute_once : Bool
  priv expected_backend_id : @model.BackendId
  priv expected_scopes : Array[@isoassurance.AssuranceScope]
  priv session_port : S
  priv oracle_port : O
  priv authority : @isochronon_provider.EtherCatOutputAuthority
  priv now_ns : () -> Int64
  priv states : Array[MoonEcatFullRunGuardedOperationState]
}

///|
pub fn[S, O] MoonEcatFullRunGuardedOperationPort::new(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  configuration : @runtime.RunConfiguration,
  manifest~ : MoonEcatFullRunSafetyManifest,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  verifier_deployment~ : MoonEcatFullRunVerifierDeployment,
  execute_guard~ : MoonEcatFullRunExecuteGuard,
  explicit_execute_once~ : Bool,
  session_port~ : S,
  oracle_port~ : O,
  authority~ : @isochronon_provider.EtherCatOutputAuthority,
  now_ns~ : () -> Int64,
) -> MoonEcatFullRunGuardedOperationPort[S, O] raise @verification_run.VerificationRunError {
  let expected_scopes = composition
    .live_assurance_plan()
    .assurance_scopes(composition.runnable().pin().digest_hex()) catch {
      error =>
        raise InvalidVerificationRequest(
          "full-run assurance scopes: \{Repr(error)}",
        )
    }
  guard composition.runnable().activated().inspection().resolved_links()
    is [resolved] else {
    raise InvalidVerificationRequest(
      "guarded full-run requires one resolved backend",
    )
  }
  let expected_backend_id = resolved.backend_id()
  if composition.selected_mode() != Native ||
    !program.matches(composition) ||
    configuration.session_id() != program.session_id() ||
    configuration.backend_mode() != NativeMode ||
    configuration.backend_id().value() != expected_backend_id.value() ||
    configuration.backend_binding().digest().to_hex() !=
    manifest.resolved_backend_binding_digest() ||
    configuration.backend_catalog_digest().to_hex() !=
    manifest.backend_catalog_digest() ||
    manifest.composition_digest() != composition.digest_hex() ||
    manifest.project_revision_digest() !=
    composition.revision_record().digest_hex() ||
    manifest.runnable_digest() != composition.runnable().pin().digest_hex() ||
    manifest.network_plan_digest() != composition.network_plan().digest() ||
    manifest.program_digest() != program.digest_hex() ||
    manifest.session_id() != program.session_id() ||
    manifest.target_identity() != composition.target_identity() ||
    manifest.oracle_identity_digest() != oracle.digest_hex() ||
    manifest.expectation().oracle_identity_digest() != oracle.digest_hex() ||
    verifier_deployment.verifier_id() != composition.verifier_id() ||
    verifier_deployment.assurance_plan_digest() !=
    composition.live_assurance_plan().digest_hex() ||
    execute_guard.manifest.digest_hex() != manifest.digest_hex() ||
    execute_guard.composition_digest != composition.digest_hex() ||
    execute_guard.program_digest != program.digest_hex() ||
    execute_guard.session_id != program.session_id() ||
    execute_guard.oracle_identity_digest != oracle.digest_hex() ||
    execute_guard.is_consumed() ||
    authority.is_consumed() ||
    expected_scopes.length() != 9 {
    raise InvalidVerificationRequest(
      "guarded full-run inputs do not form one exact Native composition",
    )
  }
  {
    composition,
    program,
    configuration,
    manifest,
    oracle,
    verifier_deployment,
    execute_guard,
    explicit_execute_once,
    expected_backend_id,
    expected_scopes,
    session_port,
    oracle_port,
    authority,
    now_ns,
    states: [],
  }
}

///|
pub fn[S, O] MoonEcatFullRunGuardedOperationPort::guard_consumed(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
) -> Bool {
  self.execute_guard.is_consumed()
}

///|
pub impl[
  S : MoonEcatFullRunSessionOpenPort,
  O : @profile_cia402.Cia402SafeOutputEffectOraclePort,
] @verification_run.VerificationOperationPort for MoonEcatFullRunGuardedOperationPort[
  S,
  O,
] with fn open_backend(self, request, lease) {
  let static_artifacts = self.static_authority_artifacts()
  match self.request_mismatch(request) {
    Some(detail) => return guarded_open_failed(static_artifacts, detail~)
    None => ()
  }
  if !self.states.is_empty() || self.execute_guard.is_consumed() {
    return guarded_open_failed(
      static_artifacts,
      detail="guarded full-run operation is single-use",
    )
  }
  let now_ns = (self.now_ns)()
  let receipt = self.execute_guard.consume_once(
    explicit_execute_once=self.explicit_execute_once,
    now_ns~,
  ) catch {
    error =>
      return guarded_open_failed(
        static_artifacts,
        detail="execute guard: \{Repr(error)}",
      )
  }
  let open_artifacts = static_artifacts.copy()
  open_artifacts.push(moonecat_full_run_guard_receipt_artifact(receipt))
  let reobservation = MoonEcatFullRunSessionOpenPort::reobserve(
    self.session_port,
    request,
    receipt,
    self.configuration,
  ) catch {
    error =>
      return guarded_open_failed(
        open_artifacts,
        detail="target re-observation: \{Repr(error)}",
      )
  }
  guarded_push_unique_artifact(
    open_artifacts, reobservation, "target re-observation",
  ) catch {
    error =>
      return guarded_open_failed(
        open_artifacts,
        detail="target re-observation evidence: \{Repr(error)}",
      )
  }
  let session_opened = MoonEcatFullRunSessionOpenPort::open_session(
    self.session_port,
    self.configuration,
  ) catch {
    error =>
      return guarded_open_failed(
        open_artifacts,
        detail="LinkSession open: \{Repr(error)}",
      )
  }
  for artifact in session_opened.artifacts() {
    guarded_push_unique_artifact(open_artifacts, artifact, "LinkSession open") catch {
      error => {
        let cleanup = match session_opened.session() {
          Some(session) =>
            guarded_abort_unowned_session(session, open_artifacts).unwrap_or("")
          None => ""
        }
        return guarded_open_failed(
          open_artifacts,
          detail=guarded_join_failure(
            "LinkSession open evidence: \{Repr(error)}",
            cleanup,
          ),
        )
      }
    }
  }
  guard session_opened.failure_detail() is None &&
    session_opened.session() is Some(session) else {
    return guarded_open_failed(
      open_artifacts,
      detail=session_opened
        .failure_detail()
        .unwrap_or("session adapter did not transfer a running session"),
    )
  }
  if session.state() != SessionRunning ||
    session.configuration().digest().to_hex() !=
    self.configuration.digest().to_hex() {
    let cleanup = guarded_abort_unowned_session(session, open_artifacts)
    return guarded_open_failed(
      open_artifacts,
      detail=guarded_join_failure(
        "session adapter returned a non-running or mismatched session",
        cleanup.unwrap_or(""),
      ),
    )
  }
  let inner = MoonEcatFullRunOperationPort::new(
    self.composition,
    session,
    self.authority,
    program=self.program,
  ) catch {
    error => {
      let cleanup = guarded_abort_unowned_session(session, open_artifacts)
      return guarded_open_failed(
        open_artifacts,
        detail=guarded_join_failure(
          "R3B1 operation binding: \{Repr(error)}",
          cleanup.unwrap_or(""),
        ),
      )
    }
  }
  let opened = @verification_run.VerificationOperationPort::open_backend(
    inner, request, lease,
  ) catch {
    error => {
      let cleanup = guarded_abort_unowned_session(session, open_artifacts)
      return guarded_open_failed(
        open_artifacts,
        detail=guarded_join_failure(
          "R3B1 backend open: \{Repr(error)}",
          cleanup.unwrap_or(""),
        ),
      )
    }
  }
  for artifact in opened.artifacts() {
    guarded_push_unique_artifact(open_artifacts, artifact, "R3B1 backend open") catch {
      error => {
        let cleanup = guarded_abort_unowned_session(session, open_artifacts)
        return guarded_open_failed(
          open_artifacts,
          detail=guarded_join_failure(
            "R3B1 backend-open evidence: \{Repr(error)}",
            cleanup.unwrap_or(""),
          ),
        )
      }
    }
  }
  guard opened.failure_detail() is None && opened.handle() is Some(handle) else {
    let cleanup = guarded_abort_unowned_session(session, open_artifacts)
    return guarded_open_failed(
      open_artifacts,
      detail=guarded_join_failure(
        opened
        .failure_detail()
        .unwrap_or("R3B1 backend open did not transfer a handle"),
        cleanup.unwrap_or(""),
      ),
    )
  }
  self.states.push({ handle, inner, request, oracle_observed: false })
  @verification_run.VerificationBackendOpenResult::completed(
    handle,
    artifacts=open_artifacts,
  )
}

///|
pub impl[
  S : MoonEcatFullRunSessionOpenPort,
  O : @profile_cia402.Cia402SafeOutputEffectOraclePort,
] @verification_run.VerificationOperationPort for MoonEcatFullRunGuardedOperationPort[
  S,
  O,
] with fn execute(self, request, consumed, handle) {
  let state = self.find(handle, ProviderOperationStage)
  let step = @verification_run.VerificationOperationPort::execute(
    state.inner,
    request,
    consumed,
    handle,
  )
  self.observe_after_provider(state, step)
}

///|
pub impl[
  S : MoonEcatFullRunSessionOpenPort,
  O : @profile_cia402.Cia402SafeOutputEffectOraclePort,
] @verification_run.VerificationOperationPort for MoonEcatFullRunGuardedOperationPort[
  S,
  O,
] with fn reach_terminal(self, handle) {
  let state = self.find(handle, BackendTerminalStage)
  if !state.oracle_observed {
    return guarded_failed_step(
      [],
      detail="oracle was not completed after the provider step",
    )
  }
  let terminal = @verification_run.VerificationOperationPort::reach_terminal(
    state.inner,
    handle,
  )
  if terminal.failure_detail() is None {
    self.remove(handle)
  }
  terminal
}

///|
fn[S, O : @profile_cia402.Cia402SafeOutputEffectOraclePort] MoonEcatFullRunGuardedOperationPort::observe_after_provider(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
  state : MoonEcatFullRunGuardedOperationState,
  provider_step : @verification_run.VerificationOperationStepResult,
) -> @verification_run.VerificationOperationStepResult {
  let not_before_ns = (self.now_ns)()
  let deadline_ns = if state.request.deadline_ns() <
    self.manifest.expires_at_ns() {
    state.request.deadline_ns()
  } else {
    self.manifest.expires_at_ns()
  }
  if not_before_ns < 0L || deadline_ns <= not_before_ns {
    return guarded_append_step_artifacts(
      provider_step,
      [],
      additional_failure=Some(
        "oracle observation window expired after provider execution",
      ),
    )
  }
  let oracle_request = @profile_cia402.Cia402SafeOutputEffectOracleRequest::new(
    session_id=self.program.session_id(),
    runnable_digest=self.composition.runnable().pin().digest_hex(),
    program_digest=self.program.digest_hex(),
    safety_manifest_digest=self.manifest.digest_hex(),
    expectation=self.manifest.expectation(),
    observation_clock_domain=self.configuration.clock_domain().name(),
    observation_not_before_ns=not_before_ns,
    observation_deadline_ns=deadline_ns,
  ) catch {
    error =>
      return guarded_append_step_artifacts(
        provider_step,
        [],
        additional_failure=Some("oracle request: \{Repr(error)}"),
      )
  }
  let oracle_artifacts = [
    moonecat_full_run_oracle_request_artifact(oracle_request),
  ]
  let oracle_result = @profile_cia402.Cia402SafeOutputEffectOraclePort::observe(
    self.oracle_port,
    oracle_request,
  ) catch {
    error =>
      return guarded_append_step_artifacts(
        provider_step,
        oracle_artifacts,
        additional_failure=Some("oracle observe: \{Repr(error)}"),
      )
  }
  guarded_push_unique_artifact(
    oracle_artifacts,
    moonecat_full_run_oracle_observation_artifact(oracle_result.observation()),
    "oracle observation",
  ) catch {
    error =>
      return guarded_append_step_artifacts(
        provider_step,
        oracle_artifacts,
        additional_failure=Some("oracle observation evidence: \{Repr(error)}"),
      )
  }
  match oracle_result.evidence() {
    Some(evidence) =>
      guarded_push_unique_artifact(
        oracle_artifacts,
        moonecat_full_run_external_oracle_artifact(evidence),
        "external oracle evidence",
      ) catch {
        error =>
          return guarded_append_step_artifacts(
            provider_step,
            oracle_artifacts,
            additional_failure=Some("external oracle evidence: \{Repr(error)}"),
          )
      }
    None => ()
  }
  state.oracle_observed = true
  guarded_append_step_artifacts(
    provider_step,
    oracle_artifacts,
    additional_failure=None,
  )
}

///|
pub impl[
  S : MoonEcatFullRunSessionOpenPort,
  O : @profile_cia402.Cia402SafeOutputEffectOraclePort,
] @verification_run.VerificationOperationPort for MoonEcatFullRunGuardedOperationPort[
  S,
  O,
] with fn abort_backend(self, handle) {
  let state = self.find(handle, BackendTerminalStage)
  let step = @verification_run.VerificationOperationPort::abort_backend(
    state.inner,
    handle,
  )
  self.remove(handle)
  step
}

///|
fn[S, O] MoonEcatFullRunGuardedOperationPort::request_mismatch(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
  request : @verification_run.VerificationRunRequest,
) -> String? {
  let expected_effects = self.composition.operation_effects()
  if request.session_id() != self.program.session_id() ||
    request.runnable().pin().digest_hex() !=
    self.composition.runnable().pin().digest_hex() ||
    request.operation_id() !=
    self.composition.operation_contract().operation_id() ||
    request.backend_id() != self.expected_backend_id ||
    request.resolved_backend_binding_digest() !=
    self.configuration.backend_binding().digest().to_hex() ||
    request.run_configuration_digest() != self.configuration.digest().to_hex() ||
    request.target_identity() != self.manifest.target_identity() ||
    request.verifier_id() != self.composition.verifier_id() ||
    request.deadline_ns() > self.manifest.expires_at_ns() ||
    request.effects().length() != expected_effects.length() ||
    request.effects().any(effect => !expected_effects.contains(effect)) ||
    request.expected_scopes().length() != self.expected_scopes.length() ||
    request
    .expected_scopes()
    .any(scope => !self.expected_scopes.contains(scope)) {
    Some("request does not match the guarded Native composition")
  } else {
    None
  }
}

///|
fn[S, O] MoonEcatFullRunGuardedOperationPort::static_authority_artifacts(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
) -> Array[@verification_run.VerificationEvidenceArtifact] {
  [
    moonecat_full_run_verifier_deployment_artifact(self.verifier_deployment),
    moonecat_full_run_program_artifact(self.program),
    moonecat_full_run_oracle_identity_artifact(self.oracle),
    moonecat_full_run_expectation_artifact(self.manifest.expectation()),
    moonecat_full_run_safety_manifest_artifact(self.manifest),
  ]
}

///|
fn[S, O] MoonEcatFullRunGuardedOperationPort::find(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
  handle : @verification_run.VerificationBackendHandle,
  stage : @verification_run.VerificationRunStage,
) -> MoonEcatFullRunGuardedOperationState raise @verification_run.VerificationRunError {
  for state in self.states {
    if state.handle.identity() == handle.identity() {
      return state
    }
  }
  raise StageRejected(stage, "guarded full-run backend handle is unknown")
}

///|
fn[S, O] MoonEcatFullRunGuardedOperationPort::remove(
  self : MoonEcatFullRunGuardedOperationPort[S, O],
  handle : @verification_run.VerificationBackendHandle,
) -> Unit {
  for index, state in self.states {
    if state.handle.identity() == handle.identity() {
      ignore(self.states.remove(index))
      return
    }
  }
}
