///|
fn main {
  if !@consumer.typed_client_contract_gate() {
    abort("external Workbench typed client gate failed")
  }
  println("workbench_typed_client_contract=PASS")
}
