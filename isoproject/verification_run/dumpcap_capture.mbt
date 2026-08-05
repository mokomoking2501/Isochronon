///|
struct DumpcapCaptureState {
  identity : String
  process_id : @pcapng.HostProcessId
  parser : @pcapng.PcapngStreamParser
  raw_bytes : Array[Byte]
  stderr_bytes : Array[Byte]
  capture_deadline : @clock.DomainInstant
  process_deadline : @clock.DomainInstant
  mut finished : Bool
}

///|
let dumpcap_finalize_grace_ns : Int64 = 5_000_000_000L

///|
fn dumpcap_process_deadline(
  clock_domain : @clock.DomainId,
  capture_deadline_ns : Int64,
) -> @clock.DomainInstant raise VerificationRunError {
  if capture_deadline_ns > 9223372036854775807L - dumpcap_finalize_grace_ns {
    raise StageRejected(CaptureStartStage, "capture finalize deadline overflow")
  }
  @clock.DomainInstant::new(
    domain=clock_domain,
    ns=capture_deadline_ns + dumpcap_finalize_grace_ns,
  )
}

///|
/// Protocol-neutral dumpcap lifecycle adapter. It consumes only the fixed
/// DumpcapCapturePlan and HostProcessPort; it does not decode packet payloads.
pub struct DumpcapVerificationCapturePort[P] {
  priv process_port : P
  priv plan : @pcapng.DumpcapCapturePlan
  priv clock_domain : @clock.DomainId
  priv now_ns : () -> Int64
  priv pause_one_millisecond : () -> Unit
  priv states : Array[DumpcapCaptureState]
}

///|
pub fn[P] DumpcapVerificationCapturePort::new(
  process_port~ : P,
  plan~ : @pcapng.DumpcapCapturePlan,
  clock_domain~ : @clock.DomainId,
  now_ns~ : () -> Int64,
  pause_one_millisecond~ : () -> Unit,
) -> DumpcapVerificationCapturePort[P] {
  {
    process_port,
    plan,
    clock_domain,
    now_ns,
    pause_one_millisecond,
    states: [],
  }
}

///|
pub impl[P : @pcapng.HostProcessPort] VerificationCapturePort for DumpcapVerificationCapturePort[
  P,
] with fn start(self, request, _lease) {
  let capture_deadline = @clock.DomainInstant::new(
    domain=self.clock_domain,
    ns=request.deadline_ns(),
  )
  let process_deadline = dumpcap_process_deadline(
    self.clock_domain,
    request.deadline_ns(),
  )
  let process_id = @pcapng.HostProcessPort::spawn(
    self.process_port,
    self.plan.request(process_deadline) catch {
      error => raise StageRejected(CaptureStartStage, "\{Repr(error)}")
    },
  ) catch {
    error => raise StageRejected(CaptureStartStage, "\{Repr(error)}")
  }
  let identity = "dumpcap-" + process_id.value().to_string()
  self.states.push({
    identity,
    process_id,
    parser: @pcapng.PcapngStreamParser::new(self.plan.policy()),
    raw_bytes: [],
    stderr_bytes: [],
    capture_deadline,
    process_deadline,
    finished: false,
  })
  VerificationCaptureHandle::new(identity)
}

///|
pub impl[P : @pcapng.HostProcessPort] VerificationCapturePort for DumpcapVerificationCapturePort[
  P,
] with fn await_ready(self, handle, deadline_ns) {
  let state = self.find(handle)
  if state.capture_deadline.ns != deadline_ns {
    raise StageRejected(CaptureReadyStage, "capture deadline changed")
  }
  while !state.parser.is_ready() {
    self.read_available(state, CaptureReadyStage)
    if state.parser.is_ready() {
      return
    }
    let observed = @pcapng.HostProcessPort::wait(
      self.process_port,
      state.process_id,
      state.capture_deadline,
    ) catch {
      error => raise StageRejected(CaptureReadyStage, "\{Repr(error)}")
    }
    match observed {
      Some(_) => {
        self.read_available(state, CaptureReadyStage)
        raise StageRejected(
          CaptureReadyStage,
          "dumpcap exited before target pcapng interface became ready",
        )
      }
      None => ()
    }
    if (self.now_ns)() >= state.capture_deadline.ns {
      ignore(
        @pcapng.HostProcessPort::terminate(self.process_port, state.process_id) catch {
          _ => ()
        },
      )
      raise StageRejected(CaptureReadyStage, "capture readiness deadline")
    }
    (self.pause_one_millisecond)()
  }
}

