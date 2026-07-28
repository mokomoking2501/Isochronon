///|
fn main {
  evidence_main() catch {
    error => abort(@debug.to_string(error))
  }
}

///|
fn evidence_main() -> Unit raise Error {
  let sim = @adapter.run_count_slaves(@adapter.LinkSessionNic::sim_one_slave())
  let replay = @adapter.run_count_slaves(
    @adapter.LinkSessionNic::strict_replay(sim.artifact),
  )
  let fault = @adapter.run_count_slaves(
    @adapter.LinkSessionNic::sim_one_slave(fault_drop_rx=true),
  )
  let pcapng = sim.artifact.to_session_pcapng()
  println("schema=fieldbus-core.moonecat-count-slaves-evidence.v1")
  println("sim_slave_count=" + sim.slave_count.to_string())
  println("sim_status=" + count_status_text(sim.status))
  println("replay_slave_count=" + replay.slave_count.to_string())
  println("replay_status=" + count_status_text(replay.status))
  println("fault_status=" + count_status_text(fault.status))
  println("fault_fact_count=" + fault.fault_fact_count.to_string())
  println("live_fault_fact_count=" + fault.live_fault_fact_count.to_string())
  println(
    "deadline_conversion_count=" + fault.deadline.conversion_count.to_string(),
  )
  println("deadline_renewed=" + fault.deadline.renewed.to_string())
  println(
    "deadline_budget_expanded=" + fault.deadline.budget_expanded.to_string(),
  )
  println("pcapng_octets=" + pcapng.length().to_string())
  println("pcapng_hex=" + evidence_bytes_to_hex(pcapng))
}

///|
fn count_status_text(status : @adapter.CountSlavesRunStatus) -> String {
  match status {
    @adapter.CountSlavesPassed => "passed"
    @adapter.CountSlavesTimedOut => "timed-out"
    @adapter.CountSlavesFailed(message) => "failed:" + message
  }
}

///|
fn evidence_bytes_to_hex(bytes : Bytes) -> String {
  let out = StringBuilder::new(size_hint=bytes.length() * 2)
  for byte in bytes {
    let value = byte.to_int()
    out.write_char(evidence_hex_digit((value >> 4) & 0x0f))
    out.write_char(evidence_hex_digit(value & 0x0f))
  }
  out.to_string()
}

///|
fn evidence_hex_digit(value : Int) -> Char {
  if value < 10 {
    (b'0'.to_int() + value).to_byte().to_char()
  } else {
    (b'a'.to_int() + value - 10).to_byte().to_char()
  }
}
