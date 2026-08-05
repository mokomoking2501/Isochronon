///|
test "AR7V environment evidence accepts the fixed host and UTC observation" {
  let evidence = Ar7vEnvironmentEvidence::parse(
    ar7v_environment_fixture("1785781427829804300"),
  )
  assert_eq(evidence.target_identity(), ar7v_target_identity)
  assert_eq(evidence.interface_index(), 14)
  assert_eq(evidence.current_mac(), "c8:ff:bf:03:53:af")
  assert_eq(evidence.verifier_sha256(), "a".repeat(64))
  assert_true(evidence.link_up())
  assert_eq(evidence.transmit_speed_bps(), 100_000_000L)
  assert_eq(
    evidence.capture_interface(),
    "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
  )
  assert_eq(evidence.expected_topology_digest(), "c".repeat(64))
  assert_eq(evidence.expected_policy_digest(), "d".repeat(64))
  assert_eq(evidence.reobserved_at_ns(), 1785781427829804300L)
}

///|
test "AR7M7 deadline and permit remain bounded and ordered" {
  assert_eq(ar7m7_safeop_run_deadline_ns, 30_000_000_000L)
  assert_eq(ar7m7_safeop_permit_ttl_ns, 35_000_000_000L)
  assert_eq(ar7m7_safeop_max_trace_events, 32_768)
  assert_eq(ar7m7_safeop_max_frames, 8192)
  assert_eq(ar7m7_safeop_max_evidence_events, 12_288)
  assert_true(ar7m7_safeop_permit_ttl_ns > ar7m7_safeop_run_deadline_ns)
}

///|
test "AR7V environment evidence preserves a fresh positive interface index" {
  let evidence = Ar7vEnvironmentEvidence::parse(
    ar7v_environment_fixture("1785781427829804300", interface_index="11"),
  )
  assert_eq(evidence.interface_index(), 11)
  assert_eq(evidence.verifier_sha256(), "a".repeat(64))
  for invalid in ["0", "01", "-1"] {
    try {
      let _ = Ar7vEnvironmentEvidence::parse(
        ar7v_environment_fixture("1785781427829804300", interface_index=invalid),
      )
    } catch {
      _ => ()
    } noraise {
      _ => fail("expected interface index rejection")
    }
  }
}

///|
test "AR7V environment evidence rejects monotonic uptime as persistent UTC" {
  try {
    let _ = Ar7vEnvironmentEvidence::parse(
      ar7v_environment_fixture("62995531000000"),
    )
  } catch {
    _ => ()
  } noraise {
    _ => fail("expected monotonic uptime rejection")
  }
}

///|
test "AR7V verifier decoder preserves a bounded assess rejection" {
  let response = @utf8.encode(
    ar7v_error_response_text("assess", "external evidence mismatch"),
  )
  try {
    let _ = decode_ar7v_assess_response(response)
  } catch {
    InvalidAr7vVerifierResponse(detail) =>
      assert_eq(detail, "verifier rejected: external evidence mismatch")
  } noraise {
    _ => fail("expected verifier rejection")
  }
}

///|
test "AR7M7 SafeOp environment preserves exact composition and operation pins" {
  let evidence = Ar7vSafeOpEnvironmentEvidence::parse(
    ar7m7_safeop_environment_fixture(),
  )
  assert_eq(evidence.target_identity(), ar7v_target_identity)
  assert_eq(evidence.interface_index(), 11)
  assert_eq(evidence.composition_digest(), "b".repeat(64))
  assert_eq(evidence.verification_target_digest(), "c".repeat(64))
  assert_eq(evidence.identity_policy_digest(), "d".repeat(64))
  assert_eq(evidence.binding_digest(), "e".repeat(64))
  assert_eq(evidence.profile_digest(), "f".repeat(64))
  assert_eq(evidence.operation_policy_digest(), "1".repeat(64))
  assert_eq(evidence.mapping_digest(), "2".repeat(64))
  try {
    let _ = Ar7vSafeOpEnvironmentEvidence::parse(
      ar7m7_safeop_environment_fixture(mapping_digest="z".repeat(64)),
    )
  } catch {
    _ => ()
  } noraise {
    _ => fail("expected SafeOp mapping digest rejection")
  }
}

///|
fn ar7v_environment_fixture(
  observed_at_ns : String,
  interface_index? : String = "14",
) -> Bytes {
  let builder = StringBuilder::new()
  for
    value in [
      "isochronon.ar7v.windows-npcap-environment.v1",
      ar7v_target_identity,
      "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
      "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
      "1689399716741120",
      interface_index,
      "c8:ff:bf:03:53:af",
      "c8:ff:bf:03:53:af",
      "6",
      "14",
      "1",
      "true",
      "100000000",
      "100000000",
      "C:\\Windows\\System32\\Npcap\\wpcap.dll",
      "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
      "C:\\Windows\\System32\\Npcap\\Packet.dll",
      "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
      "C:\\Program Files\\Wireshark\\dumpcap.exe",
      "4.6.3",
      "1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5",
      "C:\\Program Files\\Wireshark\\tshark.exe",
      "4.6.3",
      "c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703",
      ar7v_verifier_path,
      "a".repeat(64),
      "b".repeat(64),
      "c".repeat(64),
      "d".repeat(64),
      observed_at_ns,
    ] {
    let encoded = @utf8.encode(value)
    builder.write_string(encoded.length().to_string())
    builder.write_char(':')
    builder.write_string(value)
  }
  @utf8.encode(builder.to_string())
}

///|
fn ar7m7_safeop_environment_fixture(
  mapping_digest? : String = "2".repeat(64),
) -> Bytes {
  let builder = StringBuilder::new()
  for
    value in [
      ar7m7_safeop_environment_schema_id,
      ar7v_target_identity,
      "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
      "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
      "1689399716741120",
      "11",
      "c8:ff:bf:03:53:af",
      "c8:ff:bf:03:53:af",
      "6",
      "14",
      "1",
      "true",
      "100000000",
      "100000000",
      "C:\\Windows\\System32\\Npcap\\wpcap.dll",
      "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
      "C:\\Windows\\System32\\Npcap\\Packet.dll",
      "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
      "C:\\Program Files\\Wireshark\\dumpcap.exe",
      "4.6.3",
      "1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5",
      "C:\\Program Files\\Wireshark\\tshark.exe",
      "4.6.3",
      "c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703",
      ar7v_verifier_path,
      "a".repeat(64),
      "b".repeat(64),
      "c".repeat(64),
      "d".repeat(64),
      "e".repeat(64),
      "f".repeat(64),
      "1".repeat(64),
      mapping_digest,
      "1785781427829804300",
    ] {
    let encoded = @utf8.encode(value)
    builder.write_string(encoded.length().to_string())
    builder.write_char(':')
    builder.write_string(value)
  }
  @utf8.encode(builder.to_string())
}
