///|
fn moonecat_full_run_verifier_assess(
  storage : @storage.FileStorage[
    @storage_native.NativeDirectoryStorageFileSystem,
  ],
  bundle : @verification_run.VerificationRunBundleView,
  bundle_digest : String,
  expected_verifier_sha256 : String,
  assessed_at_ns : Int64,
) -> String raise @verification_run.VerificationRunError {
  if assessed_at_ns < 1_577_836_800_000_000_000L {
    raise @verification_run.VerifierRejected(
      "full-run assessment time is not UTC",
    )
  }
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run composition: \{Repr(error)}",
      )
  }
  if bundle.verifier_id() != composition.verifier_id() ||
    bundle.runnable_digest() != composition.runnable().pin().digest_hex() ||
    bundle.operation_id() != composition.operation_contract().operation_id() {
    raise @verification_run.VerifierRejected(
      "full-run bundle composition identity mismatch",
    )
  }
  let expected_scopes = composition
    .live_assurance_plan()
    .assurance_scopes(bundle.runnable_digest()) catch {
      error =>
        raise @verification_run.VerifierRejected(
          "full-run assurance scopes: \{Repr(error)}",
        )
    }
  let scopes = bundle.scopes()
  if !full_run_scopes_exact(scopes, expected_scopes) ||
    bundle.assurance_policy() != composition.assurance_policy().reference() {
    raise @verification_run.VerifierRejected(
      "full-run bundle atomic scope set mismatch",
    )
  }
  let evidence = bundle.evidence()
  if evidence.length() < 13 || evidence.length() > 14 {
    raise @verification_run.VerifierRejected(
      "full-run bundle evidence set is not exact",
    )
  }
  let preflight_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/fixed_npcap_target", "isochronon.fixed-npcap-preflight.v1",
  )
  let deployment_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/composition", "isochronon.moonecat-full-run-verifier-deployment.v1",
  )
  let program_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/composition", "isochronon.moonecat-full-run-program.v2",
  )
  let oracle_identity_ref = exact_evidence(
    evidence, "mokomoking2501/profile_cia402", "isochronon.cia402-effect-oracle-identity.v1",
  )
  let expectation_ref = exact_evidence(
    evidence, "mokomoking2501/profile_cia402", "isochronon.cia402-safe-output-effect-expectation.v1",
  )
  let manifest_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/composition", "isochronon.moonecat-full-run-safety-manifest.v1",
  )
  let receipt_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/composition", "isochronon.moonecat-full-run-execute-receipt.v1",
  )
  let reobservation_ref = exact_evidence(
    evidence, "mokomoking2501/workbench_server/moonecat_full_run_native", "isochronon.moonecat-full-run-target-reobservation.v1",
  )
  let provider_ref = exact_evidence(
    evidence,
    @moonecat.isochronon_provider_package_id(),
    "moonecat.provider-main-device-evidence.v1",
  )
  let trace_ref = exact_evidence(
    evidence, "lockwire.trace", "lockwire.run-trace-artifact.v2",
  )
  let capture_ref = exact_evidence(
    evidence, "lockwire.capture.pcapng", "lockwire.pcapng-capture.v1",
  )
  let oracle_request_ref = exact_evidence(
    evidence, "mokomoking2501/profile_cia402", "isochronon.cia402-effect-oracle-request.v1",
  )
  let oracle_observation_ref = exact_evidence(
    evidence, "mokomoking2501/profile_cia402", "isochronon.cia402-effect-oracle-observation.v1",
  )
  let fixed_refs = [
    preflight_ref, deployment_ref, program_ref, oracle_identity_ref, expectation_ref,
    manifest_ref, receipt_ref, reobservation_ref, provider_ref, trace_ref, capture_ref,
    oracle_request_ref, oracle_observation_ref,
  ]
  if !full_run_fixed_evidence_identity_shape(
      evidence.map(full_run_evidence_identity_key),
      fixed_refs.map(full_run_evidence_identity_key),
    ) {
    raise @verification_run.VerifierRejected(
      "full-run fixed evidence identity closure mismatch",
    )
  }
  let external = evidence.filter(reference => {
    !fixed_refs.any(fixed => full_run_same_evidence_reference(fixed, reference))
  })
  if external.length() > 1 {
    raise @verification_run.VerifierRejected(
      "full-run external oracle evidence is ambiguous",
    )
  }
  let preflight_bytes = full_run_load_evidence(storage, preflight_ref)
  let preflight = @fixed_target.FixedNpcapPreflightArtifact::from_canonical_bytes(
    preflight_bytes,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run preflight: \{Repr(error)}",
      )
  }
  if preflight.digest_hex() != preflight_ref.digest_hex() ||
    preflight.status() != @fixed_target.FixedNpcapPreflightReady ||
    !preflight.passes_no_open_boundary() {
    raise @verification_run.VerifierRejected(
      "full-run preflight is not Ready and exact",
    )
  }
  let target = preflight.ready_target() catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run target reopen: \{Repr(error)}",
      )
  }
  let program = full_run_reopen_program(
    full_run_load_evidence(storage, program_ref),
    program_ref.digest_hex(),
    composition,
    bundle.session_id(),
  )
  let configuration = target.run_configuration(session_id=program.session_id()) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run configuration reopen: \{Repr(error)}",
      )
  }
  let deployment = @composition.MoonEcatFullRunVerifierDeployment::from_canonical_bytes(
    full_run_load_evidence(storage, deployment_ref),
    expected_digest=deployment_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run verifier deployment: \{Repr(error)}",
      )
  }
  let pinned_public_key = @contract.ar7v_public_key_from_hex(
    @contract.ar7v_verifier_public_key_hex,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run public key pin: \{Repr(error)}",
      )
  }
  if !full_run_deployment_pins_match(
      deployment,
      expected_verifier_sha256,
      bundle.verifier_id(),
      target.tshark().digest_hex(),
      pinned_public_key,
    ) {
    raise @verification_run.VerifierRejected(
      "full-run verifier executable or tshark pin mismatch",
    )
  }
  let oracle = @profile_cia402.Cia402EffectOracleIdentity::from_canonical_bytes(
    full_run_load_evidence(storage, oracle_identity_ref),
    expected_digest=oracle_identity_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run oracle identity: \{Repr(error)}",
      )
  }
  let expectation = @profile_cia402.Cia402SafeOutputEffectExpectation::from_canonical_bytes(
    full_run_load_evidence(storage, expectation_ref),
    oracle~,
    expected_digest=expectation_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run effect expectation: \{Repr(error)}",
      )
  }
  let manifest = @composition.MoonEcatFullRunSafetyManifest::from_canonical_bytes(
    full_run_load_evidence(storage, manifest_ref),
    composition,
    program,
    preflight,
    target,
    expectation~,
    oracle~,
    expected_digest=manifest_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run safety manifest: \{Repr(error)}",
      )
  }
  let receipt = @composition.MoonEcatFullRunExecuteReceipt::from_canonical_bytes(
    full_run_load_evidence(storage, receipt_ref),
    expected_digest=receipt_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run execute receipt: \{Repr(error)}",
      )
  }
  if receipt.manifest_digest() != manifest.digest_hex() ||
    receipt.composition_digest() != composition.digest_hex() ||
    receipt.program_digest() != program.digest_hex() ||
    receipt.session_id() != bundle.session_id() ||
    receipt.target_identity() != bundle.target_identity() ||
    receipt.preflight_digest() != preflight.digest_hex() ||
    receipt.oracle_identity_digest() != oracle.digest_hex() ||
    receipt.resolved_backend_binding_digest() !=
    configuration.backend_binding().digest().to_hex() ||
    receipt.backend_catalog_digest() !=
    configuration.backend_catalog_digest().to_hex() {
    raise @verification_run.VerifierRejected(
      "full-run receipt authority graph mismatch",
    )
  }
  let reobservation = @full_run_artifact.MoonEcatFullRunNativeReobservation::from_canonical_bytes(
    full_run_load_evidence(storage, reobservation_ref),
    target,
    configuration,
    receipt,
    expected_digest=reobservation_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run target re-observation: \{Repr(error)}",
      )
  }
  if reobservation.observed_at_ns() < receipt.consumed_at_ns() {
    raise @verification_run.VerifierRejected(
      "full-run target re-observation predates guard consumption",
    )
  }
  let provider = @moonecat.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    full_run_load_evidence(storage, provider_ref),
    expected_digest=provider_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run provider artifact: \{Repr(error)}",
      )
  }
  let trace = @trace.RunTraceArtifact::from_canonical_bytes(
    full_run_load_evidence(storage, trace_ref),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run trace artifact: \{Repr(error)}",
      )
  }
  if trace.digest_hex() != trace_ref.digest_hex() ||
    trace.terminal().kind() != @trace.Committed ||
    trace.terminal().loss_count() != 0 {
    raise @verification_run.VerifierRejected(
      "full-run trace is not committed and lossless",
    )
  }
  guard preflight.observation() is Some(interface_observation) else {
    raise @verification_run.VerifierRejected(
      "full-run preflight lost its interface observation",
    )
  }
  let capture_policy = @pcapng.PcapngCapturePolicy::verification_target(
    interface_observation.npf_interface_name(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run capture policy: \{Repr(error)}",
      )
  }
  let capture = @pcapng.parse_pcapng_capture(
    full_run_load_evidence(storage, capture_ref),
    capture_policy,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run capture artifact: \{Repr(error)}",
      )
  }
  if capture.digest_hex() != capture_ref.digest_hex() ||
    !capture.all_bytes_consumed() ||
    capture.packet_count() <= 0 {
    raise @verification_run.VerifierRejected(
      "full-run capture digest or completeness mismatch",
    )
  }
  let mapping = @pcapng.derive_exact_capture_trace_mapping(trace, capture)
  let correlation = @pcapng.correlate_capture_trace(trace, capture, mapping)
  if !correlation.passes() {
    raise @verification_run.VerifierRejected(
      "full-run trace/capture correlation is incomplete",
    )
  }
  let tshark_stdout = run_tshark(
    capture.raw_bytes(),
    capture_policy,
    @composition.moonecat_full_run_tshark_fields(),
  )
  let projection = full_run_verify_tshark_projection(capture, tshark_stdout)
  let oracle_request = @profile_cia402.Cia402SafeOutputEffectOracleRequest::from_canonical_bytes(
    full_run_load_evidence(storage, oracle_request_ref),
    expectation~,
    expected_digest=oracle_request_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run oracle request: \{Repr(error)}",
      )
  }
  let oracle_observation = @profile_cia402.Cia402SafeOutputEffectObservation::from_canonical_bytes(
    full_run_load_evidence(storage, oracle_observation_ref),
    request=oracle_request,
    oracle~,
    expected_digest=oracle_observation_ref.digest_hex(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run oracle observation: \{Repr(error)}",
      )
  }
  let external_evidence = match
    (oracle_observation.evidence_digest(), external) {
    (None, []) => None
    (Some(expected), [external_ref]) => {
      if external_ref.digest_hex() != expected {
        raise @verification_run.VerifierRejected(
          "full-run oracle observation references different external evidence",
        )
      }
      Some(
        @profile_cia402.Cia402EffectOracleEvidence::from_canonical_bytes(
          owner=external_ref.owner(),
          schema_id=external_ref.schema_id(),
          canonical_bytes=full_run_load_evidence(storage, external_ref),
          expected_digest=external_ref.digest_hex(),
        ) catch {
          error =>
            raise @verification_run.VerifierRejected(
              "full-run external oracle evidence: \{Repr(error)}",
            )
        },
      )
    }
    _ =>
      raise @verification_run.VerifierRejected(
        "full-run oracle observation/evidence shape is incomplete",
      )
  }
  let oracle_result = @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation=oracle_observation,
    evidence=external_evidence,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run oracle result join: \{Repr(error)}",
      )
  }
  if oracle_request.session_id() != bundle.session_id() ||
    oracle_request.runnable_digest() != bundle.runnable_digest() ||
    oracle_request.program_digest() != program.digest_hex() ||
    oracle_request.safety_manifest_digest() != manifest.digest_hex() {
    raise @verification_run.VerifierRejected(
      "full-run oracle graph does not belong to this bundle",
    )
  }
  if provider.configuration_digest() != configuration.digest().to_hex() ||
    provider.backend_id() != "native.npcap" ||
    provider.plan_digest() != composition.network_plan().digest() ||
    provider.authority_receipt_digest() != Some(bundle.permit_digest()) {
    raise @verification_run.VerifierRejected(
      "full-run provider provenance does not match the request",
    )
  }
  let artifacts = [bundle_digest]
  for reference in evidence {
    artifacts.push(reference.digest_hex())
  }
  let common = full_run_provider_common_passes(provider, composition) &&
    full_run_provider_wire_join(provider, composition, projection)
  let link_detail = "trace/pcap/tshark agree; mapping=" +
    correlation.mapping_digest_hex() +
    "; packets=" +
    capture.packet_count().to_string() +
    "; datagrams=" +
    projection.datagram_count.to_string() +
    "; logical=" +
    projection.logical_datagram_count.to_string() +
    "; coe=" +
    projection.coe_message_count.to_string() +
    "; al-op=" +
    projection.al_op_observation_count.to_string()
  let assessments = scopes.map(scope => {
    let (status, detail) = full_run_scope_disposition(
      scope.operation(),
      provider,
      composition,
      manifest,
      oracle_result,
      oracle_request,
      oracle,
      common~,
      link_detail~,
      projection~,
    )
    @isoassurance.AssuranceAssessment::new(
      status~,
      scope~,
      policy=bundle.assurance_policy(),
      verifier_id=bundle.verifier_id(),
      assessed_at_ns~,
      artifact_digests=artifacts,
      detail~,
    ) catch {
      error =>
        raise @verification_run.VerifierRejected(
          "full-run assessment: \{Repr(error)}",
        )
    }
  })
  @contract.ar7v_assess_response_text(assessments)
}

