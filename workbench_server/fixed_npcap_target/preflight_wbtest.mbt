///|
fn fixed_npcap_test_observation(
  interface_name? : String = fixed_npcap_interface_name,
  interface_guid? : String = fixed_npcap_interface_guid,
  media_connect_state? : Int = 1,
  link_up? : Bool = true,
  speed_bps? : Int64 = fixed_npcap_speed_bps,
) -> @native.NativeNpcapInterfaceObservation {
  try! @native.NativeNpcapInterfaceObservation::new(
    npf_interface_name=interface_name,
    interface_guid~,
    interface_luid=fixed_npcap_interface_luid,
    interface_index=10,
    current_mac=fixed_npcap_mac,
    permanent_mac=fixed_npcap_mac,
    interface_type=6,
    physical_medium=14,
    media_connect_state~,
    link_up~,
    transmit_speed_bps=speed_bps,
    receive_speed_bps=speed_bps,
    fixed_npcap_loader_identity(),
  )
}

///|
test "fixed Npcap preflight ready artifact closes host resources without open" {
  let result = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=123_456L,
    loader_verified=true,
    interface_listed=true,
    interface_count=27,
    listing_digest=456,
    observation=Some(fixed_npcap_test_observation()),
    dumpcap_verified=true,
    tshark_verified=true,
  )
  assert_true(result.is_ready())
  let artifact = result.artifact()
  assert_true(artifact.status() == FixedNpcapPreflightReady)
  assert_true(artifact.issues().is_empty())
  assert_true(artifact.passes_no_open_boundary())
  assert_eq(artifact.binding_digest().unwrap().length(), 64)
  assert_eq(artifact.catalog_digest().unwrap().length(), 64)
  assert_eq(artifact.digest_hex().length(), 64)
  let bytes = artifact.canonical_bytes()
  assert_eq(bytes, artifact.canonical_bytes())
  let reopened = try! FixedNpcapPreflightArtifact::from_canonical_bytes(bytes)
  assert_eq(reopened.digest_hex(), artifact.digest_hex())
  assert_eq(reopened.canonical_json(), artifact.canonical_json())
  inspect(
    artifact.digest_hex(),
    content=(
      #|17cb672e7f54ccac404737fe358594d459fac802a7cf904b9c146b6d648b807c
    ),
  )
  let issues = artifact.issues()
  issues.push(LinkOffline)
  assert_true(artifact.issues().is_empty())
  guard result.target() is Some(target) else {
    fail("ready preflight did not create a target")
  }
  assert_eq(target.preflight_digest(), artifact.digest_hex())
  assert_eq(target.facts().interface_index, 10)
  assert_eq(
    target.config().filter_expression,
    "ether proto 0x88a4 and not vlan",
  )
  assert_eq(
    target.binding().digest().to_hex(),
    artifact.binding_digest().unwrap(),
  )
  assert_eq(
    target.catalog().digest().to_hex(),
    artifact.catalog_digest().unwrap(),
  )
  assert_eq(target.dumpcap().version(), "4.6.3")
  assert_eq(target.tshark().version(), "4.6.3")
  assert_eq(artifact.declared_config().ethertype, 0x88a4)
  assert_eq(artifact.loader_identity().wpcap_path(), target.facts().wpcap_path)
  assert_eq(artifact.dumpcap_identity().sha256(), target.dumpcap().sha256())
  assert_eq(artifact.tshark_identity().sha256(), target.tshark().sha256())
  let first = try! target.run_configuration(session_id="v1b-a")
  let second = try! target.run_configuration(session_id="v1b-b")
  assert_true(first.digest().to_hex() != second.digest().to_hex())
  assert_eq(
    first.backend_binding().digest().to_hex(),
    target.binding().digest().to_hex(),
  )
  let json = artifact.canonical_json()
  assert_true(json.contains("\"status\":\"ready\""))
  assert_true(json.contains("\"adapter_opened\":false"))
  assert_true(json.contains("\"capture_started\":false"))
  assert_true(json.contains("\"frames_transmitted\":false"))
  assert_true(json.contains("\"live_evidence\":false"))
  assert_true(json.contains("\"ethertype\":34980"))
  assert_true(json.contains("\"dumpcap_version\":\"4.6.3\""))
  let trailing = bytes.to_array()
  trailing.push(b'x')
  try
    FixedNpcapPreflightArtifact::from_canonical_bytes(
      Bytes::from_array(trailing),
    )
  catch {
    InvalidFixedNpcapTarget(_) => ()
  } noraise {
    _ => fail("preflight artifact accepted trailing bytes")
  }
  let spoofed = bytes.to_array()
  let ready = @utf8.encode("ready")
  let mut ready_start = -1
  for index in 0..<(spoofed.length() - ready.length() + 1) {
    let mut matched = true
    for offset in 0..<ready.length() {
      if spoofed[index + offset] != ready[offset] {
        matched = false
      }
    }
    if matched {
      ready_start = index
      break
    }
  }
  assert_true(ready_start >= 0)
  spoofed[ready_start] = b'x'
  try
    FixedNpcapPreflightArtifact::from_canonical_bytes(
      Bytes::from_array(spoofed),
    )
  catch {
    InvalidFixedNpcapTarget(_) => ()
  } noraise {
    _ => fail("preflight artifact accepted spoofed status bytes")
  }
}

