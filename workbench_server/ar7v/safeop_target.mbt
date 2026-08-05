///|
/// Exact pre-run closure for the first Windows/Npcap/MoonECAT SafeOp
/// VerificationRun. Construction observes the fixed host binding but does not
/// open Npcap, start capture, transmit a frame or access a slave.
pub struct Ar7vSafeOpTarget {
  priv host : Ar7vFixedHostTarget
  priv composition : @composition.MoonEcatSafeOpProjectComposition
  priv verification_target : @isochronon_provider.SafeOpPdoVerificationTarget
  priv identity_policy : @isochronon_provider.InspectBusIdentityPolicy
}

///|
pub fn Ar7vSafeOpTarget::fixed(
  session_id~ : String,
  verifier_path~ : String,
  verifier_sha256~ : String,
) -> Ar7vSafeOpTarget raise @verification_run.VerificationRunError {
  ar7v_safeop_target_from_host(
    Ar7vFixedHostTarget::fixed(session_id~, verifier_path~, verifier_sha256~),
  )
}

///|
fn ar7v_safeop_target_from_host(
  host : Ar7vFixedHostTarget,
) -> Ar7vSafeOpTarget raise @verification_run.VerificationRunError {
  let composition = @composition.exact_vt_ex_ca20_safeop_project_composition() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "SafeOp composition: \{Repr(error)}",
      )
  }
  let bundle = composition.asset_bundle()
  let identity_policy = @isochronon_provider.InspectBusIdentityPolicy::verification_default()
  let verification_target = @isochronon_provider.safeop_pdo_verification_target(
    binding=bundle.binding(),
    profile=bundle.profile(),
    identity_policy~,
    policy=bundle.policy(),
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "SafeOp verification target: \{Repr(error)}",
      )
  }
  if host.config.filter_expression !=
    bundle.operation_contract().capture_filter().canonical_bpf() {
    raise @verification_run.InvalidVerificationRequest(
      "SafeOp operation contract and fixed LinkSession filter differ",
    )
  }
  { host, composition, verification_target, identity_policy }
}

///|
pub fn Ar7vSafeOpTarget::config(
  self : Ar7vSafeOpTarget,
) -> @native.NativeLinkSessionConfig {
  self.host.config
}

///|
pub fn Ar7vSafeOpTarget::facts(
  self : Ar7vSafeOpTarget,
) -> @native.NativeNpcapBindingFacts {
  self.host.facts
}

///|
pub fn Ar7vSafeOpTarget::binding(
  self : Ar7vSafeOpTarget,
) -> @runtime.ResolvedBackendBinding {
  self.host.binding
}

///|
pub fn Ar7vSafeOpTarget::catalog(
  self : Ar7vSafeOpTarget,
) -> @runtime.BackendCatalog {
  self.host.catalog
}

///|
pub fn Ar7vSafeOpTarget::run_configuration(
  self : Ar7vSafeOpTarget,
) -> @runtime.RunConfiguration {
  self.host.run_configuration
}

///|
pub fn Ar7vSafeOpTarget::composition(
  self : Ar7vSafeOpTarget,
) -> @composition.MoonEcatSafeOpProjectComposition {
  self.composition
}

///|
pub fn Ar7vSafeOpTarget::runnable(
  self : Ar7vSafeOpTarget,
) -> @activation.RunnableRevision {
  self.composition.runnable()
}

///|
pub fn Ar7vSafeOpTarget::verification_target(
  self : Ar7vSafeOpTarget,
) -> @isochronon_provider.SafeOpPdoVerificationTarget {
  self.verification_target
}

///|
pub fn Ar7vSafeOpTarget::identity_policy(
  self : Ar7vSafeOpTarget,
) -> @isochronon_provider.InspectBusIdentityPolicy {
  self.identity_policy
}

///|
pub fn Ar7vSafeOpTarget::operation_effects(
  self : Ar7vSafeOpTarget,
) -> Array[@activation.OperationEffect] {
  self.composition.asset_bundle().operation_effects()
}

///|
pub fn Ar7vSafeOpTarget::dumpcap(
  self : Ar7vSafeOpTarget,
) -> @pcapng.HostToolIdentity {
  self.host.dumpcap
}

///|
pub fn Ar7vSafeOpTarget::tshark(
  self : Ar7vSafeOpTarget,
) -> @pcapng.HostToolIdentity {
  self.host.tshark
}

///|
pub fn Ar7vSafeOpTarget::verifier(
  self : Ar7vSafeOpTarget,
) -> @pcapng.HostToolIdentity {
  self.host.verifier
}

///|
pub fn Ar7vSafeOpTarget::expected_scopes(
  self : Ar7vSafeOpTarget,
) -> Array[@isoassurance.AssuranceScope] {
  let subject = self.runnable().pin().digest_hex()
  let bundle = self.composition.asset_bundle()
  let scopes = bundle.operation_contract().assurance_scopes()
  [
    try! @isoassurance.AssuranceScope::new(
      subject~,
      operation=@contract.ar7v_link_scope_operation,
      environment=@contract.ar7v_target_identity,
    ),
    try! @isoassurance.AssuranceScope::new(
      subject~,
      operation=scopes[0],
      environment=@contract.ar7v_target_identity,
    ),
    try! @isoassurance.AssuranceScope::new(
      subject~,
      operation=scopes[1],
      environment=@contract.ar7v_target_identity,
    ),
  ]
}

///|
fn ar7v_safeop_request_matches(
  target : Ar7vSafeOpTarget,
  request : @verification_run.VerificationRunRequest,
) -> Bool {
  let expected_runnable = target.runnable()
  let actual_runnable = request.runnable()
  let bundle = target.composition().asset_bundle()
  let backend_id = try! @model.backend_id("native.npcap")
  if actual_runnable.pin().digest_hex() != expected_runnable.pin().digest_hex() ||
    !actual_runnable
    .activated()
    .pin()
    .equals(expected_runnable.activated().pin()) ||
    request.operation_id() != bundle.operation_contract().operation_id() ||
    request.backend_id() != backend_id ||
    request.resolved_backend_binding_digest() !=
    target.binding().digest().to_hex() ||
    request.run_configuration_digest() !=
    target.run_configuration().digest().to_hex() ||
    request.target_identity() != @contract.ar7v_target_identity ||
    request.verifier_id() != target.composition().verifier_id() {
    return false
  }
  let actual_scopes = request.expected_scopes()
  let expected_scopes = target.expected_scopes()
  if actual_scopes.length() != expected_scopes.length() ||
    !actual_scopes.all(scope => expected_scopes.contains(scope)) {
    return false
  }
  let actual_effects = request.effects()
  let expected_effects = target.operation_effects()
  actual_effects.length() == expected_effects.length() &&
  actual_effects.all(effect => expected_effects.contains(effect))
}