///|
fn full_run_load_evidence(
  storage : @storage.FileStorage[
    @storage_native.NativeDirectoryStorageFileSystem,
  ],
  reference : @verification_run.VerificationEvidenceReference,
) -> Bytes raise @verification_run.VerificationRunError {
  load_node(storage, reference.digest_hex(), @storage.EvidenceBlobNode).canonical_payload()
}

///|
fn full_run_reopen_program(
  canonical_bytes : Bytes,
  expected_digest : String,
  composition : @composition.MoonEcatFullRunProjectComposition,
  expected_session_id : String,
) -> @composition.MoonEcatFullRunProgram raise @verification_run.VerificationRunError {
  let program = @composition.MoonEcatFullRunProgram::from_canonical_bytes(
    canonical_bytes,
    composition,
    expected_digest~,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run program reopen: \{Repr(error)}",
      )
  }
  if program.session_id() != expected_session_id {
    raise @verification_run.VerifierRejected(
      "full-run program session identity mismatch",
    )
  }
  program
}

///|
fn full_run_provider_common_passes(
  provider : @moonecat.ProviderMainDeviceEvidenceArtifact,
  composition : @composition.MoonEcatFullRunProjectComposition,
) -> Bool {
  provider.disposition() == "completed" &&
  provider.terminal_reason() == "requested" &&
  provider.cleanup_complete() &&
  provider.final_state() == Some("INIT") &&
  provider.failure_digest() is None &&
  provider.caller_must_finish_link_session() &&
  provider.fresh_reconnect_required() &&
  provider.cycles().length() ==
  @composition.moonecat_full_run_verification_cycle_count &&
  provider.attempted_wire_transactions() > 0 &&
  provider.plan_digest() == composition.network_plan().digest()
}

