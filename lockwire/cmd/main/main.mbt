///|
fn main {
  println("\{@lib.framework_name} / \{@lib.project_name}")
  println(@lib.m0_scope())
  println("packages:")
  for id in @lib.package_ids() {
    println("  - \{id}")
  }
}
