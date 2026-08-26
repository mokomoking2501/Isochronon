///|
pub(all) suberror MoonEcatFullRunNativeError {
  InvalidMoonEcatFullRunNative(String)
} derive(Eq, Debug)

///|
priv struct MoonEcatFullRunNativeSessionPort {
  target : @fixed_target.FixedNpcapHostTarget
  expected_configuration_digest : String
}

///|
fn MoonEcatFullRunNativeSessionPort::new(
  target : @fixed_target.FixedNpcapHostTarget,
  configuration : @runtime.RunConfiguration,
) -> MoonEcatFullRunNativeSessionPort {
  { target, expected_configuration_digest: configuration.digest().to_hex() }
}

///|
impl @composition.MoonEcatFullRunSessionOpenPort for MoonEcatFullRunNativeSessionPort with fn reobserve(
  self,
  request,
  receipt,
  configuration,
) {
  if configuration.digest().to_hex() != self.expected_configuration_digest ||
    request.run_configuration_digest() != self.expected_configuration_digest ||
    request.target_identity() != @fixed_target.fixed_npcap_target_identity ||
    receipt.target_identity() != @fixed_target.fixed_npcap_target_identity ||
    receipt.preflight_digest() != self.target.preflight_digest() ||
    receipt.resolved_backend_binding_digest() !=
    self.target.binding().digest().to_hex() ||
    receipt.backend_catalog_digest() != self.target.catalog().digest().to_hex() {
    raise StageRejected(
      BackendOpenStage,
      "fixed target/configuration/guard receipt mismatch",
    )
  }
  self.target.reobserve() catch {
    error =>
      raise StageRejected(
        BackendOpenStage,
        "fixed target re-observation: \{Repr(error)}",
      )
  }
  let observed_at_ns = @native_process.host_process_now_ns()
  @verification_run.VerificationEvidenceArtifact::new(
    owner="mokomoking2501/workbench_server/moonecat_full_run_native",
    schema_id="isochronon.moonecat-full-run-target-reobservation.v1",
    canonical_bytes=moonecat_full_run_native_reobservation_bytes(
      self.target,
      configuration,
      receipt,
      observed_at_ns~,
    ),
  )
}

///|
impl @composition.MoonEcatFullRunSessionOpenPort for MoonEcatFullRunNativeSessionPort with fn open_session(
  self,
  configuration,
) {
  if configuration.digest().to_hex() != self.expected_configuration_digest ||
    configuration.backend_binding().digest().to_hex() !=
    self.target.binding().digest().to_hex() ||
    configuration.backend_catalog_digest().to_hex() !=
    self.target.catalog().digest().to_hex() {
    raise StageRejected(
      BackendOpenStage,
      "fixed target configuration changed before session open",
    )
  }
  let session = @runtime.LinkSession::prepare(
    configuration,
    self.target.catalog(),
  ) catch {
    error =>
      return @composition.MoonEcatFullRunSessionOpenResult::failed(
        [],
        detail="LinkSession prepare: \{Repr(error)}",
      )
  }
  session.open() catch {
    error => {
      let artifacts : Array[@verification_run.VerificationEvidenceArtifact] = []
      let cleanup = try {
        let trace = session.abort("guarded-native-open-failure")
        artifacts.push(
          @verification_run.VerificationEvidenceArtifact::from_content_address(
            owner="lockwire.trace",
            schema_id="lockwire.run-trace-artifact.v2",
            content_digest=trace.digest_hex(),
            canonical_bytes=trace.canonical_bytes(),
          ),
        )
        ""
      } catch {
        cleanup_error => " | abort: \{Repr(cleanup_error)}"
      }
      return @composition.MoonEcatFullRunSessionOpenResult::failed(
        artifacts,
        detail="LinkSession open: \{Repr(error)}" + cleanup,
      )
    }
  }
  @composition.MoonEcatFullRunSessionOpenResult::completed(session)
}

///|
priv struct MoonEcatFullRunNativeClock {
  marker : Unit
}

///|
impl @verification_run.VerificationAdmissionClockPort for MoonEcatFullRunNativeClock with fn now_ns(
  self,
) {
  let _ = self.marker
  @native_process.host_process_now_ns()
}

///|
priv struct MoonEcatFullRunNativeLeasePort {
  leases : Array[
    (@verification_run.VerificationRunLease, @os_native.NativeNamedMutexLease),
  ]
}