///|
fn full_run_scope_disposition(
  operation : String,
  provider : @moonecat.ProviderMainDeviceEvidenceArtifact,
  composition : @composition.MoonEcatFullRunProjectComposition,
  manifest : @composition.MoonEcatFullRunSafetyManifest,
  oracle_result : @profile_cia402.Cia402SafeOutputEffectOracleResult,
  oracle_request : @profile_cia402.Cia402SafeOutputEffectOracleRequest,
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
  common~ : Bool,
  link_detail~ : String,
  projection~ : FullRunTsharkProjection,
) -> (@isoassurance.AssuranceAssessmentStatus, String) {
  match operation {
    "lockwire.windows-npcap.link-io" => (@isoassurance.Passed, link_detail)
    "moonecat.esm-op" => {
      let passed = common &&
        projection.al_op_observation_count > 0 &&
        provider
        .terminal_events()
        .any(event => event.phase() == "enter-operational")
      full_run_protocol_status(
        passed, "provider terminal contains completed OP entry and cleanup", "provider terminal does not prove completed OP entry",
      )
    }
    "moonecat.cyclic-rxpdo" => {
      let expected = full_run_scope_expected_octets(operation, composition)
      let passed = common &&
        projection.logical_datagram_count > 0 &&
        expected > 0 &&
        provider
        .cycles()
        .all(cycle => {
          cycle.output_octets() == expected &&
          cycle.output_digest() == manifest.safe_output_digest() &&
          cycle.copied_for_generation() is Some(_)
        })
      full_run_protocol_status(
        passed, "provider cycles contain only the manifest-pinned controller-to-device RxPDO image",
        "provider cycles do not preserve the manifest RxPDO output image",
      )
    }
    "moonecat.cyclic-txpdo" => {
      let expected = full_run_scope_expected_octets(operation, composition)
      let passed = common &&
        projection.logical_datagram_count > 0 &&
        expected > 0 &&
        provider.cycles().all(cycle => cycle.input_octets() == expected)
      full_run_protocol_status(
        passed, "provider cycles contain the exact bounded device-to-controller TxPDO image",
        "provider cycles do not contain the exact TxPDO input image",
      )
    }
    "moonecat.cyclic-wkc" => {
      let passed = common &&
        projection.datagram_count > 0 &&
        provider
        .cycles()
        .all(cycle => {
          !cycle.datagrams().is_empty() &&
          cycle
          .datagrams()
          .all(value => {
            value.expected_wkc() > 0U &&
            value.actual_wkc() == value.expected_wkc()
          })
        })
      full_run_protocol_status(
        passed, "every cyclic datagram has exact nonzero WKC", "one or more cyclic datagrams have missing or mismatched WKC",
      )
    }
    "moonecat.base-coe" => {
      let passed = common &&
        projection.coe_message_count > 0 &&
        full_run_base_coe_provider_passes(provider, composition) &&
        provider
        .terminal_events()
        .any(event => event.phase() == "mailbox-service")
      full_run_protocol_status(
        passed, "provider owner records completed Base CoE mailbox service", "provider owner does not contain completed Base CoE evidence",
      )
    }
    "cia402.safe-output-effect" =>
      if oracle_result.physical_effect_pass_eligible(oracle_request, oracle) {
        (
          @isoassurance.Passed,
          "profile-owned external oracle confirms the manifest safe-output effect",
        )
      } else if oracle_result.observation().status() ==
        @profile_cia402.EffectContradicted {
        (
          @isoassurance.Failed,
          "profile-owned external oracle contradicts the expected safe-output effect",
        )
      } else {
        (
          @isoassurance.Incomplete,
          "profile-owned eligible physical-effect observation is absent",
        )
      }
    "moonecat.dc-register-configuration" | "moonecat.dc-register-lock" =>
      (
        @isoassurance.Incomplete,
        "distributed-clock scope is explicitly deferred to the V2 evidence track",
      )
    _ =>
      (
        @isoassurance.Incomplete,
        "scope is outside the fixed full-run verifier policy",
      )
  }
}

