///|
pub struct Ar7vIndependentVerifierPort {
  priv tool : @pcapng.HostToolIdentity
  priv verifier_id : String
}

///|
pub fn Ar7vIndependentVerifierPort::new(
  tool : @pcapng.HostToolIdentity,
  verifier_id~ : String,
) -> Ar7vIndependentVerifierPort raise @verification_run.VerificationRunError {
  if tool.kind() != @pcapng.IndependentVerifierTool ||
    verifier_id.is_empty() ||
    verifier_id.length() > 128 {
    raise @verification_run.InvalidVerificationRequest(
      "AR7 verifier tool kind or identity",
    )
  }
  { tool, verifier_id }
}

///|
pub impl @verification_run.VerificationVerifierPort for Ar7vIndependentVerifierPort with fn assess(
  self,
  request,
  bundle,
) {
  if request.verifier_id() != self.verifier_id ||
    bundle.verifier_id() != self.verifier_id {
    raise @verification_run.VerifierRejected("AR7 verifier identity mismatch")
  }
  let output = ar7v_invoke_verifier(self.tool, "assess", bundle.digest_hex())
  @contract.decode_ar7v_assess_response(output) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "assess response: \{Repr(error)}",
      )
  }
}

///|
pub struct Ar7vIndependentClaimIssuerPort {
  priv tool : @pcapng.HostToolIdentity
  priv verifier_id : String
  priv trust : @isoassurance.VerifierTrustBundle
}

///|
pub fn Ar7vIndependentClaimIssuerPort::new(
  tool : @pcapng.HostToolIdentity,
  public_key : Bytes,
  verifier_id~ : String,
) -> Ar7vIndependentClaimIssuerPort raise @verification_run.VerificationRunError {
  if tool.kind() != @pcapng.IndependentVerifierTool ||
    verifier_id.is_empty() ||
    verifier_id.length() > 128 {
    raise @verification_run.InvalidVerificationRequest(
      "AR7 issuer tool kind or identity",
    )
  }
  let key = @isoassurance.VerifierKey::new(
    verifier_id~,
    key_id=@contract.ar7v_verifier_key_id,
    public_key~,
    trust=@isoassurance.AcceptedVerifierKey,
    valid_from_ns=0L,
    valid_until_ns=9_000_000_000_000_000_000L,
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "verifier key: \{Repr(error)}",
      )
  }
  let trust = @isoassurance.VerifierTrustBundle::new([key]) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "trust bundle: \{Repr(error)}",
      )
  }
  { tool, verifier_id, trust }
}

///|
pub impl @verification_run.VerificationClaimIssuerPort for Ar7vIndependentClaimIssuerPort with fn issue(
  self,
  request,
  _bundle,
  assessment,
) {
  if request.verifier_id() != self.verifier_id ||
    assessment.verifier_id() != self.verifier_id ||
    assessment.status() != @isoassurance.Passed {
    raise @verification_run.ClaimIssuerRejected(
      "AR7V assessment is not claim eligible",
    )
  }
  let output = ar7v_invoke_verifier(self.tool, "sign", assessment.digest_hex())
  let signed = @contract.decode_ar7v_sign_response(output) catch {
    error =>
      raise @verification_run.ClaimIssuerRejected(
        "sign response: \{Repr(error)}",
      )
  }
  let body = @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment~,
    key_id=signed.key_id(),
    issued_at_ns=signed.issued_at_ns(),
    expires_at_ns=signed.expires_at_ns(),
  ) catch {
    error =>
      raise @verification_run.ClaimIssuerRejected("claim body: \{Repr(error)}")
  }
  let claim = @isoassurance.VerificationClaim::new(
    body~,
    signature=signed.signature(),
  ) catch {
    error =>
      raise @verification_run.ClaimIssuerRejected("claim: \{Repr(error)}")
  }
  ignore(
    self.trust.verify_claim(claim, now_ns=signed.issued_at_ns()) catch {
      error =>
        raise @verification_run.ClaimIssuerRejected(
          "trust verification: \{Repr(error)}",
        )
    },
  )
  Some(claim)
}

