///|
pub struct Ar7vTarget {
  priv host : @fixed_target.FixedNpcapHostTarget
  priv run_configuration : @runtime.RunConfiguration
  priv composition : @composition.MoonEcatIdentityComposition
  priv runnable : @activation.RunnableRevision
  priv verifier : @pcapng.HostToolIdentity
}

///|
pub fn Ar7vTarget::fixed(
  session_id~ : String,
  verifier_path~ : String,
  verifier_sha256~ : String,
) -> Ar7vTarget raise @verification_run.VerificationRunError {
  let preflight = @fixed_target.run_fixed_npcap_preflight() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "fixed Npcap preflight: \{Repr(error)}",
      )
  }
  guard preflight.target() is Some(host) else {
    raise @verification_run.InvalidVerificationRequest(
      "fixed Npcap preflight rejected: " +
      preflight.artifact().issues().map(issue => issue.label()).join(","),
    )
  }
  let run_configuration = host.run_configuration(session_id~) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "fixed Npcap run configuration: \{Repr(error)}",
      )
  }
  let verifier = @pcapng.HostToolIdentity::windows_independent_verifier(
    absolute_path=verifier_path,
    sha256=verifier_sha256,
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "verifier: \{Repr(error)}",
      )
  }
  ar7v_identity_target_from_host(host, run_configuration, verifier)
}

///|
fn ar7v_identity_target_from_host(
  host : @fixed_target.FixedNpcapHostTarget,
  run_configuration : @runtime.RunConfiguration,
  verifier : @pcapng.HostToolIdentity,
) -> Ar7vTarget raise @verification_run.VerificationRunError {
  let composition = @composition.default_moonecat_identity_composition() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "composition: \{Repr(error)}",
      )
  }
  let runnable = @composition.default_verification_runnable() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "runnable: \{Repr(error)}",
      )
  }
  if @contract.ar7v_target_identity != @fixed_target.fixed_npcap_target_identity ||
    host.config().filter_expression !=
    composition.operation_contract().capture_filter().canonical_bpf() {
    raise @verification_run.InvalidVerificationRequest(
      "identity operation contract and shared fixed host target differ",
    )
  }
  { host, run_configuration, composition, runnable, verifier }
}

///|
pub fn Ar7vTarget::config(self : Ar7vTarget) -> @native.NativeLinkSessionConfig {
  self.host.config()
}

///|
pub fn Ar7vTarget::facts(self : Ar7vTarget) -> @native.NativeNpcapBindingFacts {
  self.host.facts()
}

///|
pub fn Ar7vTarget::binding(
  self : Ar7vTarget,
) -> @runtime.ResolvedBackendBinding {
  self.host.binding()
}

///|
pub fn Ar7vTarget::catalog(self : Ar7vTarget) -> @runtime.BackendCatalog {
  self.host.catalog()
}

///|
pub fn Ar7vTarget::run_configuration(
  self : Ar7vTarget,
) -> @runtime.RunConfiguration {
  self.run_configuration
}

///|
pub fn Ar7vTarget::composition(
  self : Ar7vTarget,
) -> @composition.MoonEcatIdentityComposition {
  self.composition
}

///|
pub fn Ar7vTarget::operation_effects(
  self : Ar7vTarget,
) -> Array[@activation.OperationEffect] {
  self.composition.operation_effects()
}

///|
pub fn Ar7vTarget::runnable(self : Ar7vTarget) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn Ar7vTarget::dumpcap(self : Ar7vTarget) -> @pcapng.HostToolIdentity {
  self.host.dumpcap()
}

///|
pub fn Ar7vTarget::tshark(self : Ar7vTarget) -> @pcapng.HostToolIdentity {
  self.host.tshark()
}

///|
pub fn Ar7vTarget::verifier(self : Ar7vTarget) -> @pcapng.HostToolIdentity {
  self.verifier
}

///|
fn Ar7vTarget::reobserve(
  self : Ar7vTarget,
) -> Unit raise @verification_run.VerificationRunError {
  self.host.reobserve() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "fixed Npcap re-observation: \{Repr(error)}",
      )
  }
}

///|
pub fn Ar7vTarget::expected_scopes(
  self : Ar7vTarget,
) -> Array[@isoassurance.AssuranceScope] {
  let subject = self.runnable.pin().digest_hex()
  let operation_scope = self.composition.operation_contract().assurance_scopes()[0]
  [
    try! @isoassurance.AssuranceScope::new(
      subject~,
      operation=@contract.ar7v_link_scope_operation,
      environment=@contract.ar7v_target_identity,
    ),
    try! @isoassurance.AssuranceScope::new(
      subject~,
      operation=operation_scope,
      environment=@contract.ar7v_target_identity,
    ),
  ]
}

///|
fn ar7v_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
}

///|
fn ar7v_environment_bytes(
  facts : @native.NativeNpcapBindingFacts,
  composition : @composition.MoonEcatIdentityComposition,
  dumpcap : @pcapng.HostToolIdentity,
  tshark : @pcapng.HostToolIdentity,
  verifier : @pcapng.HostToolIdentity,
  reobserved_at_ns~ : Int64,
) -> Bytes {
  let builder = StringBuilder()
  for
    value in [
      "isochronon.ar7v.windows-npcap-environment.v1",
      @contract.ar7v_target_identity,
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
      dumpcap.absolute_path(),
      dumpcap.version(),
      dumpcap.sha256(),
      tshark.absolute_path(),
      tshark.version(),
      tshark.sha256(),
      verifier.absolute_path(),
      verifier.sha256(),
      composition.digest_hex(),
      composition.expected_topology().digest(),
      composition.policy().digest(),
      reobserved_at_ns.to_string(),
    ] {
    ar7v_field(builder, value)
  }
  @utf8.encode(builder.to_string())
}