///|
fn full_run_deployment_pins_match(
  deployment : @composition.MoonEcatFullRunVerifierDeployment,
  expected_verifier_sha256 : String,
  expected_verifier_id : String,
  expected_tshark_digest : String,
  expected_public_key : Bytes,
) -> Bool {
  deployment.tool().sha256() == expected_verifier_sha256 &&
  deployment.verifier_id() == expected_verifier_id &&
  deployment.tshark().digest_hex() == expected_tshark_digest &&
  deployment.public_key() == expected_public_key
}

///|
fn full_run_base_coe_provider_passes(
  provider : @moonecat.ProviderMainDeviceEvidenceArtifact,
  composition : @composition.MoonEcatFullRunProjectComposition,
) -> Bool {
  composition
  .base_coe_probe()
  .matches_success_artifact(
    provider,
    expected_plan_digest=composition.network_plan().digest(),
  )
}

///|
fn full_run_scopes_exact(
  actual : Array[@isoassurance.AssuranceScope],
  expected : Array[@isoassurance.AssuranceScope],
) -> Bool {
  actual.length() == 9 &&
  expected.length() == 9 &&
  actual.all(scope => expected.contains(scope)) &&
  expected.all(scope => actual.contains(scope))
}

///|
fn full_run_scope_expected_octets(
  operation : String,
  composition : @composition.MoonEcatFullRunProjectComposition,
) -> Int {
  match operation {
    // EtherCAT names PDOs from the device perspective.
    "moonecat.cyclic-rxpdo" =>
      composition.network_plan().resource().output_octets()
    "moonecat.cyclic-txpdo" =>
      composition.network_plan().resource().input_octets()
    _ => 0
  }
}

