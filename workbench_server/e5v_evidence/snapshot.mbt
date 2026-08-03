///|
pub(all) suberror E5vEvidenceError {
  SnapshotRejected(String)
} derive(Eq, Debug)

///|
pub fn load_ar7vf_fixed_projection() -> @api.VerificationRunReadModel raise E5vEvidenceError {
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error => raise SnapshotRejected("CAS root: \{Repr(error)}")
  }
  let store = @storage.FileStorage::new(filesystem)
  load_ar7vf_projection(store)
}

///|
fn[S : @storage.ArtifactStore] load_ar7vf_projection(
  store : S,
) -> @api.VerificationRunReadModel raise E5vEvidenceError {
  let snapshot = @deployment.ar7vf_workbench_evidence_snapshot()
  let bundle_node = exact_snapshot_node(
    store,
    snapshot.bundle_digest(),
    @storage.RunArtifactNode,
  )
  let bundle = @verification_run.VerificationRunBundleView::from_canonical_bytes(
    bundle_node.canonical_payload(),
  ) catch {
    error => raise SnapshotRejected("bundle canonical: \{Repr(error)}")
  }
  if bundle.digest_hex() != snapshot.bundle_digest() ||
    bundle.terminal_label() != "completed" ||
    bundle.target_identity() != @contract.ar7v_target_identity ||
    bundle.verifier_id() != @contract.ar7v_verifier_id {
    raise SnapshotRejected("bundle identity/terminal")
  }
  let authorization_node = exact_snapshot_node(
    store,
    bundle.authorization_digest(),
    @storage.EvidenceBlobNode,
  )
  let authorization = @verification_run.VerificationAuthorizationAuditView::from_canonical_bytes(
    authorization_node.canonical_payload(),
  ) catch {
    error => raise SnapshotRejected("authorization canonical: \{Repr(error)}")
  }
  if authorization.digest_hex() != bundle.authorization_digest() ||
    !authorization.accepted() ||
    authorization.session_id() != bundle.session_id() ||
    authorization.permit_nonce() != bundle.session_id() ||
    authorization.permit_digest() != bundle.permit_digest() {
    raise SnapshotRejected("authorization identity")
  }
  let evidence = bundle.evidence()
  if evidence.length() != 4 {
    raise SnapshotRejected("evidence count")
  }
  let environment_ref = exact_evidence_reference(
    evidence, "lockwire.native.npcap.environment", "isochronon.ar7v.windows-npcap-environment.v1",
  )
  let result_ref = exact_evidence_reference(
    evidence, "mokomoking2501/MoonECAT/isochronon_provider", "moonecat.inspect-bus-identity.result.v1",
  )
  let trace_ref = exact_evidence_reference(
    evidence, "lockwire.trace", "lockwire.run-trace-artifact.v2",
  )
  let capture_ref = exact_evidence_reference(
    evidence, "lockwire.capture.pcapng", "lockwire.pcapng-capture.v1",
  )
  let expected_bundle_references = [bundle.authorization_digest()]
  for reference in evidence {
    expected_bundle_references.push(reference.digest_hex())
  }
  expected_bundle_references.sort()
  if bundle_node.references() != expected_bundle_references {
    raise SnapshotRejected("bundle direct references")
  }
  let environment_node = exact_snapshot_node(
    store,
    environment_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  )
  let result_node = exact_snapshot_node(
    store,
    result_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  )
  let trace_node = exact_snapshot_node(
    store,
    trace_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  )
  let capture_node = exact_snapshot_node(
    store,
    capture_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  )
  let environment_bytes = environment_node.canonical_payload()
  if @contract.ar7v_raw_sha256_hex(environment_bytes) !=
    environment_ref.digest_hex() {
    raise SnapshotRejected("environment digest")
  }
  let environment = @contract.Ar7vEnvironmentEvidence::parse(environment_bytes) catch {
    error => raise SnapshotRejected("environment: \{Repr(error)}")
  }
  let provider_result = @moonecat_assurance.decode_identity_assurance_artifact(
    result_node.canonical_payload(),
    expected_digest=result_ref.digest_hex(),
  ) catch {
    error => raise SnapshotRejected("provider result: \{Repr(error)}")
  }
  if provider_result.result_schema_id() != result_ref.schema_id() ||
    provider_result.result_digest() != result_ref.digest_hex() ||
    provider_result.expected_topology_digest() !=
    environment.expected_topology_digest() ||
    provider_result.policy_digest() != environment.expected_policy_digest() ||
    provider_result.issue_count() != 0 ||
    provider_result.observed_count() != provider_result.expected_count() ||
    provider_result.transaction_count() <= 0 {
    raise SnapshotRejected("provider result identity/topology/policy")
  }
  let trace = @trace.RunTraceArtifact::from_canonical_bytes(
    trace_node.canonical_payload(),
  ) catch {
    error => raise SnapshotRejected("trace: \{Repr(error)}")
  }
  if trace.digest_hex() != trace_ref.digest_hex() ||
    trace.terminal().kind() != @trace.Committed ||
    trace.terminal().loss_count() != 0 {
    raise SnapshotRejected("trace terminal/digest")
  }
  let capture = @pcapng.parse_pcapng_capture(
    capture_node.canonical_payload(),
    @pcapng.PcapngCapturePolicy::verification_target(
      environment.capture_interface(),
    ) catch {
      error => raise SnapshotRejected("capture policy: \{Repr(error)}")
    },
  ) catch {
    error => raise SnapshotRejected("capture: \{Repr(error)}")
  }
  if capture.digest_hex() != capture_ref.digest_hex() ||
    !capture.all_bytes_consumed() {
    raise SnapshotRejected("capture digest/completeness")
  }
  let mapping = @pcapng.derive_exact_capture_trace_mapping(trace, capture)
  let correlation = @pcapng.correlate_capture_trace(trace, capture, mapping)
  if !correlation.passes() {
    raise SnapshotRejected("trace/capture correlation")
  }
  let grant_node = exact_snapshot_node(
    store,
    snapshot.grant_digest(),
    @storage.AssuranceGrantNode,
  )
  let grant = @isoassurance.AssuranceGrant::from_canonical_bytes(
    grant_node.canonical_payload(),
  ) catch {
    error => raise SnapshotRejected("grant canonical: \{Repr(error)}")
  }
  if grant.digest_hex() != snapshot.grant_digest() ||
    grant.runnable_digest() != bundle.runnable_digest() ||
    grant.claim_digests() != snapshot.claim_digests() ||
    grant_node.references() != grant.claim_digests() {
    raise SnapshotRejected("grant identity/references")
  }
  let assessments = load_snapshot_assessments(
    store,
    snapshot.assessment_digests(),
    bundle,
  )
  let claims = load_snapshot_claims(
    store,
    snapshot.claim_digests(),
    assessments,
    bundle,
    grant.issued_at_ns(),
  )
  let trusted = claims.map(claim => {
    @deployment.ar7v_production_trust_bundle().verify_claim(
      claim,
      now_ns=grant.issued_at_ns(),
    ) catch {
      error => raise SnapshotRejected("claim trust: \{Repr(error)}")
    }
  })
  let policy = @deployment.ar7v_production_assurance_policy() catch {
    error => raise SnapshotRejected("policy: \{Repr(error)}")
  }
  let derived = @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=bundle.runnable_digest(),
    operation=grant.operation(),
    environment=grant.environment(),
    claims=trusted,
    dispositions=[],
    now_ns=grant.issued_at_ns(),
  ) catch {
    error => raise SnapshotRejected("grant derive: \{Repr(error)}")
  }
  if derived.digest_hex() != grant.digest_hex() ||
    derived.canonical_bytes() != grant.canonical_bytes() {
    raise SnapshotRejected("historical grant reconstruction")
  }
  let evidence_artifacts : Array[@api.VerificationEvidenceArtifactView] = [
    evidence_artifact_view(environment_ref, environment_node),
    evidence_artifact_view(result_ref, result_node),
    evidence_artifact_view(trace_ref, trace_node),
    evidence_artifact_view(capture_ref, capture_node),
  ]
  sort_snapshot_evidence_views(evidence_artifacts)
  let assessment_views : Array[@api.VerificationAssessmentView] = assessments.map(value => {
      let scope = value.scope()
      let assessment_policy = value.policy()
      {
        assessment_digest: value.digest_hex(),
        status: value.status().label(),
        subject_digest: scope.subject(),
        operation: scope.operation(),
        environment: scope.environment(),
        verifier_id: value.verifier_id(),
        policy_id: assessment_policy.policy_id(),
        policy_revision: assessment_policy.revision(),
      }
    },
  )
  sort_snapshot_assessment_views(assessment_views)
  let claim_views : Array[@api.VerificationClaimView] = claims.map(value => {
    let body = value.body()
    let scope = body.scope()
    let claim_policy = body.policy()
    {
      claim_digest: value.digest_hex(),
      subject_digest: scope.subject(),
      operation: scope.operation(),
      environment: scope.environment(),
      verifier_id: body.verifier_id(),
      policy_id: claim_policy.policy_id(),
      policy_revision: claim_policy.revision(),
      expires_at_ns: body.expires_at_ns(),
    }
  })
  sort_snapshot_claim_views(claim_views)
  let projection : @api.VerificationRunReadModel = {
    schema: "isochronon.workbench.verification-run.v3",
    available: true,
    session_id: Some(bundle.session_id()),
    authorization_status: "accepted",
    permit_digest: Some(bundle.permit_digest()),
    runnable_digest: Some(bundle.runnable_digest()),
    operation_id: Some(bundle.operation_id()),
    target_identity: Some(bundle.target_identity()),
    terminal: Some(bundle.terminal_label()),
    failure_stage: if bundle.failure_stage_label() == "none" {
      None
    } else {
      Some(bundle.failure_stage_label())
    },
    failure_detail: if bundle.failure_detail().is_empty() {
      None
    } else {
      Some(bundle.failure_detail())
    },
    bundle_digest: Some(bundle.digest_hex()),
    assessments: assessment_views,
    claims: claim_views,
    evidence_artifacts,
    interface_evidence: Some({
      evidence_digest: environment_ref.digest_hex(),
      target_identity: environment.target_identity(),
      interface_name: environment.capture_interface(),
      interface_guid: environment.interface_guid(),
      interface_index: environment.interface_index(),
      current_mac: environment.current_mac(),
      permanent_mac: environment.permanent_mac(),
      link_up: environment.link_up(),
      transmit_speed_bps: environment.transmit_speed_bps(),
      receive_speed_bps: environment.receive_speed_bps(),
      reobserved_at_ns: environment.reobserved_at_ns(),
    }),
    capture_evidence: Some({
      capture_digest: capture.digest_hex(),
      trace_digest: trace.digest_hex(),
      mapping_digest: correlation.mapping_digest_hex(),
      packet_count: capture.packet_count(),
      trace_event_count: trace.event_count(),
      mapped_io_event_count: correlation.mapping_count(),
      zero_loss: true,
      all_packets_consumed: true,
    }),
    related_grants: [
      {
        grant_digest: grant.digest_hex(),
        policy_digest: grant.policy().digest_hex(),
        runnable_digest: grant.runnable_digest(),
        operation: grant.operation(),
        environment: grant.environment(),
        claim_digests: grant.claim_digests(),
        issued_at_ns: grant.issued_at_ns(),
        expires_at_ns: grant.expires_at_ns(),
      },
    ],
    stages: bundle
    .stage_records()
    .map(record => {
      stage: record.stage().label(),
      disposition: record.disposition().label(),
      detail: record.detail(),
    }),
  }
  if !projection.passes_boundary() {
    raise SnapshotRejected("Workbench projection boundary")
  }
  projection
}