///|
fn MoonEcatFullRunNativeLeasePort::new() -> MoonEcatFullRunNativeLeasePort {
  { leases: [] }
}

///|
impl @verification_run.VerificationLeasePort for MoonEcatFullRunNativeLeasePort with fn acquire(
  self,
  request,
) {
  let mutex_name = "Local\\Isochronon.Lockwire.Npcap.82A62AE6-53AD-431E-8283-4E7F3F2CE4B3"
  let native_lease = @os_native.NativeNamedMutexLease::acquire(mutex_name) catch {
    error => raise StageRejected(AdmissionStage, "named mutex: \{Repr(error)}")
  }
  let lease = @verification_run.VerificationRunLease::new(
    mutex_name + "." + request.session_id(),
  )
  self.leases.push((lease, native_lease))
  lease
}

///|
impl @verification_run.VerificationLeasePort for MoonEcatFullRunNativeLeasePort with fn release(
  self,
  lease,
) {
  for index, pair in self.leases {
    if pair.0.identity() == lease.identity() {
      pair.1.release() catch {
        error =>
          raise StageRejected(
            CaptureFinalizeStage,
            "named mutex release: \{Repr(error)}",
          )
      }
      ignore(self.leases.remove(index))
      return
    }
  }
  raise StageRejected(CaptureFinalizeStage, "named mutex lease is unknown")
}

///|
priv struct MoonEcatFullRunNativeEnvironmentPort {
  preflight : @fixed_target.FixedNpcapPreflightArtifact
  configuration : @runtime.RunConfiguration
}

///|
impl @verification_run.VerificationEnvironmentPort for MoonEcatFullRunNativeEnvironmentPort with fn sample(
  self,
  request,
  _lease,
) {
  if request.run_configuration_digest() != self.configuration.digest().to_hex() ||
    request.session_id() != self.configuration.session_id() {
    raise StageRejected(
      EnvironmentSampleStage,
      "native environment request/configuration mismatch",
    )
  }
  @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/workbench_server/fixed_npcap_target",
    schema_id="isochronon.fixed-npcap-preflight.v1",
    content_digest=self.preflight.digest_hex(),
    canonical_bytes=self.preflight.canonical_bytes(),
  )
}

///|
priv struct MoonEcatFullRunV1C3Verifier {
  marker : Unit
}

///|
impl @verification_run.VerificationVerifierPort for MoonEcatFullRunV1C3Verifier with fn assess(
  self,
  request,
  bundle,
) {
  let _ = self.marker
  request
  .expected_scopes()
  .map(scope => {
    @isoassurance.AssuranceAssessment::new(
      status=Incomplete,
      scope~,
      policy=request.runnable().activated().plan().assurance_policy(),
      verifier_id=request.verifier_id(),
      assessed_at_ns=@native_process.host_process_now_ns(),
      artifact_digests=[bundle.digest_hex()],
      detail="V1C3 persists evidence but V1C4 independent verifier is not installed",
    ) catch {
      error => raise @verification_run.VerifierRejected("\{Repr(error)}")
    }
  })
}

///|
/// One pre-authorized native execution composition. Construction does not open
/// the NIC or start capture; `execute_once(true)` is the only effectful entry.
pub struct MoonEcatFullRunNativeExecution[O] {
  priv preflight : @fixed_target.FixedNpcapPreflightArtifact
  priv target : @fixed_target.FixedNpcapHostTarget
  priv composition : @composition.MoonEcatFullRunProjectComposition
  priv program : @composition.MoonEcatFullRunProgram
  priv configuration : @runtime.RunConfiguration
  priv manifest : @composition.MoonEcatFullRunSafetyManifest
  priv oracle : @profile_cia402.Cia402EffectOracleIdentity
  priv execute_guard : @composition.MoonEcatFullRunExecuteGuard
  priv oracle_port : O
  priv filesystem : @storage_native.NativeDirectoryStorageFileSystem
}

