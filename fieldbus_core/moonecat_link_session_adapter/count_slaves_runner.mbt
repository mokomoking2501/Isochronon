///|
/// The only B7 runner entry that directly invokes MoonECAT protocol semantics.

///|
pub(all) enum CountSlavesRunStatus {
  CountSlavesPassed
  CountSlavesTimedOut
  CountSlavesFailed(String)
} derive(Eq, Debug)

///|
pub(all) struct CountSlavesRunReport {
  backend_id : String
  epoch_id : Int64
  status : CountSlavesRunStatus
  slave_count : Int
  io_fact_count : Int
  fault_fact_count : Int
  live_fault_fact_count : Int
  deadline : ProviderDeadlineReport
  artifact : @trace.SessionTraceArtifact
}

///|
pub fn CountSlavesRunReport::passes(self : CountSlavesRunReport) -> Bool {
  self.status is CountSlavesPassed &&
  self.slave_count == 1 &&
  self.io_fact_count >= 4 &&
  self.deadline.passes() &&
  self.artifact.is_complete()
}

///|
pub fn run_count_slaves(
  nic : LinkSessionNic,
  timeout_ns? : Int64 = 1_000_000L,
) -> CountSlavesRunReport raise Error {
  let result : Result[Int, @hal.EcError] = Result::Ok(
    @protocol.count_slaves(nic, @hal.Duration(timeout_ns)),
  ) catch {
    error => Result::Err(error)
  }
  let status = match result {
    Ok(_) => CountSlavesPassed
    Err(@hal.EcError::RecvTimeout) => CountSlavesTimedOut
    Err(error) => CountSlavesFailed(@debug.to_string(error))
  }
  let slave_count = result.unwrap_or(0)
  let artifact = nic.finish()
  {
    backend_id: nic.backend_id(),
    epoch_id: nic.epoch_id(),
    status,
    slave_count,
    io_fact_count: nic.io_fact_count(),
    fault_fact_count: nic.fault_fact_count(),
    live_fault_fact_count: nic.live_fault_fact_count(),
    deadline: nic.deadline_report(),
    artifact,
  }
}
