///|
/// Exact deployment pin for the independently built verifier executable.
/// This package is imported by the runner only, never by the verifier.
pub let ar7v_verifier_sha256 : String = "82f02b4d9833912da7731ccd8f9bd96d5510824146c3ffb98f20fdf064fefe7d"

///|
pub let ar7v_verifier_public_key_hex : String = "3b2e84640e95ff4937fc2c525bd41756da07cea02cb81549bd1609b66d9f3580"

///|
/// Deployment-owned closed policy for the fixed AR7V identity slice. Claim
/// subjects are supplied by grant derivation from the exact runnable digest;
/// keeping them out of this policy avoids a policy/runnable digest cycle.
pub fn ar7v_production_assurance_policy() -> @isoassurance.AssurancePolicy raise @isoassurance.AssuranceError {
  @isoassurance.AssurancePolicy::new(
    policy_id="policy.moonecat.windows-npcap.identity",
    revision=1,
    admission_operation=@contract.ar7v_identity_scope_operation,
    admission_environment=@contract.ar7v_target_identity,
    requirements=[
      @isoassurance.ClaimRequirement::new(
        operation=@contract.ar7v_link_scope_operation,
        environment=@contract.ar7v_target_identity,
        verifier_id=@contract.ar7v_verifier_id,
      ),
      @isoassurance.ClaimRequirement::new(
        operation=@contract.ar7v_identity_scope_operation,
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
    "4c480a3c9dd6b056212047caa9e50bde770e80e9a30287ef52e3cdb082434166", "ec4c280333187cdd623792858f885b8bb8ffd59b1676174c128995daec89891c",
  ]
  assessments.sort()
  let claims = [
    "ad30865d7a90748f2faf09f1618185850186f1c06f3bb8b1e01017436a037b81", "cd9b7fd72b474965cfa272374428bd9b4ecfd11a5599adb73c08df90a9203987",
  ]
  claims.sort()
  {
    bundle_digest: "cfc37e9864e9a6403004fcac65a389ec7cb9858f1defc6523c224164f639c43a",
    assessment_digests: assessments,
    claim_digests: claims,
    grant_digest: "ccb16c8119a2c9eec74a92421c56fc81ee1310bb44556f8b1e0c56c0624f4cab",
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
