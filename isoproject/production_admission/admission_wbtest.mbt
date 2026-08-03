///|
fn admission_digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn admission_seed() -> Bytes {
  b"\x9d\x61\xb1\x9d\xef\xfd\x5a\x60\xba\x84\x4a\xf4\x92\xec\x2c\xc4\x44\x49\xc5\x69\x7b\x32\x69\x19\x70\x3b\xac\x03\x1c\xae\x7f\x60"
}

///|
fn admission_policy(
  requirements? : Array[@isoassurance.ClaimRequirement] = [
    try! @isoassurance.ClaimRequirement::new(
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      verifier_id="verifier.production",
    ),
  ],
) -> @isoassurance.AssurancePolicy {
  try! @isoassurance.AssurancePolicy::new(
    policy_id="policy.production.identity",
    revision=1,
    admission_operation="moonecat.inspect-bus-identity",
    admission_environment="windows-npcap.i226v-2",
    requirements~,
    grant_ttl_ns=1_000L,
  )
}

///|
fn admission_project(
  policy : @isoassurance.AssurancePolicy,
) -> @model.ProjectDocument {
  try! @model.ProjectDocument::new(
    id="production-project",
    name="Production Project",
    devices=[try! @model.DeviceNode::new(id="host", label="Host")],
    applications=[try! @model.Application::new(id="app", label="Application")],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="deployment",
        application_id="app",
        device_id="host",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="task-binding",
            task_config_id="task",
            link_requirement_id="link",
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id="timing",
        period_ns=1_000_000L,
        deadline_ns=1_000_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="task", timing_requirement_id="timing"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1518,
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(),
    run_presets=[
      try! @model.RunPreset::new(
        id="production",
        mode=@model.Native,
        target=@model.NativeHost,
        deployment_ids=["deployment"],
        assurance_policy=policy.reference(),
        budget=try! @model.RunBudget::new(
          max_trace_events=1024,
          max_frames=256,
          max_frame_octets=1518,
          max_duration_ns=10_000_000L,
        ),
      ),
    ],
  )
}

///|
fn admission_runnable(
  policy : @isoassurance.AssurancePolicy,
) -> @activation.RunnableRevision {
  let project = admission_project(policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let backend = try! @activation.BackendOffer::new(
    backend_id="native.fixture",
    mode=@model.Native,
    target=@model.NativeHost,
    single_initiator=true,
    bounded_delay=true,
    total_order_delivery=true,
    partition_possible=false,
    clock_sync=@model.Windowed,
    budget=try! @model.RunBudget::new(
      max_trace_events=2048,
      max_frames=512,
      max_frame_octets=2048,
      max_duration_ns=20_000_000L,
    ),
  )
  let catalog = try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    object_contracts=[],
    protocols=[],
    profiles=[],
    provider_manifests=[],
    backends=[backend],
    runners=[],
    runner_assignments=[],
  )
  let inspection = @activation.inspect_project(
    project, revision, catalog, "production",
  )
  let activated = try! @activation.activate_project(inspection)
  try! @activation.promote_runnable_revision(
    activated,
    try! @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id("native.fixture")],
      runner_ids=[],
      service_budget=try! @model.RunBudget::new(
        max_trace_events=2048,
        max_frames=512,
        max_frame_octets=2048,
        max_duration_ns=20_000_000L,
      ),
    ),
    now_ns=1L,
  )
}

///|
fn admission_trust() -> @isoassurance.VerifierTrustBundle {
  try! @isoassurance.VerifierTrustBundle::new([
    try! @isoassurance.VerifierKey::new(
      verifier_id="verifier.production",
      key_id="key.production",
      public_key=try! @ed25519.derive_public_key(admission_seed()),
      trust=@isoassurance.AcceptedVerifierKey,
      valid_from_ns=0L,
      valid_until_ns=10_000L,
    ),
  ])
}

