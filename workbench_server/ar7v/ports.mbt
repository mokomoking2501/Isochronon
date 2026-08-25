///|
pub struct Ar7vAdmissionClock {
  priv marker : Unit
}

///|
pub fn Ar7vAdmissionClock::new() -> Ar7vAdmissionClock {
  { marker: () }
}

///|
pub impl @verification_run.VerificationAdmissionClockPort for Ar7vAdmissionClock with fn now_ns(
  self,
) {
  let _ = self.marker
  @native.highres_micros() * 1000L
}

///|
pub struct Ar7vLeasePort {
  priv mutex_name : String
  priv leases : Array[
    (@verification_run.VerificationRunLease, @os_native.NativeNamedMutexLease),
  ]
}

///|
pub fn Ar7vLeasePort::new() -> Ar7vLeasePort {
  {
    mutex_name: "Local\\Isochronon.Lockwire.Npcap.82A62AE6-53AD-431E-8283-4E7F3F2CE4B3",
    leases: [],
  }
}

///|
pub impl @verification_run.VerificationLeasePort for Ar7vLeasePort with fn acquire(
  self,
  request,
) {
  let native_lease = @os_native.NativeNamedMutexLease::acquire(self.mutex_name) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.AdmissionStage,
        "named mutex: \{Repr(error)}",
      )
  }
  let lease = @verification_run.VerificationRunLease::new(
    self.mutex_name + "." + request.session_id(),
  )
  self.leases.push((lease, native_lease))
  lease
}

///|
pub impl @verification_run.VerificationLeasePort for Ar7vLeasePort with fn release(
  self,
  lease,
) {
  for index, pair in self.leases {
    if pair.0.identity() == lease.identity() {
      pair.1.release() catch {
        error =>
          raise @verification_run.StageRejected(
            @verification_run.CaptureFinalizeStage,
            "named mutex release: \{Repr(error)}",
          )
      }
      ignore(self.leases.remove(index))
      return
    }
  }
  raise @verification_run.StageRejected(
    @verification_run.CaptureFinalizeStage,
    "named mutex lease is unknown",
  )
}

///|
pub struct Ar7vEnvironmentPort {
  priv target : Ar7vTarget
}

///|
pub fn Ar7vEnvironmentPort::new(target : Ar7vTarget) -> Ar7vEnvironmentPort {
  { target, }
}

///|
pub impl @verification_run.VerificationEnvironmentPort for Ar7vEnvironmentPort with fn sample(
  self,
  _request,
  _lease,
) {
  ar7v_reobserve_fixed_environment(self.target.config(), self.target.facts())
  let reobserved_at_ns = @os_native.native_utc_now_ns() catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.EnvironmentSampleStage,
        "UTC clock: \{Repr(error)}",
      )
  }
  let bytes = ar7v_environment_bytes(
    self.target.facts(),
    self.target.composition(),
    self.target.dumpcap(),
    self.target.tshark(),
    self.target.verifier(),
    reobserved_at_ns~,
  )
  @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="lockwire.native.npcap.environment",
    schema_id="isochronon.ar7v.windows-npcap-environment.v1",
    content_digest=@contract.ar7v_raw_sha256_hex(bytes),
    canonical_bytes=bytes,
  )
}

///|
fn ar7v_reobserve_fixed_environment(
  config : @native.NativeLinkSessionConfig,
  facts : @native.NativeNpcapBindingFacts,
) -> Unit raise @verification_run.VerificationRunError {
  @native.native_npcap_reobserve_binding(config, facts) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.EnvironmentSampleStage,
        "interface re-observation: \{Repr(error)}",
      )
  }
  let loader = @native.NativeNpcapLoaderIdentity::new(
    wpcap_path=facts.wpcap_path,
    wpcap_sha256=facts.wpcap_sha256,
    packet_path=facts.packet_path,
    packet_sha256=facts.packet_sha256,
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.EnvironmentSampleStage,
        "Npcap loader declaration: \{Repr(error)}",
      )
  }
  let report = @native.native_npcap_resolved_interface_list_report(loader)
  if !report.passes_no_live_boundary() ||
    !report.interfaces.any(item => item.name == facts.npf_interface_name) {
    raise @verification_run.StageRejected(
      @verification_run.EnvironmentSampleStage,
      "resolved Npcap target disappeared before open",
    )
  }
}

///|
struct Ar7vOperationState {
  handle : @verification_run.VerificationBackendHandle
  session : @runtime.LinkSession
}

///|
pub struct Ar7vOperationPort {
  priv target : Ar7vTarget
  priv states : Array[Ar7vOperationState]
}