///|
pub fn[O] MoonEcatFullRunNativeExecution::new(
  preflight : @fixed_target.FixedNpcapPreflightArtifact,
  target : @fixed_target.FixedNpcapHostTarget,
  composition : @composition.MoonEcatFullRunProjectComposition,
  program : @composition.MoonEcatFullRunProgram,
  manifest~ : @composition.MoonEcatFullRunSafetyManifest,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  execute_guard~ : @composition.MoonEcatFullRunExecuteGuard,
  oracle_port~ : O,
  filesystem~ : @storage_native.NativeDirectoryStorageFileSystem,
) -> MoonEcatFullRunNativeExecution[O] raise MoonEcatFullRunNativeError {
  let configuration = target.run_configuration(session_id=program.session_id()) catch {
    error => raise InvalidMoonEcatFullRunNative("configuration: \{Repr(error)}")
  }
  if composition.selected_mode() != Native ||
    composition.target_identity() != @fixed_target.fixed_npcap_target_identity ||
    preflight.status() != FixedNpcapPreflightReady ||
    preflight.digest_hex() != target.preflight_digest() ||
    preflight.binding_digest() != Some(target.binding().digest().to_hex()) ||
    preflight.catalog_digest() != Some(target.catalog().digest().to_hex()) ||
    target.preflight_digest() != manifest.preflight_digest() ||
    target.binding().digest().to_hex() !=
    manifest.resolved_backend_binding_digest() ||
    target.catalog().digest().to_hex() != manifest.backend_catalog_digest() ||
    target.config().filter_expression !=
    composition.operation_contract().capture_filter().canonical_bpf() {
    raise InvalidMoonEcatFullRunNative(
      "native target/composition/manifest/configuration mismatch",
    )
  }
  {
    preflight,
    target,
    composition,
    program,
    configuration,
    manifest,
    oracle,
    execute_guard,
    oracle_port,
    filesystem,
  }
}

///|
pub fn[O : @profile_cia402.Cia402SafeOutputEffectOraclePort] MoonEcatFullRunNativeExecution::execute_once(
  self : MoonEcatFullRunNativeExecution[O],
  explicit_execute_once~ : Bool,
) -> @verification_run.VerificationRunResult raise MoonEcatFullRunNativeError {
  if !explicit_execute_once {
    raise InvalidMoonEcatFullRunNative(
      "explicit execute-once is required before capture or NIC open",
    )
  }
  let now_ns = @native_process.host_process_now_ns()
  let deadline_ns = moonecat_full_run_native_deadline(
    now_ns,
    self.manifest.expires_at_ns(),
    self.composition
    .runnable()
    .activated()
    .plan()
    .resolved_budget()
    .max_duration_ns(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("deadline: \{Repr(error)}")
  }
  guard self.composition.runnable().activated().inspection().resolved_links()
    is [resolved] else {
    raise InvalidMoonEcatFullRunNative("native execution lost resolved backend")
  }
  let effects = self.composition.operation_effects()
  let permit = @activation.RunPermit::new(
    purpose=VerificationRun,
    activated_pin=self.composition.runnable().activated().pin(),
    runnable_digest=self.composition.runnable().pin().digest_hex(),
    backend_id=resolved.backend_id(),
    subject=@activation.RunPermitSubject::provider_operation(
      self.composition.operation_contract().operation_id(),
    ),
    resolved_backend_binding_digest=self.configuration
      .backend_binding()
      .digest()
      .to_hex(),
    run_configuration_digest=self.configuration.digest().to_hex(),
    target_identity=self.composition.target_identity(),
    effects~,
    expires_at_ns=deadline_ns,
    nonce=self.program.session_id(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("permit: \{Repr(error)}")
  }
  let permit_digest = permit.digest_hex()
  let request = @verification_run.VerificationRunRequest::new(
    session_id=self.program.session_id(),
    runnable=self.composition.runnable(),
    permit~,
    operation_id=self.composition.operation_contract().operation_id(),
    backend_id=resolved.backend_id(),
    resolved_backend_binding_digest=self.configuration
      .backend_binding()
      .digest()
      .to_hex(),
    run_configuration_digest=self.configuration.digest().to_hex(),
    target_identity=self.composition.target_identity(),
    verifier_id=self.composition.verifier_id(),
    expected_scopes=self.composition
      .live_assurance_plan()
      .assurance_scopes(self.composition.runnable().pin().digest_hex()),
    effects~,
    now_ns~,
    deadline_ns~,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("request: \{Repr(error)}")
  }
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      plan_digest,
      provider_session_digest,
      actual_effects,
    ) => {
      if plan_digest != self.composition.network_plan().digest() ||
        provider_session_digest.length() != 64 ||
        actual_effects != self.composition.operation_contract().effects() {
        raise InvalidProviderOutputAuthority(
          "native full-run output authority binding changed",
        )
      }
      permit_digest
    },
  )
  let operation = @composition.MoonEcatFullRunGuardedOperationPort::new(
    self.composition,
    self.program,
    self.configuration,
    manifest=self.manifest,
    oracle=self.oracle,
    execute_guard=self.execute_guard,
    explicit_execute_once=true,
    session_port=MoonEcatFullRunNativeSessionPort::new(
      self.target,
      self.configuration,
    ),
    oracle_port=self.oracle_port,
    authority~,
    now_ns=@native_process.host_process_now_ns,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("guarded operation: \{Repr(error)}")
  }
  let capture_policy = @pcapng.PcapngCapturePolicy::verification_target(
    self.target.facts().npf_interface_name,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("capture policy: \{Repr(error)}")
  }
  let capture_plan = @pcapng.DumpcapCapturePlan::new(
    tool=self.target.dumpcap(),
    policy=capture_policy,
    capture_filter=self.composition.operation_contract().capture_filter(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("capture plan: \{Repr(error)}")
  }
  let capture_port = @verification_run.DumpcapVerificationCapturePort::new(
    process_port=@native_process.NativeHostProcessPort::new(),
    plan=capture_plan,
    clock_domain=self.configuration.clock_domain(),
    now_ns=@native_process.host_process_now_ns,
    pause_one_millisecond=@native_process.host_process_pause_one_millisecond,
  )
  let persistence = @verification_run.FileVerificationPersistence::new(
    @storage.FileStorage::new(self.filesystem),
  )
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=MoonEcatFullRunNativeClock::{ marker: () },
    lease_port=MoonEcatFullRunNativeLeasePort::new(),
    capture_port~,
    environment_port=MoonEcatFullRunNativeEnvironmentPort::{
      preflight: self.preflight,
      configuration: self.configuration,
    },
    operation_port=operation,
    persistence_port=persistence,
    verifier_port=MoonEcatFullRunV1C3Verifier::{ marker: () },
    claim_issuer=@verification_run.NoVerificationClaimIssuer::new(),
  )
  @verification_run.execute_verification_from_cli(entry, request) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("VerificationRun: \{Repr(error)}")
  }
}

