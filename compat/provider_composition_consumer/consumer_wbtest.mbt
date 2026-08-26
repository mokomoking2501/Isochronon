///|
test "external consumer resolves stack-owned MoonECAT identity composition" {
  let digests = stack_owned_moonecat_composition_contract()
  assert_eq(digests.length(), 8)
  for digest in digests {
    assert_eq(digest.length(), 64)
  }
}

///|
test "external consumer resolves one full-run plan across pre-run backends" {
  let digests = stack_owned_moonecat_full_run_contract()
  assert_eq(digests.length(), 15)
  for digest in digests {
    assert_eq(digest.length(), 64)
  }
}

///|
test "external consumer sees the shared fixed Npcap preflight vocabulary" {
  assert_eq(fixed_npcap_preflight_public_contract_shape(), [
    "windows-npcap.i226v-2", "ready", "rejected", "link-offline",
  ])
}

///|
test "external consumer runs the public no-live full-run CLI seam" {
  let digests = stack_owned_moonecat_full_run_fixture_contract()
  assert_eq(digests.length(), 6)
  for digest in digests {
    assert_eq(digest.length(), 64)
  }
}

///|
test "external consumer launches typed Workbench verification" {
  let digests = stack_owned_moonecat_workbench_verification_contract()
  assert_eq(digests.length(), 3)
  for digest in digests {
    assert_eq(digest.length(), 64)
  }
}

///|
test "external consumer executes only the selected offline runner" {
  assert_eq(provider_catalog_digest().length(), 64)
  assert_eq(default_offline_run_artifact_digest().length(), 64)
}
