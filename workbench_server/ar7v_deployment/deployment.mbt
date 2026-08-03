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
