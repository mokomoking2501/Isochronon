///|
fn main {
  let args = @env.args()
  if args.length() >= 2 && args[1] == "m5-digest" {
    println(@wasm.p2p_digest_line(seed=parse_seed(args, default=42)))
    return
  }
  if args.length() >= 2 && args[1] == "cl7-pcapng-hex" {
    let seed = parse_seed(args, default=42)
    let bytes = @wasm.p2p_trace_log(seed~, backend=@core.SimNative).to_pcapng(
      seed~,
    )
    println(bytes_to_hex(bytes))
    return
  }
  if args.length() >= 2 && args[1] == "m6-segment" {
    println(
      @sim.run_segment_toy(seed=parse_seed(args, default=42)).timeline_text(),
    )
    return
  }
  if args.length() >= 2 && args[1] == "k1-partition-heal" {
    println(
      @sim.run_fabric_partition_heal(seed=parse_seed(args, default=42))
      .timeline_text(),
    )
    return
  }
  println("\{@lib.framework_name} / \{@lib.project_name}")
  println(@lib.m0_scope())
  println("packages:")
  for id in @lib.package_ids() {
    println("  - \{id}")
  }
  println("commands:")
  println("  - m5-digest --seed N")
  println("  - m6-segment --seed N")
  println("  - k1-partition-heal --seed N")
  println("  - cl7-pcapng-hex --seed N")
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

///|
fn bytes_to_hex(bytes : Bytes) -> String {
  let buf = StringBuilder::new()
  for byte in bytes {
    let value = byte.to_int()
    buf.write_char(hex_digit(value / 16))
    buf.write_char(hex_digit(value % 16))
  }
  buf.to_string()
}

///|
fn hex_digit(value : Int) -> Char {
  if value < 10 {
    (b'0'.to_int() + value).to_byte().to_char()
  } else {
    (b'a'.to_int() + value - 10).to_byte().to_char()
  }
}