///|
fn full_run_protocol_status(
  passed : Bool,
  passed_detail : String,
  failed_detail : String,
) -> (@isoassurance.AssuranceAssessmentStatus, String) {
  if passed {
    (@isoassurance.Passed, passed_detail)
  } else {
    (@isoassurance.Failed, failed_detail)
  }
}

///|
priv struct FullRunTsharkProjection {
  datagram_count : Int
  logical_datagram_count : Int
  coe_message_count : Int
  al_op_observation_count : Int
  pdus : Array[FullRunPduProjection]
}

///|
priv struct FullRunPduProjection {
  command : @datalink.EcCommand
  index : Int
  wkc : UInt
  data : Bytes
}

///|
fn full_run_verify_tshark_projection(
  capture : @pcapng.PcapngCaptureArtifact,
  stdout : Bytes,
) -> FullRunTsharkProjection raise @verification_run.VerificationRunError {
  if stdout.is_empty() || stdout.length() > 1024 * 1024 {
    raise @verification_run.VerifierRejected("full-run tshark output bound")
  }
  let lines = full_run_tshark_lines(stdout)
  if lines.length() != capture.packet_count() {
    raise @verification_run.VerifierRejected(
      "full-run tshark did not consume every capture packet",
    )
  }
  let mut datagrams = 0
  let mut logical_datagrams = 0
  let mut coe_messages = 0
  let mut al_op_observations = 0
  let pdus : Array[FullRunPduProjection] = []
  for index, line in lines {
    let fields = line.split("\t").to_array()
    guard capture.packet_at(index) is Some(packet) else {
      raise @verification_run.VerifierRejected(
        "full-run capture packet index disappeared",
      )
    }
    if fields.length() !=
      @composition.moonecat_full_run_tshark_fields().length() ||
      !full_run_exact_decimal(fields[0], index + 1) ||
      !full_run_exact_decimal(fields[1], packet.interface_id()) ||
      !full_run_exact_decimal(fields[2], packet.captured_length()) ||
      !full_run_exact_decimal(fields[3], packet.original_length()) ||
      fields[4].is_empty() {
      raise @verification_run.VerifierRejected(
        "full-run tshark packet metadata mismatch",
      )
    }
    let frame = @datalink.EcFrame::decode(packet.frame()) catch {
      error =>
        raise @verification_run.VerifierRejected(
          "full-run EtherCAT frame decode: \{Repr(error)}",
        )
    }
    let commands = full_run_projection_values(fields[8])
    let indices = full_run_projection_values(fields[9])
    let lengths = full_run_projection_values(fields[13])
    let wkcs = full_run_projection_values(fields[15])
    let mailbox_types = full_run_projection_values(fields[16])
    let coe_types = full_run_projection_values(fields[17])
    let al_statuses = full_run_projection_values(fields[20])
    if frame.pdus.is_empty() ||
      fields[5].to_owned() != full_run_mac(frame.dst_mac) ||
      fields[6].to_owned() != full_run_mac(frame.src_mac) ||
      fields[7].to_owned() != "0x88a4" ||
      commands.length() != frame.pdus.length() ||
      indices.length() != frame.pdus.length() ||
      lengths.length() != frame.pdus.length() ||
      wkcs.length() != frame.pdus.length() {
      raise @verification_run.VerifierRejected(
        "full-run tshark EtherCAT projection shape mismatch",
      )
    }
    for ordinal, pdu in frame.pdus {
      if commands[ordinal] != "0x" + pdu.header.command.to_byte().to_hex() ||
        indices[ordinal] != "0x" + pdu.header.index.to_hex() ||
        !full_run_exact_decimal(lengths[ordinal][:], pdu.data.length()) ||
        !full_run_exact_decimal(wkcs[ordinal][:], pdu.wkc.reinterpret_as_int()) {
        raise @verification_run.VerifierRejected(
          "full-run tshark datagram projection mismatch",
        )
      }
      datagrams = datagrams + 1
      pdus.push({
        command: pdu.header.command,
        index: pdu.header.index.to_int(),
        wkc: pdu.wkc,
        data: Bytes::from_array(pdu.data.to_array()),
      })
      if ["0x0a", "0x0b", "0x0c"].contains(commands[ordinal]) {
        logical_datagrams = logical_datagrams + 1
      }
    }
    if mailbox_types.any(value => {
        value == "3" || value == "0x3" || value == "0x0003"
      }) &&
      !coe_types.is_empty() {
      coe_messages = coe_messages + 1
    }
    if al_statuses.any(value => {
        value == "8" || value == "0x8" || value == "0x0008"
      }) {
      al_op_observations = al_op_observations + 1
    }
  }
  {
    datagram_count: datagrams,
    logical_datagram_count: logical_datagrams,
    coe_message_count: coe_messages,
    al_op_observation_count: al_op_observations,
    pdus,
  }
}

