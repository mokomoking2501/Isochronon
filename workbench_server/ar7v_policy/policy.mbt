///|
/// Deployment-independent closed policy contract for the fixed AR7V identity
/// slice. Executable hashes, keys and accepted snapshots remain in deployment.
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