///|
pub fn Ar7vOperationPort::new(target : Ar7vTarget) -> Ar7vOperationPort {
  { target, states: [] }
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vOperationPort with fn open_backend(
  self,
  request,
  _lease,
) {
  if request.run_configuration_digest() !=
    self.target.run_configuration().digest().to_hex() ||
    request.resolved_backend_binding_digest() !=
    self.target.binding().digest().to_hex() {
    raise @verification_run.StageRejected(
      @verification_run.BackendOpenStage,
      "request does not pin concrete native configuration",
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
    "native.npcap." + request.session_id(),
  )
  self.states.push({ handle, session })
  handle
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vOperationPort with fn execute(
  self,
  request,
  consumed,
  handle,
) {
  let state = self.find(handle, @verification_run.ProviderOperationStage)
  if !ar7v_consumed_receipt_matches(request, consumed) {
    raise @verification_run.StageRejected(
      @verification_run.ProviderOperationStage,
      "consumed permit receipt mismatch",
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
  let link = @isochronon_provider.IdentityLinkPort::from_adapter(adapter)
  let result = @isochronon_provider.inspect_bus_identity(
    expected=self.target.composition().expected_topology(),
    context~,
    policy=self.target.composition().policy(),
    deadline=@clock.DomainInstant::new(
      domain=self.target.run_configuration().clock_domain(),
      ns=request.deadline_ns(),
    ),
    port=link,
  ) catch {
    error =>
      raise @verification_run.StageRejected(
        @verification_run.ProviderOperationStage,
        "MoonECAT: \{Repr(error)}",
      )
  }
  @verification_run.VerificationOperationStepResult::completed([
    @verification_run.VerificationEvidenceArtifact::from_content_address(
      owner=@isochronon_provider.isochronon_provider_package_id(),
      schema_id=result.schema_id(),
      content_digest=result.digest(),
      canonical_bytes=result.canonical_bytes(),
    ),
  ])
}

///|
fn ar7v_consumed_receipt_matches(
  request : @verification_run.VerificationRunRequest,
  consumed : @activation.ConsumedRunPermit,
) -> Bool {
  if consumed.purpose() != @isoassurance.VerificationRun ||
    !consumed.activated_pin().equals(request.runnable().activated().pin()) ||
    consumed.runnable_digest() != request.runnable().pin().digest_hex() ||
    consumed.backend_id() != request.backend_id() ||
    consumed.subject().operation_id() != Some(request.operation_id()) ||
    consumed.resolved_backend_binding_digest() !=
    request.resolved_backend_binding_digest() ||
    consumed.run_configuration_digest() != request.run_configuration_digest() ||
    consumed.target_identity() != request.target_identity() ||
    consumed.nonce() != request.session_id() {
    return false
  }
  let actual_effects = consumed.effects()
  let expected_effects = request.effects()
  if actual_effects.length() != expected_effects.length() {
    return false
  }
  for index, effect in actual_effects {
    if effect != expected_effects[index] {
      return false
    }
  }
  true
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vOperationPort with fn reach_terminal(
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
  @verification_run.VerificationOperationStepResult::completed([
    @verification_run.VerificationEvidenceArtifact::from_content_address(
      owner="lockwire.trace",
      schema_id="lockwire.run-trace-artifact.v2",
      content_digest=trace.digest_hex(),
      canonical_bytes=trace.canonical_bytes(),
    ),
  ])
}

///|
pub impl @verification_run.VerificationOperationPort for Ar7vOperationPort with fn abort_backend(
  self,
  handle,
) {
  let state = self.find(handle, @verification_run.BackendTerminalStage)
  let step = try {
    let trace = state.session.abort("verification-run-abort")
    @verification_run.VerificationOperationStepResult::completed([
      @verification_run.VerificationEvidenceArtifact::from_content_address(
        owner="lockwire.trace",
        schema_id="lockwire.run-trace-artifact.v2",
        content_digest=trace.digest_hex(),
        canonical_bytes=trace.canonical_bytes(),
      ),
    ])
  } catch {
    error =>
      @verification_run.VerificationOperationStepResult::failed(
        [],
        detail="abort: \{Repr(error)}",
      )
  }
  self.remove(handle)
  step
}

///|
fn Ar7vOperationPort::find(
  self : Ar7vOperationPort,
  handle : @verification_run.VerificationBackendHandle,
  stage : @verification_run.VerificationRunStage,
) -> Ar7vOperationState raise @verification_run.VerificationRunError {
  for state in self.states {
    if state.handle.identity() == handle.identity() {
      return state
    }
  }
  raise @verification_run.StageRejected(stage, "backend handle is unknown")
}

///|
fn Ar7vOperationPort::remove(
  self : Ar7vOperationPort,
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
fn parse_ar7v_mac(text : String) -> Bytes {
  let raw = @utf8.encode(text)
  Bytes::makei(6, index => {
    let offset = index * 3
    (ar7v_hex_digit(raw[offset]) * 16 + ar7v_hex_digit(raw[offset + 1])).to_byte()
  })
}

///|
fn ar7v_hex_digit(value : Byte) -> Int {
  if value >= b'0' && value <= b'9' {
    value.to_int() - b'0'.to_int()
  } else {
    value.to_int() - b'a'.to_int() + 10
  }
}