///|
fn ar7v_invoke_verifier(
  tool : @pcapng.HostToolIdentity,
  action : String,
  digest : String,
) -> Bytes raise @verification_run.VerificationRunError {
  let process = @native_process.NativeHostProcessPort::new()
  let deadline = @clock.DomainInstant::new(
    domain=@clock.DomainId::new(name="native-monotonic"),
    ns=@native_process.host_process_now_ns() + 10_000_000_000L,
  )
  let argv = if action == "assess" { [action, tool.sha256()] } else { [action] }
  let request = @pcapng.HostProcessRequest::new(
    tool~,
    argv~,
    stdin=@utf8.encode(digest),
    stdout_limit=1024 * 1024,
    stderr_limit=64 * 1024,
    deadline~,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "verifier request: \{Repr(error)}",
      )
  }
  let id = @pcapng.HostProcessPort::spawn(process, request) catch {
    error =>
      raise @verification_run.VerifierRejected("verifier spawn: \{Repr(error)}")
  }
  let stdout : Array[Byte] = []
  let stderr : Array[Byte] = []
  while true {
    ar7v_append_process_bytes(
      stdout,
      ar7v_process_stdout(process, id, 64 * 1024),
      1024 * 1024,
    )
    ar7v_append_process_bytes(
      stderr,
      ar7v_process_stderr(process, id, 4096),
      64 * 1024,
    )
    match ar7v_process_wait(process, id, deadline) {
      Some(exit) => {
        ar7v_drain_process_output(process, id, deadline, stdout, stderr)
        guard ar7v_process_wait(process, id, deadline) is Some(final_exit) else {
          raise @verification_run.VerifierRejected(
            "verifier exit observation regressed",
          )
        }
        if exit.exit_code() != 0 || exit.timed_out() || !final_exit.succeeded() {
          raise @verification_run.VerifierRejected(
            "verifier process failed: exit=" +
            exit.exit_code().to_string() +
            ";final-exit=" +
            final_exit.exit_code().to_string() +
            ";stdout-complete=" +
            final_exit.stdout_complete().to_string() +
            ";stderr-complete=" +
            final_exit.stderr_complete().to_string() +
            ";stderr=" +
            @utf8.decode_lossy(Bytes::from_array(stderr)),
          )
        }
        return Bytes::from_array(stdout)
      }
      None => @native_process.host_process_pause_one_millisecond()
    }
  }
  raise @verification_run.VerifierRejected("verifier process loop terminated")
}

///|
fn ar7v_drain_process_output(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  deadline : @clock.DomainInstant,
  stdout : Array[Byte],
  stderr : Array[Byte],
) -> Unit raise @verification_run.VerificationRunError {
  for ;; {
    ar7v_append_process_bytes(
      stdout,
      ar7v_process_stdout(process, id, 64 * 1024),
      1024 * 1024,
    )
    ar7v_append_process_bytes(
      stderr,
      ar7v_process_stderr(process, id, 4096),
      64 * 1024,
    )
    match ar7v_process_wait(process, id, deadline) {
      Some(exit) if exit.stdout_complete() && exit.stderr_complete() => return
      _ => ()
    }
    if @native_process.host_process_now_ns() >= deadline.ns() {
      raise @verification_run.VerifierRejected("verifier output drain deadline")
    }
    @native_process.host_process_pause_one_millisecond()
  }
}

///|
fn ar7v_process_stdout(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  limit : Int,
) -> Bytes raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::read_stdout(process, id, limit) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "verifier stdout: \{Repr(error)}",
      )
  }
}

///|
fn ar7v_process_stderr(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  limit : Int,
) -> Bytes raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::read_stderr(process, id, limit) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "verifier stderr: \{Repr(error)}",
      )
  }
}

///|
fn ar7v_process_wait(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  deadline : @clock.DomainInstant,
) -> @pcapng.HostProcessExit? raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::wait(process, id, deadline) catch {
    error =>
      raise @verification_run.VerifierRejected("verifier wait: \{Repr(error)}")
  }
}

///|
fn ar7v_append_process_bytes(
  output : Array[Byte],
  chunk : Bytes,
  limit : Int,
) -> Unit raise @verification_run.VerificationRunError {
  if chunk.length() > limit - output.length() {
    raise @verification_run.VerifierRejected("verifier output exceeded bound")
  }
  for byte in chunk {
    output.push(byte)
  }
}