///|
fn moonecat_full_run_native_deadline(
  now_ns : Int64,
  manifest_expires_at_ns : Int64,
  max_duration_ns : Int64,
) -> Int64 raise MoonEcatFullRunNativeError {
  if now_ns < 0L ||
    max_duration_ns <= 0L ||
    now_ns > 9_223_372_036_854_775_807L - max_duration_ns {
    raise InvalidMoonEcatFullRunNative("native deadline inputs are invalid")
  }
  let budget_deadline = now_ns + max_duration_ns
  let deadline = if budget_deadline < manifest_expires_at_ns {
    budget_deadline
  } else {
    manifest_expires_at_ns
  }
  if deadline <= now_ns {
    raise InvalidMoonEcatFullRunNative(
      "safety manifest expired before native execution",
    )
  }
  deadline
}

///|
fn moonecat_full_run_native_reobservation_bytes(
  target : @fixed_target.FixedNpcapHostTarget,
  configuration : @runtime.RunConfiguration,
  receipt : @composition.MoonEcatFullRunExecuteReceipt,
  observed_at_ns~ : Int64,
) -> Bytes {
  let facts = target.facts()
  moonecat_full_run_native_fields([
    "isochronon.moonecat-full-run-target-reobservation.v1",
    @fixed_target.fixed_npcap_target_identity,
    target.preflight_digest(),
    configuration.digest().to_hex(),
    configuration.backend_binding().digest().to_hex(),
    configuration.backend_catalog_digest().to_hex(),
    receipt.digest_hex(),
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
    observed_at_ns.to_string(),
  ])
}

///|
fn moonecat_full_run_native_fields(fields : Array[String]) -> Bytes {
  let builder = StringBuilder()
  for field in fields {
    builder.write_string(@utf8.encode(field).length().to_string())
    builder.write_char(':')
    builder.write_string(field)
  }
  @utf8.encode(builder.to_string())
}
