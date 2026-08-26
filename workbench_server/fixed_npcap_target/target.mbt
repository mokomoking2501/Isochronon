///|
pub(all) suberror FixedNpcapTargetError {
  InvalidFixedNpcapTarget(String)
} derive(Eq, Debug)

///|
pub let fixed_npcap_target_identity : String = "windows-npcap.i226v-2"

///|
let fixed_npcap_interface_name : String = "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}"

///|
let fixed_npcap_interface_guid : String = "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}"

///|
let fixed_npcap_interface_luid : String = "1689399716741120"

///|
let fixed_npcap_mac : String = "c8:ff:bf:03:53:af"

///|
let fixed_npcap_speed_bps : Int64 = 100_000_000L

///|
fn fixed_npcap_loader_identity() -> @native.NativeNpcapLoaderIdentity raise FixedNpcapTargetError {
  @native.NativeNpcapLoaderIdentity::new(
    wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  ) catch {
    error => raise InvalidFixedNpcapTarget("loader identity: \{Repr(error)}")
  }
}

///|
fn fixed_npcap_link_config() -> @native.NativeLinkSessionConfig {
  let base = @native.native_link_session_config(NativeSessionNpcap)
  {
    ..base,
    interface_name: fixed_npcap_interface_name,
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
}

///|
fn fixed_npcap_dumpcap_identity() -> @pcapng.HostToolIdentity raise FixedNpcapTargetError {
  @pcapng.HostToolIdentity::windows_dumpcap(
    absolute_path="C:\\Program Files\\Wireshark\\dumpcap.exe",
    version="4.6.3",
    sha256="1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5",
  ) catch {
    error => raise InvalidFixedNpcapTarget("dumpcap identity: \{Repr(error)}")
  }
}

///|
fn fixed_npcap_tshark_identity() -> @pcapng.HostToolIdentity raise FixedNpcapTargetError {
  @pcapng.HostToolIdentity::windows_tshark(
    absolute_path="C:\\Program Files\\Wireshark\\tshark.exe",
    version="4.6.3",
    sha256="c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703",
  ) catch {
    error => raise InvalidFixedNpcapTarget("tshark identity: \{Repr(error)}")
  }
}

///|
pub struct FixedNpcapHostTarget {
  priv config : @native.NativeLinkSessionConfig
  priv observation : @native.NativeNpcapInterfaceObservation
  priv facts : @native.NativeNpcapBindingFacts
  priv binding : @runtime.ResolvedBackendBinding
  priv catalog : @runtime.BackendCatalog
  priv dumpcap : @pcapng.HostToolIdentity
  priv tshark : @pcapng.HostToolIdentity
  priv preflight_digest : String
}

///|
fn FixedNpcapHostTarget::from_ready_observation(
  observation : @native.NativeNpcapInterfaceObservation,
  preflight_digest~ : String,
) -> FixedNpcapHostTarget raise FixedNpcapTargetError {
  let (config, facts, binding, catalog) = fixed_npcap_resolved_resources(
    observation,
  )
  {
    config,
    observation,
    facts,
    binding,
    catalog,
    dumpcap: fixed_npcap_dumpcap_identity(),
    tshark: fixed_npcap_tshark_identity(),
    preflight_digest,
  }
}

///|
fn fixed_npcap_resolved_resources(
  observation : @native.NativeNpcapInterfaceObservation,
) -> (
  @native.NativeLinkSessionConfig,
  @native.NativeNpcapBindingFacts,
  @runtime.ResolvedBackendBinding,
  @runtime.BackendCatalog,
) raise FixedNpcapTargetError {
  let config = fixed_npcap_link_config()
  let facts = observation.binding_facts(config) catch {
    error => raise InvalidFixedNpcapTarget("binding facts: \{Repr(error)}")
  }
  let binding = @native.resolve_native_backend_binding(
    config,
    npcap=Some(facts),
  ) catch {
    error => raise InvalidFixedNpcapTarget("resolved binding: \{Repr(error)}")
  }
  let catalog = @runtime.BackendCatalog::new([
    @native.native_backend_registration(NativeSessionNpcap),
  ]) catch {
    error => raise InvalidFixedNpcapTarget("backend catalog: \{Repr(error)}")
  }
  (config, facts, binding, catalog)
}

///|
fn fixed_npcap_resolved_digest_pair(
  observation : @native.NativeNpcapInterfaceObservation,
) -> (String, String) raise FixedNpcapTargetError {
  let (_, _, binding, catalog) = fixed_npcap_resolved_resources(observation)
  (binding.digest().to_hex(), catalog.digest().to_hex())
}

///|
fn fixed_npcap_observation_matches_identity(
  observation : @native.NativeNpcapInterfaceObservation,
) -> Bool {
  observation.npf_interface_name() == fixed_npcap_interface_name &&
  observation.interface_guid() == fixed_npcap_interface_guid &&
  observation.interface_luid() == fixed_npcap_interface_luid &&
  observation.current_mac() == fixed_npcap_mac &&
  observation.permanent_mac() == fixed_npcap_mac &&
  observation.interface_type() == 6 &&
  observation.physical_medium() == 14 &&
  observation.wpcap_path() == "C:\\Windows\\System32\\Npcap\\wpcap.dll" &&
  observation.wpcap_sha256() ==
  "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678" &&
  observation.packet_path() == "C:\\Windows\\System32\\Npcap\\Packet.dll" &&
  observation.packet_sha256() ==
  "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb"
}

///|
fn fixed_npcap_observation_has_exact_speed(
  observation : @native.NativeNpcapInterfaceObservation,
) -> Bool {
  observation.transmit_speed_bps() == fixed_npcap_speed_bps &&
  observation.receive_speed_bps() == fixed_npcap_speed_bps
}

///|
pub fn FixedNpcapHostTarget::config(
  self : FixedNpcapHostTarget,
) -> @native.NativeLinkSessionConfig {
  self.config
}

///|
pub fn FixedNpcapHostTarget::observation(
  self : FixedNpcapHostTarget,
) -> @native.NativeNpcapInterfaceObservation {
  self.observation
}

///|
pub fn FixedNpcapHostTarget::facts(
  self : FixedNpcapHostTarget,
) -> @native.NativeNpcapBindingFacts {
  self.facts
}

///|
pub fn FixedNpcapHostTarget::binding(
  self : FixedNpcapHostTarget,
) -> @runtime.ResolvedBackendBinding {
  self.binding
}

///|
pub fn FixedNpcapHostTarget::catalog(
  self : FixedNpcapHostTarget,
) -> @runtime.BackendCatalog {
  self.catalog
}

///|
pub fn FixedNpcapHostTarget::dumpcap(
  self : FixedNpcapHostTarget,
) -> @pcapng.HostToolIdentity {
  self.dumpcap
}

///|
pub fn FixedNpcapHostTarget::tshark(
  self : FixedNpcapHostTarget,
) -> @pcapng.HostToolIdentity {
  self.tshark
}

///|
pub fn FixedNpcapHostTarget::preflight_digest(
  self : FixedNpcapHostTarget,
) -> String {
  self.preflight_digest
}

///|
pub fn FixedNpcapHostTarget::run_configuration(
  self : FixedNpcapHostTarget,
  session_id~ : String,
) -> @runtime.RunConfiguration raise FixedNpcapTargetError {
  @runtime.RunConfiguration::new(
    session_id~,
    generation=1L,
    backend_id=@runtime.BackendId::new("native.npcap"),
    catalog=self.catalog,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=true,
    backend_binding=Some(self.binding),
  ) catch {
    error => raise InvalidFixedNpcapTarget("run configuration: \{Repr(error)}")
  }
}

///|
/// Repeat the exact Windows row comparison immediately before a caller opens
/// the backend. This still does not open Npcap.
pub fn FixedNpcapHostTarget::reobserve(
  self : FixedNpcapHostTarget,
) -> Unit raise FixedNpcapTargetError {
  @native.native_npcap_reobserve_binding(self.config, self.facts) catch {
    error =>
      raise InvalidFixedNpcapTarget("interface re-observation: \{Repr(error)}")
  }
  let report = @native.native_npcap_resolved_interface_list_report(
    fixed_npcap_loader_identity(),
  )
  if !report.passes_no_live_boundary() ||
    !report.npcap_runtime_available ||
    !report.interface_listing_supported ||
    !report.interfaces.any(item => item.name == self.facts.npf_interface_name) {
    raise InvalidFixedNpcapTarget(
      "resolved Npcap target disappeared before live open",
    )
  }
}
