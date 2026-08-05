///|
/// Exact deployment pin for the independently built verifier executable.
/// This package is imported by the runner only, never by the verifier.
pub let ar7v_verifier_sha256 : String = "21c0cdc667f940bc4f74117c60764c73815a6096ce1a8bc60ca1972d48d45467"

///|
pub let ar7v_verifier_public_key_hex : String = "3b2e84640e95ff4937fc2c525bd41756da07cea02cb81549bd1609b66d9f3580"

///|
/// Deployment-owned closed policy for the fixed AR7V identity slice. Claim
/// subjects are supplied by grant derivation from the exact runnable digest;
/// keeping them out of this policy avoids a policy/runnable digest cycle.
pub fn ar7v_production_assurance_policy() -> @isoassurance.AssurancePolicy raise @isoassurance.AssuranceError {
  let operation = @moonecat.production_operation_catalog().inspect_bus_identity()
  let operation_scope = operation.assurance_scopes()[0]
  @isoassurance.AssurancePolicy::new(
    policy_id="policy.moonecat.windows-npcap.identity",
    revision=1,
    admission_operation=operation_scope,
    admission_environment=@contract.ar7v_target_identity,
    requirements=[
      @isoassurance.ClaimRequirement::new(
        operation=@contract.ar7v_link_scope_operation,
        environment=@contract.ar7v_target_identity,
        verifier_id=@contract.ar7v_verifier_id,
      ),
      @isoassurance.ClaimRequirement::new(
        operation=operation_scope,
        environment=@contract.ar7v_target_identity,
        verifier_id=@contract.ar7v_verifier_id,
      ),
    ],
    grant_ttl_ns=60_000_000_000L,
  )
}

///|
pub fn ar7v_verifier_tool() -> @pcapng.HostToolIdentity raise @pcapng.PcapngError {
  @pcapng.HostToolIdentity::windows_independent_verifier(
    absolute_path=@contract.ar7v_verifier_path,
    sha256=ar7v_verifier_sha256,
  )
}

///|
pub fn ar7v_verifier_public_key() -> Bytes raise @contract.Ar7vVerifierProtocolError {
  @contract.ar7v_public_key_from_hex(ar7v_verifier_public_key_hex)
}

///|
/// Composition-owned trust bundle used by ProductionRun admission. The
/// private key remains confined to the independent verifier process.
pub fn ar7v_production_trust_bundle() -> @isoassurance.VerifierTrustBundle raise @isoassurance.AssuranceError {
  let public_key = ar7v_verifier_public_key() catch {
    error =>
      raise @isoassurance.InvalidIdentity("AR7V public key: \{Repr(error)}")
  }
  @isoassurance.VerifierTrustBundle::new([
    @isoassurance.VerifierKey::new(
      verifier_id=@contract.ar7v_verifier_id,
      key_id=@contract.ar7v_verifier_key_id,
      public_key~,
      trust=@isoassurance.AcceptedVerifierKey,
      valid_from_ns=0L,
      valid_until_ns=9_000_000_000_000_000_000L,
    ),
  ])
}

///|
/// Deployment-owned immutable selection of the accepted AR7VF evidence graph
/// and its historical AR7C grant. It is not a latest-entry registry.
pub struct Ar7vEvidenceSnapshotDescriptor {
  priv bundle_digest : String
  priv assessment_digests : Array[String]
  priv claim_digests : Array[String]
  priv grant_digest : String
}

///|
pub fn ar7vf_workbench_evidence_snapshot() -> Ar7vEvidenceSnapshotDescriptor {
  let assessments = [
    "58d2677188aa99d6a8eb8c309f753fa978d4e7cea7a5edd2e5f4435e1fe3256b", "d3949231505127b9afdaa90c03ae2e9e85ee06fb1141c38cf937bc34a216dd42",
  ]
  assessments.sort()
  let claims = [
    "a306058a889c60f1d908de9098a0f69140d319cd058279bf50b36fb132350a3d", "b93a8a9f195fa0c5cbd532ac92916f260605835cf2f643ec93f835a4a82deaaa",
  ]
  claims.sort()
  {
    bundle_digest: "25924f480b886c319b9136a542d918a5a8a695041ec9959b46af7b0a791d0b61",
    assessment_digests: assessments,
    claim_digests: claims,
    grant_digest: "652184ff267fabef58ce49438b317561d2915c902afc9a89842a8575133824cc",
  }
}

///|
pub fn Ar7vEvidenceSnapshotDescriptor::bundle_digest(
  self : Ar7vEvidenceSnapshotDescriptor,
) -> String {
  self.bundle_digest
}

///|
pub fn Ar7vEvidenceSnapshotDescriptor::assessment_digests(
  self : Ar7vEvidenceSnapshotDescriptor,
) -> Array[String] {
  self.assessment_digests.copy()
}

///|
pub fn Ar7vEvidenceSnapshotDescriptor::claim_digests(
  self : Ar7vEvidenceSnapshotDescriptor,
) -> Array[String] {
  self.claim_digests.copy()
}

///|
pub fn Ar7vEvidenceSnapshotDescriptor::grant_digest(
  self : Ar7vEvidenceSnapshotDescriptor,
) -> String {
  self.grant_digest
}