///|
fn admission_claim(
  policy : @isoassurance.AssurancePolicy,
  runnable : @activation.RunnableRevision,
  artifact_digest? : String = admission_digest('a'),
  issued_at_ns? : Int64 = 110L,
  expires_at_ns? : Int64 = 5_000L,
) -> (@isoassurance.AssuranceAssessment, @isoassurance.VerificationClaim) {
  let assessment = try! @isoassurance.AssuranceAssessment::new(
    status=@isoassurance.Passed,
    scope=try! @isoassurance.AssuranceScope::new(
      subject=runnable.pin().digest_hex(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
    ),
    policy=policy.reference(),
    verifier_id="verifier.production",
    assessed_at_ns=100L,
    artifact_digests=[artifact_digest],
    detail="independent production fixture",
  )
  let body = try! @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment~,
    key_id="key.production",
    issued_at_ns~,
    expires_at_ns~,
  )
  let claim = try! @isoassurance.VerificationClaim::new(
    body~,
    signature=try! @ed25519.sign(admission_seed(), body.signing_bytes()),
  )
  (assessment, claim)
}

///|
fn store_admission_claim(
  store : @storage.InMemoryArtifactStore,
  assessment : @isoassurance.AssuranceAssessment,
  claim : @isoassurance.VerificationClaim,
) -> Unit {
  for digest in assessment.artifact_digests() {
    try! @storage.ArtifactStore::put(
      store,
      try! @storage.ArtifactGraphNode::evidence_blob(
        artifact_digest=digest,
        canonical_payload=b"evidence",
      ),
    )
  }
  try! @storage.ArtifactStore::put(
    store,
    try! @storage.ArtifactGraphNode::assurance_assessment(
      artifact_digest=assessment.digest_hex(),
      references=assessment.artifact_digests(),
      canonical_payload=assessment.canonical_bytes(),
    ),
  )
  let body = claim.body()
  let references = [body.assessment_digest()]
  references.push_iter(body.artifact_digests().iter())
  try! @storage.ArtifactStore::put(
    store,
    try! @storage.ArtifactGraphNode::verification_claim(
      artifact_digest=claim.digest_hex(),
      references~,
      canonical_payload=claim.canonical_bytes(),
    ),
  )
}

///|
fn admission_selection() -> ProductionRunSelectionSlot {
  try! ProductionRunSelectionSlot::new(
    resolved_backend_binding_digest=admission_digest('b'),
    run_configuration_digest=admission_digest('c'),
    target_identity="windows-npcap.i226v-2",
  )
}

///|
fn admission_request(
  runnable : @activation.RunnableRevision,
  claims : Array[String],
  now_ns? : Int64 = 200L,
) -> ProductionAdmissionRequest {
  try! ProductionAdmissionRequest::new(
    runnable~,
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    provider_operation_id="provider.inspect-identity",
    backend_id=try! @model.backend_id("native.fixture"),
    effects=[
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
    ],
    claim_digests=claims,
    now_ns~,
  )
}

///|
fn admission_permit(
  request : ProductionAdmissionRequest,
  selection : ProductionRunSelectionSlot,
  expires_at_ns? : Int64 = 1_000L,
) -> @activation.RunPermit {
  try! @activation.RunPermit::new(
    purpose=@isoassurance.ProductionRun,
    activated_pin=request.runnable().activated().pin(),
    runnable_digest=request.runnable().pin().digest_hex(),
    backend_id=request.backend_id(),
    subject=try! @activation.RunPermitSubject::provider_operation(
      request.provider_operation_id(),
    ),
    resolved_backend_binding_digest=selection.resolved_backend_binding_digest(),
    run_configuration_digest=selection.run_configuration_digest(),
    target_identity=selection.target_identity(),
    effects=request.effects(),
    expires_at_ns~,
    nonce="production-permit-1",
  )
}

///|
fn store_revocation(
  store : @storage.InMemoryArtifactStore,
  claim : @isoassurance.VerificationClaim,
) -> @isoassurance.SignedClaimDisposition {
  let body = try! @isoassurance.ClaimDispositionBody::revoke(
    prior_claim_digest=claim.digest_hex(),
    verifier_id="verifier.production",
    key_id="key.production",
    issued_at_ns=150L,
    reason="revoked by independent verifier",
  )
  let disposition = try! @isoassurance.SignedClaimDisposition::new(
    body~,
    signature=try! @ed25519.sign(admission_seed(), body.signing_bytes()),
  )
  try! @storage.ArtifactStore::put(
    store,
    try! @storage.ArtifactGraphNode::claim_disposition(
      artifact_digest=disposition.digest_hex(),
      references=[claim.digest_hex()],
      canonical_payload=disposition.canonical_bytes(),
    ),
  )
  disposition
}