///|
fn[S : @storage.ArtifactStore] load_snapshot_assessments(
  store : S,
  digests : Array[String],
  bundle : @verification_run.VerificationRunBundleView,
) -> Array[@isoassurance.AssuranceAssessment] raise E5vEvidenceError {
  let values : Array[@isoassurance.AssuranceAssessment] = []
  let expected_artifacts = snapshot_bundle_artifacts(bundle)
  for digest in digests {
    let node = exact_snapshot_node(
      store,
      digest,
      @storage.AssuranceAssessmentNode,
    )
    let value = @isoassurance.AssuranceAssessment::from_canonical_bytes(
      node.canonical_payload(),
    ) catch {
      error => raise SnapshotRejected("assessment canonical: \{Repr(error)}")
    }
    if value.digest_hex() != digest ||
      value.status() != @isoassurance.Passed ||
      value.policy() != bundle.assurance_policy() ||
      value.verifier_id() != bundle.verifier_id() ||
      value.artifact_digests() != expected_artifacts ||
      node.references() != expected_artifacts ||
      !bundle.scopes().contains(value.scope()) {
      raise SnapshotRejected("assessment identity/references")
    }
    values.push(value)
  }
  if values.length() != bundle.scopes().length() {
    raise SnapshotRejected("assessment scope count")
  }
  values
}

