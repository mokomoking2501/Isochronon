///|
fn main {
  let report = @plugin_smoke.run_plugin_call_chain_smoke()
  println(
    report.provider_id +
    "|" +
    report.medium_family +
    "|" +
    report.diagnostic_label,
  )
}