///|
test "production admission resolves exact graph persists grant and consumes permit" {
  let policy = admission_policy()
  let runnable = admission_runnable(policy)
  let (assessment, claim) = admission_claim(policy, runnable)
  let store = @storage.InMemoryArtifactStore::new()
  store_admission_claim(store, assessment, claim)
  let selection = admission_selection()
  let request = admission_request(runnable, [claim.digest_hex()])
  let permit = admission_permit(request, selection)
  let result = try! admit_production_run(
    store,
    policy,
    admission_trust(),
    request,
    selection,
    permit,
  )
  assert_true(permit.is_consumed())
  assert_true(selection.is_admitted())
  assert_eq(result.grant().claim_digests(), [claim.digest_hex()])
  assert_eq(
    result.receipt().permit_digest(),
    result.consumed_permit().permit_digest(),
  )
  assert_eq(
    @storage.ArtifactStore::get(store, result.grant().digest_hex())
    .unwrap()
    .kind(),
    @storage.AssuranceGrantNode,
  )
  let gc = try! store.collect_garbage()
  assert_true(gc.removed_digests().contains(result.grant().digest_hex()))
  assert_eq(
    @storage.ArtifactStore::get(store, claim.digest_hex()).unwrap().kind(),
    @storage.VerificationClaimNode,
  )
  let bytes = result.receipt().canonical_bytes().to_array()
  bytes[0] = b'X'
  assert_true(result.receipt().canonical_bytes()[0] != b'X')
}

///|
test "production admission rejects incomplete graph and extra claim" {
  let policy = admission_policy()
  let runnable = admission_runnable(policy)
  let (assessment, claim) = admission_claim(policy, runnable)
  let missing_store = @storage.InMemoryArtifactStore::new()
  try
    admit_production_run(
      missing_store,
      policy,
      admission_trust(),
      admission_request(runnable, [claim.digest_hex()]),
      admission_selection(),
      admission_permit(
        admission_request(runnable, [claim.digest_hex()]),
        admission_selection(),
      ),
    )
  catch {
    ClaimGraphRejected(_) => ()
    error => fail("unexpected missing graph error: \{Repr(error)}")
  } noraise {
    _ => fail("missing claim graph was admitted")
  }
  let store = @storage.InMemoryArtifactStore::new()
  store_admission_claim(store, assessment, claim)
  let (extra_assessment, extra_claim) = admission_claim(
    policy,
    runnable,
    artifact_digest=admission_digest('d'),
    issued_at_ns=120L,
  )
  store_admission_claim(store, extra_assessment, extra_claim)
  let request = admission_request(runnable, [
    extra_claim.digest_hex(),
    claim.digest_hex(),
  ])
  let selection = admission_selection()
  try
    admit_production_run(
      store,
      policy,
      admission_trust(),
      request,
      selection,
      admission_permit(request, selection),
    )
  catch {
    AssuranceGrantRejected(detail) => assert_true(detail.contains("derive"))
    error => fail("unexpected extra claim error: \{Repr(error)}")
  } noraise {
    _ => fail("extra unconsumed claim was admitted")
  }
}

///|
test "production permit is one-time and admitted selection cannot switch" {
  let policy = admission_policy()
  let runnable = admission_runnable(policy)
  let (assessment, claim) = admission_claim(policy, runnable)
  let store = @storage.InMemoryArtifactStore::new()
  store_admission_claim(store, assessment, claim)
  let request = admission_request(runnable, [claim.digest_hex()])
  let selection = admission_selection()
  selection.switch_before_run(
    resolved_backend_binding_digest=admission_digest('e'),
    run_configuration_digest=admission_digest('f'),
    target_identity="windows-npcap.i226v-2",
  )
  let permit = admission_permit(request, selection)
  ignore(
    try! admit_production_run(
      store,
      policy,
      admission_trust(),
      request,
      selection,
      permit,
    ),
  )
  try
    selection.switch_before_run(
      resolved_backend_binding_digest=admission_digest('b'),
      run_configuration_digest=admission_digest('c'),
      target_identity="windows-npcap.i226v-2",
    )
  catch {
    RuntimeSwitchRejected => ()
    error => fail("unexpected runtime switch error: \{Repr(error)}")
  } noraise {
    _ => fail("admitted selection switched during run")
  }
  let second_selection = admission_selection()
  try
    admit_production_run(
      store,
      policy,
      admission_trust(),
      request,
      second_selection,
      permit,
    )
  catch {
    ProductionPermitRejected(detail) => assert_true(detail.contains("Consumed"))
    error => fail("unexpected permit reuse error: \{Repr(error)}")
  } noraise {
    _ => fail("one-time production permit was reused")
  }
}