///|
test "fixed Npcap preflight preserves typed offline and drift rejections" {
  let offline = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=200L,
    loader_verified=true,
    interface_listed=true,
    interface_count=27,
    listing_digest=456,
    observation=Some(
      fixed_npcap_test_observation(
        media_connect_state=2,
        link_up=false,
        speed_bps=0L,
      ),
    ),
    dumpcap_verified=true,
    tshark_verified=true,
  )
  assert_true(!offline.is_ready())
  assert_eq(offline.artifact().issues(), [LinkOffline])
  assert_eq(
    try! FixedNpcapPreflightArtifact::from_canonical_bytes(
      offline.artifact().canonical_bytes(),
    ).digest_hex(),
    offline.artifact().digest_hex(),
  )
  assert_true(offline.target() is None)
  assert_true(offline.artifact().binding_digest() is None)
  assert_true(offline.artifact().passes_no_open_boundary())

  let wrong_guid = "{92A62AE6-53AD-431E-8283-4E7F3F2CE4B3}"
  let wrong_name = "\\Device\\NPF_" + wrong_guid
  let drift = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=201L,
    loader_verified=true,
    interface_listed=true,
    interface_count=27,
    listing_digest=456,
    observation=Some(
      fixed_npcap_test_observation(
        interface_name=wrong_name,
        interface_guid=wrong_guid,
      ),
    ),
    dumpcap_verified=true,
    tshark_verified=true,
  )
  assert_eq(drift.artifact().issues(), [TargetIdentityMismatch])

  let speed = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=202L,
    loader_verified=true,
    interface_listed=true,
    interface_count=27,
    listing_digest=456,
    observation=Some(fixed_npcap_test_observation(speed_bps=1_000_000_000L)),
    dumpcap_verified=true,
    tshark_verified=true,
  )
  assert_eq(speed.artifact().issues(), [LinkSpeedMismatch])

  let invalid_inventory = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=203L,
    loader_verified=true,
    interface_listed=true,
    interface_count=0,
    listing_digest=-1,
    observation=Some(fixed_npcap_test_observation()),
    dumpcap_verified=true,
    tshark_verified=true,
  )
  assert_eq(invalid_inventory.artifact().issues(), [InventoryRejected])

  let unavailable = try! fixed_npcap_preflight_from_observation(
    observed_at_ns=-1L,
    loader_verified=false,
    interface_listed=false,
    interface_count=0,
    listing_digest=0,
    observation=None,
    dumpcap_verified=false,
    tshark_verified=false,
  )
  assert_eq(unavailable.artifact().issues().map(issue => issue.label()), [
    "dumpcap-identity-mismatch", "interface-not-listed", "loader-rejected", "observation-unavailable",
    "tshark-identity-mismatch", "unsupported-platform",
  ])
  assert_true(unavailable.artifact().passes_no_open_boundary())
}
