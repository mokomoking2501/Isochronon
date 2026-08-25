///|
pub struct Ar7vSafeOpEnvironmentPort {
  priv target : Ar7vSafeOpTarget
}

///|
pub fn Ar7vSafeOpEnvironmentPort::new(
  target : Ar7vSafeOpTarget,
) -> Ar7vSafeOpEnvironmentPort {
  { target, }
}

///|
pub impl @verification_run.VerificationEnvironmentPort for Ar7vSafeOpEnvironmentPort with fn sample(
  self,
  request,
  _lease,
) {
  if !ar7v_safeop_request_matches(self.target, request) {
    raise @verification_run.StageRejected(
      @verification_run.EnvironmentSampleStage,
      "request does not pin the concrete SafeOp verification target",
    )
  }
  ar7v_reobserve_fixed_environment(self.target.config(), self.target.facts())
  let reobserved_at_ns = @os_native.native_utc_now_ns() catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.EnvironmentSampleStage,
        "UTC clock: \{Repr(error)}",
      )
  }
  let bytes = ar7v_safeop_environment_bytes(self.target, reobserved_at_ns~)
  @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="lockwire.native.npcap.environment",
    schema_id=@contract.ar7m7_safeop_environment_schema_id,
    content_digest=@contract.ar7v_raw_sha256_hex(bytes),
    canonical_bytes=bytes,
  )
}

///|
fn ar7v_safeop_environment_bytes(
  target : Ar7vSafeOpTarget,
  reobserved_at_ns~ : Int64,
) -> Bytes {
  let facts = target.facts()
  let composition = target.composition()
  let bundle = composition.asset_bundle()
  let verification_target = target.verification_target()
  let builder = StringBuilder::new()
  for
    value in [
      @contract.ar7m7_safeop_environment_schema_id,
      @contract.ar7v_target_identity,
      facts.npf_interface_name,
      facts.interface_guid,
      facts.interface_luid,
      facts.interface_index.to_string(),
      facts.current_mac,
      facts.permanent_mac,
      facts.interface_type.to_string(),
      facts.physical_medium.to_string(),
      facts.media_connect_state.to_string(),
      facts.link_up.to_string(),
      facts.transmit_speed_bps.to_string(),
      facts.receive_speed_bps.to_string(),
      facts.wpcap_path,
      facts.wpcap_sha256,
      facts.packet_path,
      facts.packet_sha256,
      target.dumpcap().absolute_path(),
      target.dumpcap().version(),
      target.dumpcap().sha256(),
      target.tshark().absolute_path(),
      target.tshark().version(),
      target.tshark().sha256(),
      target.verifier().absolute_path(),
      target.verifier().sha256(),
      composition.digest_hex(),
      verification_target.digest(),
      target.identity_policy().digest(),
      bundle.binding().digest(),
      bundle.profile().profile().digest(),
      bundle.policy().digest(),
      verification_target.mapping_digest(),
      reobserved_at_ns.to_string(),
    ] {
    ar7v_field(builder, value)
  }
  @utf8.encode(builder.to_string())
}

///|
struct Ar7vSafeOpOperationState {
  handle : @verification_run.VerificationBackendHandle
  session : @runtime.LinkSession
}

///|
pub struct Ar7vSafeOpOperationPort {
  priv target : Ar7vSafeOpTarget
  priv states : Array[Ar7vSafeOpOperationState]
}