///|
fn full_run_provider_wire_join(
  provider : @moonecat.ProviderMainDeviceEvidenceArtifact,
  composition : @composition.MoonEcatFullRunProjectComposition,
  projection : FullRunTsharkProjection,
) -> Bool {
  let used = FixedArray::make(projection.pdus.length(), false)
  let mut matched_count = 0
  for cycle in provider.cycles() {
    if cycle.datagrams().is_empty() {
      return false
    }
    for fact in cycle.datagrams() {
      guard full_run_cyclic_command(
          composition,
          fact.frame_ordinal(),
          fact.command_ordinal(),
        )
        is Some(command) else {
        return false
      }
      guard command.command().expected_wkc() is Some(expected_wkc) else {
        return false
      }
      if expected_wkc != fact.expected_wkc() {
        return false
      }
      guard full_run_cycle_wire_payload(cycle, command) is Some(expected_data) else {
        return false
      }
      let mut matched = false
      for index, pdu in projection.pdus {
        if !used[index] &&
          pdu.command == command.command().command() &&
          pdu.index == fact.index() &&
          pdu.wkc == fact.actual_wkc() &&
          pdu.data == expected_data {
          used[index] = true
          matched = true
          matched_count = matched_count + 1
          break
        }
      }
      if !matched {
        return false
      }
    }
  }
  matched_count > 0
}

