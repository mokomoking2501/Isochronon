///|
fn main {
  let matrix = @consumer.run_moonecat_backend_matrix()
  let profinet_digest = @consumer.run_profinet_offline_from_multi_protocol_project()
  let count = @consumer.run_count_slaves_commissioning_action()
  if matrix.length() != 4 ||
    profinet_digest.length() != 64 ||
    count != 0 ||
    !@consumer.provider_catalog_digest_is_order_independent() {
    abort("provider composition contract gate failed")
  }
  println("provider_composition_contract=PASS")
  println(
    "provider_bundle_catalog_digest=\{@consumer.provider_catalog_digest()}",
  )
  println("provider_count=3")
  println("runner_count=2")
  println("commissioning_action_count=1")
  println("executes_live_io=false")
}