///|
fn[S : @storage.ArtifactStore] load_snapshot_claims(
  store : S,
  digests : Array[String],
  assessments : Array[@isoassurance.AssuranceAssessment],
  bundle : @verification_run.VerificationRunBundleView,
  grant_issued_at_ns : Int64,
) -> Array[@isoassurance.VerificationClaim] raise E5vEvidenceError {
  let values : Array[@isoassurance.VerificationClaim] = []
  let expected_artifacts = snapshot_bundle_artifacts(bundle)
  for digest in digests {
    ignore(@storage.ArtifactStore::resolve_claim_graph(store, digest)) catch {
      error => raise SnapshotRejected("claim graph: \{Repr(error)}")
    }
    let node = exact_snapshot_node(
      store,
      digest,
      @storage.VerificationClaimNode,
    )
    let value = @isoassurance.VerificationClaim::from_canonical_bytes(
      node.canonical_payload(),
    ) catch {
      error => raise SnapshotRejected("claim canonical: \{Repr(error)}")
    }
    let body = value.body()
    let mut matched_assessment : @isoassurance.AssuranceAssessment? = None
    for assessment in assessments {
      if assessment.digest_hex() == body.assessment_digest() {
        matched_assessment = Some(assessment)
      }
    }
    guard matched_assessment is Some(assessment) else {
      raise SnapshotRejected("claim assessment")
    }
    let expected_references = [body.assessment_digest()]
    for artifact in expected_artifacts {
      expected_references.push(artifact)
    }
    expected_references.sort()
    if value.digest_hex() != digest ||
      body.scope() != assessment.scope() ||
      body.policy() != assessment.policy() ||
      body.verifier_id() != assessment.verifier_id() ||
      body.artifact_digests() != expected_artifacts ||
      body.issued_at_ns() > grant_issued_at_ns ||
      body.expires_at_ns() <= grant_issued_at_ns ||
      node.references() != expected_references {
      raise SnapshotRejected("claim identity/references/time")
    }
    values.push(value)
  }
  if values.length() != assessments.length() {
    raise SnapshotRejected("claim scope count")
  }
  values
}

