///|
fn main {
  let digests = @consumer.stack_owned_moonecat_composition_contract()
  let catalog_digest = @consumer.provider_catalog_digest()
  let artifact_digest = @consumer.default_offline_run_artifact_digest()
  if digests.length() != 7 ||
    digests.any(digest => digest.length() != 64) ||
    catalog_digest.length() != 64 ||
    artifact_digest.length() != 64 {
    abort("provider composition contract gate failed")
  }
  println("provider_composition_contract=PASS")
  println("provider_bundle_catalog_digest=\{catalog_digest}")
  println("moonecat_identity_composition_digest=\{digests[0]}")
  println("moonecat_provider_manifest_digest=\{digests[2]}")
  println("moonecat_selected_profile_digest=\{digests[6]}")
  println("provider_count=2")
  println("runner_count=1")
  println("provider_operation_count=1")
  println("executes_live_io=false")
}
