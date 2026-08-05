///|
priv struct Ar7vFixedHostTarget {
  config : @native.NativeLinkSessionConfig
  facts : @native.NativeNpcapBindingFacts
  binding : @runtime.ResolvedBackendBinding
  catalog : @runtime.BackendCatalog
  run_configuration : @runtime.RunConfiguration
  dumpcap : @pcapng.HostToolIdentity
  tshark : @pcapng.HostToolIdentity
  verifier : @pcapng.HostToolIdentity
}

///|
pub struct Ar7vTarget {
  priv host : Ar7vFixedHostTarget
  priv composition : @composition.MoonEcatIdentityComposition
  priv runnable : @activation.RunnableRevision
}

///|
fn Ar7vFixedHostTarget::fixed(
  session_id~ : String,
  verifier_path~ : String,
  verifier_sha256~ : String,
) -> Ar7vFixedHostTarget raise @verification_run.VerificationRunError {
  let config = ar7v_fixed_config()
  let facts = ar7v_observe_fixed_facts(config)
  Ar7vFixedHostTarget::from_facts(
    session_id~,
    verifier_path~,
    verifier_sha256~,
    config,
    facts,
  )
}

///|
pub fn Ar7vTarget::fixed(
  session_id~ : String,
  verifier_path~ : String,
  verifier_sha256~ : String,
) -> Ar7vTarget raise @verification_run.VerificationRunError {
  ar7v_identity_target_from_host(
    Ar7vFixedHostTarget::fixed(session_id~, verifier_path~, verifier_sha256~),
  )
}

///|
fn ar7v_observe_fixed_facts(
  config : @native.NativeLinkSessionConfig,
) -> @native.NativeNpcapBindingFacts raise @verification_run.VerificationRunError {
  let loader = @native.NativeNpcapLoaderIdentity::new(
    wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "Npcap loader identity: \{Repr(error)}",
      )
  }
  @native.native_npcap_observe_binding_facts(config, loader) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "Npcap interface observation: \{Repr(error)}",
      )
  }
}

///|
fn ar7v_fixed_config() -> @native.NativeLinkSessionConfig {
  let base_config = @native.native_link_session_config(
    @native.NativeSessionNpcap,
  )
  let config : @native.NativeLinkSessionConfig = {
    ..base_config,
    interface_name: "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    ethertype: 0x88a4,
    promiscuous: true,
    snaplen: 65_535,
    open_timeout_ms: 100,
    receive_timeout_ms: 20,
    capture_buffer_octets: 4 * 1024 * 1024,
    immediate_mode: true,
    timestamp_type: 0,
    filter_expression: "ether proto 0x88a4 and not vlan",
    allow_live_open: true,
  }
  config
}

///|
fn Ar7vFixedHostTarget::from_facts(
  session_id~ : String,
  verifier_path~ : String,
  verifier_sha256~ : String,
  config : @native.NativeLinkSessionConfig,
  facts : @native.NativeNpcapBindingFacts,
) -> Ar7vFixedHostTarget raise @verification_run.VerificationRunError {
  if facts.npf_interface_name != config.interface_name ||
    facts.interface_guid != "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}" ||
    facts.interface_luid != "1689399716741120" ||
    facts.interface_index <= 0 ||
    facts.current_mac != "c8:ff:bf:03:53:af" ||
    facts.permanent_mac != "c8:ff:bf:03:53:af" ||
    facts.interface_type != 6 ||
    facts.physical_medium != 14 ||
    facts.media_connect_state != 1 ||
    !facts.link_up ||
    facts.transmit_speed_bps != 100_000_000L ||
    facts.receive_speed_bps != 100_000_000L ||
    facts.wpcap_path != "C:\\Windows\\System32\\Npcap\\wpcap.dll" ||
    facts.wpcap_sha256 !=
    "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678" ||
    facts.packet_path != "C:\\Windows\\System32\\Npcap\\Packet.dll" ||
    facts.packet_sha256 !=
    "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb" {
    raise @verification_run.InvalidVerificationRequest(
      "observed Npcap facts do not match the fixed AR7V target",
    )
  }
  let binding = @native.resolve_native_backend_binding(
    config,
    npcap=Some(facts),
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "binding: \{Repr(error)}",
      )
  }
  let catalog = @runtime.BackendCatalog::new([
    @native.native_backend_registration(@native.NativeSessionNpcap),
  ]) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "catalog: \{Repr(error)}",
      )
  }
  let run_configuration = @runtime.RunConfiguration::new(
    session_id~,
    generation=1L,
    backend_id=@runtime.BackendId::new("native.npcap"),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=true,
    backend_binding=Some(binding),
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "run config: \{Repr(error)}",
      )
  }
  let dumpcap = @pcapng.HostToolIdentity::windows_dumpcap(
    absolute_path="C:\\Program Files\\Wireshark\\dumpcap.exe",
    version="4.6.3",
    sha256="1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5",
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "dumpcap: \{Repr(error)}",
      )
  }
  let tshark = @pcapng.HostToolIdentity::windows_tshark(
    absolute_path="C:\\Program Files\\Wireshark\\tshark.exe",
    version="4.6.3",
    sha256="c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703",
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "tshark: \{Repr(error)}",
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
  {
    config,
    facts,
    binding,
    catalog,
    run_configuration,
    dumpcap,
    tshark,
    verifier,
  }
}

///|
fn ar7v_identity_target_from_host(
  host : Ar7vFixedHostTarget,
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
  if host.config.filter_expression !=
    composition.operation_contract().capture_filter().canonical_bpf() {
    raise @verification_run.InvalidVerificationRequest(
      "identity operation contract and fixed LinkSession filter differ",
    )
  }
  { host, composition, runnable }
}

///|
pub fn Ar7vTarget::config(self : Ar7vTarget) -> @native.NativeLinkSessionConfig {
  self.host.config
}

///|
pub fn Ar7vTarget::facts(self : Ar7vTarget) -> @native.NativeNpcapBindingFacts {
  self.host.facts
}

///|
pub fn Ar7vTarget::binding(
  self : Ar7vTarget,
) -> @runtime.ResolvedBackendBinding {
  self.host.binding
}

///|
pub fn Ar7vTarget::catalog(self : Ar7vTarget) -> @runtime.BackendCatalog {
  self.host.catalog
}

///|
pub fn Ar7vTarget::run_configuration(
  self : Ar7vTarget,
) -> @runtime.RunConfiguration {
  self.host.run_configuration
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
  self.host.dumpcap
}

///|
pub fn Ar7vTarget::tshark(self : Ar7vTarget) -> @pcapng.HostToolIdentity {
  self.host.tshark
}

///|
pub fn Ar7vTarget::verifier(self : Ar7vTarget) -> @pcapng.HostToolIdentity {
  self.host.verifier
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
  let builder = StringBuilder::new()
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