///|
fn snapshot_bundle_artifacts(
  bundle : @verification_run.VerificationRunBundleView,
) -> Array[String] {
  let artifacts = [bundle.digest_hex()]
  for reference in bundle.evidence() {
    artifacts.push(reference.digest_hex())
  }
  artifacts.sort()
  artifacts
}

///|
fn[S : @storage.ArtifactStore] exact_snapshot_node(
  store : S,
  digest : String,
  kind : @storage.ArtifactNodeKind,
) -> @storage.ArtifactGraphNode raise E5vEvidenceError {
  let node = @storage.ArtifactStore::get(store, digest) catch {
    error => raise SnapshotRejected("CAS read " + digest + ": \{Repr(error)}")
  }
  guard node is Some(value) else {
    raise SnapshotRejected("CAS missing:" + digest)
  }
  if value.artifact_digest() != digest || value.kind() != kind {
    raise SnapshotRejected("CAS identity/kind:" + digest)
  }
  value
}

///|
fn exact_evidence_reference(
  values : Array[@verification_run.VerificationEvidenceReference],
  owner : String,
  schema_id : String,
) -> @verification_run.VerificationEvidenceReference raise E5vEvidenceError {
  let matches = values.filter(value => {
    value.owner() == owner && value.schema_id() == schema_id
  })
  if matches.length() != 1 {
    raise SnapshotRejected("evidence identity:" + owner + "/" + schema_id)
  }
  matches[0]
}