///|
pub fn Ar7vSafeOpOperationPort::new(
  target : Ar7vSafeOpTarget,
) -> Ar7vSafeOpOperationPort {
  { target, states: [] }
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vSafeOpOperationPort with fn open_backend(
  self,
  request,
  _lease,
) {
  if !ar7v_safeop_request_matches(self.target, request) {
    raise @verification_run.StageRejected(
      @verification_run.BackendOpenStage,
      "request does not pin the concrete SafeOp verification target",
    )
  }
  let session = @runtime.LinkSession::prepare(
    self.target.run_configuration(),
    self.target.catalog(),
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.BackendOpenStage,
        "prepare: \{Repr(error)}",
      )
  }
  session.open() catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.BackendOpenStage,
        "open: \{Repr(error)}",
      )
  }
  let handle = @verification_run.VerificationBackendHandle::new(
    "native.npcap.safeop." + request.session_id(),
  )
  self.states.push({ handle, session })
  handle
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vSafeOpOperationPort with fn execute(
  self,
  request,
  consumed,
  handle,
) {
  let state = self.find(handle, @verification_run.ProviderOperationStage)
  if !ar7v_safeop_request_matches(self.target, request) ||
    !ar7v_consumed_receipt_matches(request, consumed) {
    raise @verification_run.StageRejected(
      @verification_run.ProviderOperationStage,
      "consumed SafeOp permit receipt mismatch",
    )
  }
  let context = @isochronon_provider.EthernetFrameContext::new(
    resolved_binding_digest=request.resolved_backend_binding_digest(),
    current_mac=parse_ar7v_mac(self.target.facts().current_mac),
    clock_domain=self.target.run_configuration().clock_domain(),
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.ProviderOperationStage,
        "frame context: \{Repr(error)}",
      )
  }
  let adapter = @isochronon_provider.LockwireEtherCatLinkAdapter::from_link_session(
    state.session,
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.ProviderOperationStage,
        "MoonECAT link adapter: \{Repr(error)}",
      )
  }
  let link = @isochronon_provider.SafeOpPdoLinkPort::from_adapter(adapter)
  let bundle = self.target.composition().asset_bundle()
  let sink = @isochronon_provider.BoundedPdoEvidenceSink::new(
    max_events=bundle.policy().max_evidence_events(),
    append_fn=_event => (),
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.ProviderOperationStage,
        "evidence sink: \{Repr(error)}",
      )
  }
  let result = @isochronon_provider.run_safeop_readonly_pdo(
    binding=bundle.binding(),
    profile=bundle.profile(),
    context~,
    identity_policy=self.target.identity_policy(),
    policy=bundle.policy(),
    deadline=@clock.DomainInstant::new(
      domain=self.target.run_configuration().clock_domain(),
      ns=request.deadline_ns(),
    ),
    port=link,
    sink~,
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.ProviderOperationStage,
        "MoonECAT SafeOp: \{Repr(error)}",
      )
  }
  @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner=@isochronon_provider.isochronon_provider_package_id(),
    schema_id=bundle.operation_contract().result_schema_id(),
    content_digest=result.digest(),
    canonical_bytes=result.canonical_bytes(),
  )
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vSafeOpOperationPort with fn reach_terminal(
  self,
  handle,
) {
  let state = self.find(handle, @verification_run.BackendTerminalStage)
  let trace = state.session.finish() catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.BackendTerminalStage,
        "finish: \{Repr(error)}",
      )
  }
  self.remove(handle)
  Some(ar7v_safeop_trace_evidence(trace))
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vSafeOpOperationPort with fn abort_backend(
  self,
  handle,
) {
  let state = self.find(handle, @verification_run.BackendTerminalStage)
  let trace = state.session.abort("verification-run-safeop-abort") catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.BackendTerminalStage,
        "abort: \{Repr(error)}",
      )
  }
  self.remove(handle)
  Some(ar7v_safeop_trace_evidence(trace))
}

///|
fn ar7v_safeop_trace_evidence(
  trace : @trace.RunTraceArtifact,
) -> @verification_run.VerificationEvidenceArtifact raise @verification_run.VerificationRunError {
  @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="lockwire.trace",
    schema_id="lockwire.run-trace-artifact.v2",
    content_digest=trace.digest_hex(),
    canonical_bytes=trace.canonical_bytes(),
  )
}

///|
fn Ar7vSafeOpOperationPort::find(
  self : Ar7vSafeOpOperationPort,
  handle : @verification_run.VerificationBackendHandle,
  stage : @verification_run.VerificationRunStage,
) -> Ar7vSafeOpOperationState raise @verification_run.VerificationRunError {
  for state in self.states {
    if state.handle.identity() == handle.identity() {
      return state
    }
  }
  raise @verification_run.StageRejected(stage, "backend handle is unknown")
}

///|
fn Ar7vSafeOpOperationPort::remove(
  self : Ar7vSafeOpOperationPort,
  handle : @verification_run.VerificationBackendHandle,
) -> Unit {
  for index, state in self.states {
    if state.handle.identity() == handle.identity() {
      ignore(self.states.remove(index))
      return
    }
  }
}