///|
fn full_run_same_evidence_reference(
  left : @verification_run.VerificationEvidenceReference,
  right : @verification_run.VerificationEvidenceReference,
) -> Bool {
  left.owner() == right.owner() &&
  left.schema_id() == right.schema_id() &&
  left.digest_hex() == right.digest_hex()
}

///|
fn full_run_evidence_identity_key(
  reference : @verification_run.VerificationEvidenceReference,
) -> String {
  reference.owner() + "\u{1f}" + reference.schema_id()
}

///|
fn full_run_fixed_evidence_identity_shape(
  actual : Array[String],
  fixed : Array[String],
) -> Bool {
  (actual.length() == fixed.length() || actual.length() == fixed.length() + 1) &&
  fixed.all(identity => actual.filter(value => value == identity).length() == 1) &&
  actual.filter(identity => !fixed.contains(identity)).length() <= 1
}

///|
fn full_run_cyclic_command(
  composition : @composition.MoonEcatFullRunProjectComposition,
  frame_ordinal : Int,
  command_ordinal : Int,
) -> @network_plan.EtherCatCyclicCommandPlan? {
  for frame in composition.network_plan().eni_plan().cyclic_task().frames() {
    if frame.ordinal() == frame_ordinal {
      return frame.commands().get(command_ordinal)
    }
  }
  None
}