///|
pub impl[P : @pcapng.HostProcessPort] VerificationCapturePort for DumpcapVerificationCapturePort[
  P,
] with fn finish(self, handle) {
  let state = self.find(handle)
  if state.finished {
    raise StageRejected(CaptureFinalizeStage, "capture already finalized")
  }
  while true {
    self.read_available(state, CaptureFinalizeStage)
    let observed = @pcapng.HostProcessPort::wait(
      self.process_port,
      state.process_id,
      state.process_deadline,
    ) catch {
      error => raise StageRejected(CaptureFinalizeStage, "\{Repr(error)}")
    }
    match observed {
      Some(exit) => {
        self.drain_after_exit(state, CaptureFinalizeStage)
        let final_observed = @pcapng.HostProcessPort::wait(
          self.process_port,
          state.process_id,
          state.process_deadline,
        ) catch {
          error => raise StageRejected(CaptureFinalizeStage, "\{Repr(error)}")
        }
        guard final_observed is Some(final_exit) else {
          raise StageRejected(
            CaptureFinalizeStage,
            "dumpcap exit observation regressed after output drain",
          )
        }
        if exit.exit_code() != 0 ||
          exit.timed_out() ||
          exit.exit_code() != final_exit.exit_code() ||
          exit.timed_out() != final_exit.timed_out() ||
          !final_exit.succeeded() {
          raise StageRejected(
            CaptureFinalizeStage,
            "dumpcap did not exit with complete bounded stdout/stderr: " +
            self.stderr_text(state),
          )
        }
        let artifact = state.parser.finish() catch {
          error => raise StageRejected(CaptureFinalizeStage, "\{Repr(error)}")
        }
        state.finished = true
        return VerificationEvidenceArtifact::from_content_address(
          owner="lockwire.capture.pcapng",
          schema_id="lockwire.pcapng-capture.v1",
          content_digest=artifact.digest_hex(),
          canonical_bytes=artifact.raw_bytes(),
        )
      }
      None => ()
    }
    if (self.now_ns)() >= state.process_deadline.ns {
      ignore(
        @pcapng.HostProcessPort::terminate(self.process_port, state.process_id) catch {
          _ => ()
        },
      )
      raise StageRejected(CaptureFinalizeStage, "capture finalize deadline")
    }
    (self.pause_one_millisecond)()
  }
  raise StageRejected(CaptureFinalizeStage, "capture loop terminated")
}

///|
fn[P : @pcapng.HostProcessPort] DumpcapVerificationCapturePort::drain_after_exit(
  self : DumpcapVerificationCapturePort[P],
  state : DumpcapCaptureState,
  stage : VerificationRunStage,
) -> Unit raise VerificationRunError {
  for ;; {
    self.read_available(state, stage)
    let observed = @pcapng.HostProcessPort::wait(
      self.process_port,
      state.process_id,
      state.process_deadline,
    ) catch {
      error => raise StageRejected(stage, "\{Repr(error)}")
    }
    match observed {
      Some(exit) if exit.stdout_complete() && exit.stderr_complete() => return
      _ => ()
    }
    if (self.now_ns)() >= state.process_deadline.ns {
      raise StageRejected(stage, "capture output drain deadline")
    }
    (self.pause_one_millisecond)()
  }
}

///|
pub impl[P : @pcapng.HostProcessPort] VerificationCapturePort for DumpcapVerificationCapturePort[
  P,
] with fn abort(self, handle) {
  let state = self.find(handle)
  if !state.finished {
    @pcapng.HostProcessPort::terminate(self.process_port, state.process_id) catch {
      error => raise StageRejected(CaptureFinalizeStage, "\{Repr(error)}")
    }
    self.read_available(state, CaptureFinalizeStage)
    state.finished = true
  }
  if state.raw_bytes.is_empty() {
    None
  } else {
    Some(
      VerificationEvidenceArtifact::new(
        owner="lockwire.capture.partial",
        schema_id="lockwire.pcapng-partial.v1",
        canonical_bytes=Bytes::from_array(state.raw_bytes),
      ),
    )
  }
}

///|
fn[P] DumpcapVerificationCapturePort::find(
  self : DumpcapVerificationCapturePort[P],
  handle : VerificationCaptureHandle,
) -> DumpcapCaptureState raise VerificationRunError {
  for state in self.states {
    if state.identity == handle.identity() {
      return state
    }
  }
  raise StageRejected(CaptureFinalizeStage, "capture handle is unknown")
}

///|
fn[P : @pcapng.HostProcessPort] DumpcapVerificationCapturePort::read_available(
  self : DumpcapVerificationCapturePort[P],
  state : DumpcapCaptureState,
  stage : VerificationRunStage,
) -> Unit raise VerificationRunError {
  while true {
    let chunk = @pcapng.HostProcessPort::read_stdout(
      self.process_port,
      state.process_id,
      64 * 1024,
    ) catch {
      error => raise StageRejected(stage, "\{Repr(error)}")
    }
    if chunk.is_empty() {
      break
    }
    for byte in chunk {
      state.raw_bytes.push(byte)
    }
    state.parser.push(chunk) catch {
      error => raise StageRejected(stage, "\{Repr(error)}")
    }
  }
  while true {
    let chunk = @pcapng.HostProcessPort::read_stderr(
      self.process_port,
      state.process_id,
      4096,
    ) catch {
      error => raise StageRejected(stage, "\{Repr(error)}")
    }
    if chunk.is_empty() {
      break
    }
    if chunk.length() > 64 * 1024 - state.stderr_bytes.length() {
      raise StageRejected(stage, "dumpcap stderr exceeds bound")
    }
    for byte in chunk {
      state.stderr_bytes.push(byte)
    }
  }
}

///|
fn[P] DumpcapVerificationCapturePort::stderr_text(
  _self : DumpcapVerificationCapturePort[P],
  state : DumpcapCaptureState,
) -> String {
  if state.stderr_bytes.is_empty() {
    "no-stderr"
  } else {
    @utf8.decode_lossy(Bytes::from_array(state.stderr_bytes))
  }
}