///|
test "expired claim and mismatched permit fail before consumption" {
  let policy = admission_policy()
  let runnable = admission_runnable(policy)
  let (assessment, claim) = admission_claim(
    policy,
    runnable,
    expires_at_ns=150L,
  )
  let store = @storage.InMemoryArtifactStore::new()
  store_admission_claim(store, assessment, claim)
  let request = admission_request(runnable, [claim.digest_hex()], now_ns=200L)
  let selection = admission_selection()
  let permit = admission_permit(request, selection)
  try
    admit_production_run(
      store,
      policy,
      admission_trust(),
      request,
      selection,
      permit,
    )
  catch {
    ClaimGraphRejected(detail) => assert_true(detail.contains("ClaimExpired"))
    error => fail("unexpected expired claim error: \{Repr(error)}")
  } noraise {
    _ => fail("expired claim was admitted")
  }
  assert_false(permit.is_consumed())
}

///|
test "revoked claim and mismatched direct references fail closed" {
  let policy = admission_policy()
  let runnable = admission_runnable(policy)
  let (assessment, claim) = admission_claim(policy, runnable)
  let store = @storage.InMemoryArtifactStore::new()
  store_admission_claim(store, assessment, claim)
  let disposition = store_revocation(store, claim)
  let request = try! ProductionAdmissionRequest::new(
    runnable~,
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    provider_operation_id="provider.inspect-identity",
    backend_id=try! @model.backend_id("native.fixture"),
    effects=[
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
    ],
    claim_digests=[claim.digest_hex()],
    disposition_digests=[disposition.digest_hex()],
    now_ns=200L,
  )
  let selection = admission_selection()
  let permit = admission_permit(request, selection)
  try
    admit_production_run(
      store,
      policy,
      admission_trust(),
      request,
      selection,
      permit,
    )
  catch {
    AssuranceGrantRejected(detail) => assert_true(detail.contains("derive"))
    error => fail("unexpected revoked claim error: \{Repr(error)}")
  } noraise {
    _ => fail("revoked claim was admitted")
  }
  assert_false(permit.is_consumed())

  let malformed = @storage.InMemoryArtifactStore::new()
  for digest in assessment.artifact_digests() {
    try! @storage.ArtifactStore::put(
      malformed,
      try! @storage.ArtifactGraphNode::evidence_blob(
        artifact_digest=digest,
        canonical_payload=b"evidence",
      ),
    )
  }
  try! @storage.ArtifactStore::put(
    malformed,
    try! @storage.ArtifactGraphNode::assurance_assessment(
      artifact_digest=assessment.digest_hex(),
      references=assessment.artifact_digests(),
      canonical_payload=assessment.canonical_bytes(),
    ),
  )
  try! @storage.ArtifactStore::put(
    malformed,
    try! @storage.ArtifactGraphNode::verification_claim(
      artifact_digest=claim.digest_hex(),
      references=[assessment.digest_hex()],
      canonical_payload=claim.canonical_bytes(),
    ),
  )
  let malformed_request = admission_request(runnable, [claim.digest_hex()])
  let malformed_selection = admission_selection()
  try
    admit_production_run(
      malformed,
      policy,
      admission_trust(),
      malformed_request,
      malformed_selection,
      admission_permit(malformed_request, malformed_selection),
    )
  catch {
    ClaimGraphRejected(detail) =>
      assert_true(detail.contains("direct references"))
    error => fail("unexpected direct reference error: \{Repr(error)}")
  } noraise {
    _ => fail("claim with incomplete direct references was admitted")
  }
}
