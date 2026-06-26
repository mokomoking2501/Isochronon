///|
fn main {
  let args = @env.args()
  if args.length() >= 2 && args[1] == "m5-digest" {
    println(@wasm.p2p_digest_line(seed=parse_seed(args, default=42)))
    return
  }
  if args.length() >= 2 && args[1] == "m6-segment" {
    println(
      @sim.run_segment_toy(seed=parse_seed(args, default=42)).timeline_text(),
    )
    return
  }
  println("\{@lib.framework_name} / \{@lib.project_name}")
  println(@lib.m0_scope())
  println("packages:")
  for id in @lib.package_ids() {
    println("  - \{id}")
  }
}

///|
fn parse_seed(args : Array[String], default~ : Int) -> Int {
  for i in 0..<args.length() {
    if args[i] == "--seed" && i + 1 < args.length() {
      return parse_positive_int(args[i + 1], default~)
    }
  }
  default
}

///|
fn parse_positive_int(text : String, default~ : Int) -> Int {
  if text == "" {
    return default
  }
  let bytes = @utf8.encode(text)
  let mut value = 0
  for ch in bytes {
    if ch < b'0' || ch > b'9' {
      return default
    }
    value = value * 10 + ch.to_int() - b'0'.to_int()
  }
  value
}
