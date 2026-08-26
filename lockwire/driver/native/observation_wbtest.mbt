///|
test "Npcap binding observation preserves a fresh canonical interface index" {
  let base_config = native_link_session_config(NativeSessionNpcap)
  let config : NativeLinkSessionConfig = {
    ..base_config,
    interface_name: "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
  }
  let loader = NativeNpcapLoaderIdentity::new(
    wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  )
  let canonical =
    #|{"schema":"lockwire.native-npcap-observation.v1","interface_guid":"{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}","interface_luid":"1689399716741120","interface_index":11,"current_mac":"c8:ff:bf:03:53:af","permanent_mac":"c8:ff:bf:03:53:af","interface_type":6,"physical_medium":14,"media_connect_state":1,"link_up":true,"transmit_speed_bps":"100000000","receive_speed_bps":"100000000"}
  let observation = decode_native_npcap_observation(
    config,
    loader,
    @utf8.encode(canonical),
  )
  assert_eq(observation.interface_index(), 11)
  assert_eq(observation.interface_luid(), "1689399716741120")
  assert_eq(observation.permanent_mac(), "c8:ff:bf:03:53:af")
  assert_true(observation.is_link_ready())
  let facts = observation.binding_facts(config)
  assert_eq(facts.interface_index, 11)
  let offline = decode_native_npcap_observation(
    config,
    loader,
    @utf8.encode(
      canonical
      .replace(old="\"media_connect_state\":1", new="\"media_connect_state\":2")
      .replace(old="\"link_up\":true", new="\"link_up\":false")
      .replace(
        old="\"transmit_speed_bps\":\"100000000\"",
        new="\"transmit_speed_bps\":\"0\"",
      )
      .replace(
        old="\"receive_speed_bps\":\"100000000\"",
        new="\"receive_speed_bps\":\"0\"",
      ),
    ),
  )
  assert_true(!offline.is_link_ready())
  try offline.binding_facts(config) catch {
    @runtime.InvalidIdentity("Npcap interface is not link ready") => ()
    error => fail("unexpected offline binding error: \{Repr(error)}")
  } noraise {
    _ => fail("expected offline binding rejection")
  }
  let invalid_values = [
    canonical + "\n",
    canonical.replace(old="\"interface_index\":11", new="\"interface_index\":0"),
    canonical.replace(
      old="{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
      new="{92A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    ),
  ]
  for invalid in invalid_values {
    try
      decode_native_npcap_observation(config, loader, @utf8.encode(invalid))
    catch {
      @runtime.InvalidIdentity(_) => ()
      _ => fail("unexpected observation rejection")
    } noraise {
      _ => fail("expected observation rejection")
    }
  }
}