///|
fn full_run_cycle_wire_payload(
  cycle : @moonecat.ProviderMainDeviceCycleEvidence,
  command : @network_plan.EtherCatCyclicCommandPlan,
) -> Bytes? {
  let length = command.command().payload().byte_length()
  match command.command().command() {
    @datalink.LWR =>
      match command.output_offset() {
        Some(offset) => full_run_slice(cycle.output_image(), offset, length)
        None => None
      }
    @datalink.LRD =>
      match command.input_offset() {
        Some(offset) => full_run_slice(cycle.input_image(), offset, length)
        None => None
      }
    // The fixed VT EX CA20 plan uses direction-explicit LWR/LRD. LRW needs a
    // separate bit-copy projection and is intentionally not inferred here.
    _ => None
  }
}

///|
fn full_run_slice(bytes : Bytes, offset : UInt, length : Int) -> Bytes? {
  let start = offset.reinterpret_as_int()
  if start < 0 || length < 0 || start > bytes.length() - length {
    None
  } else {
    Some(Bytes::makei(length, index => bytes[start + index]))
  }
}

///|
fn full_run_tshark_lines(
  stdout : Bytes,
) -> Array[String] raise @verification_run.VerificationRunError {
  let text = @utf8.decode(stdout) catch {
    _ =>
      raise @verification_run.VerifierRejected(
        "full-run tshark output is not UTF-8",
      )
  }
  let lines : Array[String] = []
  for raw in text.split("\n") {
    let line = if raw.has_suffix("\r") {
      raw[:raw.length() - 1].to_owned()
    } else {
      raw.to_owned()
    }
    if !line.is_empty() {
      lines.push(line)
    }
  }
  lines
}

///|
fn full_run_projection_values(value : StringView) -> Array[String] {
  if value.is_empty() {
    []
  } else {
    value.split(",").map(part => part.to_owned()).to_array()
  }
}

///|
fn full_run_exact_decimal(value : StringView, expected : Int) -> Bool {
  let parsed = @string.parse_int(value) catch { _ => return false }
  parsed == expected && parsed.to_string() == value.to_owned()
}

///|
fn full_run_mac(mac : FixedArray[Byte]) -> String {
  let builder = StringBuilder()
  for index in 0..<mac.length() {
    if index > 0 {
      builder.write_char(':')
    }
    builder.write_string(mac[index].to_hex())
  }
  builder.to_string()
}