///|
fn evidence_artifact_view(
  reference : @verification_run.VerificationEvidenceReference,
  node : @storage.ArtifactGraphNode,
) -> @api.VerificationEvidenceArtifactView {
  {
    owner: reference.owner(),
    schema_id: reference.schema_id(),
    digest: reference.digest_hex(),
    octets: node.canonical_payload().length(),
  }
}

///|
fn snapshot_scope_key(
  subject : String,
  operation : String,
  environment : String,
) -> String {
  subject + "|" + operation + "|" + environment
}

///|
fn snapshot_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    if left_bytes[index] < right_bytes[index] {
      return -1
    }
    if left_bytes[index] > right_bytes[index] {
      return 1
    }
  }
  if left_bytes.length() < right_bytes.length() {
    -1
  } else if left_bytes.length() > right_bytes.length() {
    1
  } else {
    0
  }
}

///|
fn sort_snapshot_evidence_views(
  values : Array[@api.VerificationEvidenceArtifactView],
) -> Unit {
  for index in 1..<values.length() {
    let mut cursor = index
    while cursor > 0 {
      let left = values[cursor - 1]
      let right = values[cursor]
      let left_key = left.owner + "|" + left.schema_id + "|" + left.digest
      let right_key = right.owner + "|" + right.schema_id + "|" + right.digest
      if snapshot_text_compare(left_key, right_key) <= 0 {
        break
      }
      values[cursor - 1] = right
      values[cursor] = left
      cursor -= 1
    }
  }
}

///|
fn sort_snapshot_assessment_views(
  values : Array[@api.VerificationAssessmentView],
) -> Unit {
  for index in 1..<values.length() {
    let mut cursor = index
    while cursor > 0 {
      let left = values[cursor - 1]
      let right = values[cursor]
      let left_key = snapshot_scope_key(
        left.subject_digest,
        left.operation,
        left.environment,
      )
      let right_key = snapshot_scope_key(
        right.subject_digest,
        right.operation,
        right.environment,
      )
      if snapshot_text_compare(left_key, right_key) <= 0 {
        break
      }
      values[cursor - 1] = right
      values[cursor] = left
      cursor -= 1
    }
  }
}

///|
fn sort_snapshot_claim_views(
  values : Array[@api.VerificationClaimView],
) -> Unit {
  for index in 1..<values.length() {
    let mut cursor = index
    while cursor > 0 {
      let left = values[cursor - 1]
      let right = values[cursor]
      let left_key = snapshot_scope_key(
        left.subject_digest,
        left.operation,
        left.environment,
      )
      let right_key = snapshot_scope_key(
        right.subject_digest,
        right.operation,
        right.environment,
      )
      if snapshot_text_compare(left_key, right_key) <= 0 {
        break
      }
      values[cursor - 1] = right
      values[cursor] = left
      cursor -= 1
    }
  }
}
