///|
struct ScriptedHostProcessPort {
  stdout : Bytes
  mut stdout_read : Bool
  mut terminated : Bool
  mut spawn_deadline_ns : Int64
  wait_deadlines : Array[Int64]
}

///|
impl @pcapng.HostProcessPort for ScriptedHostProcessPort with fn spawn(
  self,
  request,
) {
  self.spawn_deadline_ns = request.deadline().ns
  @pcapng.HostProcessId::new(1L)
}

///|
impl @pcapng.HostProcessPort for ScriptedHostProcessPort with fn read_stdout(
  self,
  _id,
  _limit,
) {
  if self.stdout_read {
    b""
  } else {
    self.stdout_read = true
    self.stdout
  }
}

///|
impl @pcapng.HostProcessPort for ScriptedHostProcessPort with fn read_stderr(
  _self,
  _id,
  _limit,
) {
  b""
}

///|
impl @pcapng.HostProcessPort for ScriptedHostProcessPort with fn wait(
  self,
  _id,
  deadline,
) {
  self.wait_deadlines.push(deadline.ns)
  Some(
    @pcapng.HostProcessExit::new(
      exit_code=0,
      timed_out=false,
      stdout_complete=true,
      stderr_complete=true,
    ),
  )
}

///|
impl @pcapng.HostProcessPort for ScriptedHostProcessPort with fn terminate(
  self,
  _id,
) {
  self.terminated = true
}

///|
test "dumpcap capture port waits for exact IDB and returns owner-addressed pcapng" {
  let interface_name = "\\Device\\NPF_{11111111-2222-3333-4444-555555555555}"
  let capture = verification_pcapng_fixture(interface_name)
  let process : ScriptedHostProcessPort = {
    stdout: capture,
    stdout_read: false,
    terminated: false,
    spawn_deadline_ns: 0L,
    wait_deadlines: [],
  }
  let policy = try! @pcapng.PcapngCapturePolicy::verification_target(
    interface_name,
  )
  let port = DumpcapVerificationCapturePort::new(
    process_port=process,
    plan=verification_dumpcap_plan(policy),
    clock_domain=@clock.DomainId::new(name="fixture-clock"),
    now_ns=fn() { 1L },
    pause_one_millisecond=fn() { () },
  )
  let request = verification_test_request(nonce="dumpcap-port-session")
  let handle = try! VerificationCapturePort::start(
    port,
    request,
    VerificationRunLease::new("fixture-lease"),
  )
  VerificationCapturePort::await_ready(port, handle, request.deadline_ns())
  let evidence = VerificationCapturePort::finish(port, handle)
  assert_eq(process.spawn_deadline_ns, request.deadline_ns() + 5_000_000_000L)
  assert_true(!process.wait_deadlines.is_empty())
  for deadline in process.wait_deadlines {
    assert_eq(deadline, request.deadline_ns() + 5_000_000_000L)
  }
  let parsed = try! @pcapng.parse_pcapng_capture(capture, policy)
  assert_eq(evidence.owner(), "lockwire.capture.pcapng")
  assert_eq(evidence.digest_hex(), parsed.digest_hex())
  assert_eq(evidence.canonical_bytes(), capture)
  assert_false(process.terminated)
}

///|
test "dumpcap capture port fails closed on a different pcapng interface" {
  let expected = "\\Device\\NPF_{11111111-2222-3333-4444-555555555555}"
  let observed = "\\Device\\NPF_{aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee}"
  let process : ScriptedHostProcessPort = {
    stdout: verification_pcapng_fixture(observed),
    stdout_read: false,
    terminated: false,
    spawn_deadline_ns: 0L,
    wait_deadlines: [],
  }
  let policy = try! @pcapng.PcapngCapturePolicy::verification_target(expected)
  let port = DumpcapVerificationCapturePort::new(
    process_port=process,
    plan=verification_dumpcap_plan(policy),
    clock_domain=@clock.DomainId::new(name="fixture-clock"),
    now_ns=fn() { 1L },
    pause_one_millisecond=fn() { () },
  )
  let request = verification_test_request(nonce="dumpcap-mismatch-session")
  let handle = try! VerificationCapturePort::start(
    port,
    request,
    VerificationRunLease::new("fixture-lease"),
  )
  try
    VerificationCapturePort::await_ready(port, handle, request.deadline_ns())
  catch {
    StageRejected(CaptureReadyStage, _) => ()
    error => fail("unexpected dumpcap mismatch error: \{Repr(error)}")
  } noraise {
    _ => fail("capture accepted a pcapng IDB from another interface")
  }
}

///|
test "dumpcap finalize grace rejects deadline overflow before spawn" {
  try
    dumpcap_process_deadline(
      @clock.DomainId::new(name="fixture-clock"),
      9223372036854775807L - 5_000_000_000L + 1L,
    )
  catch {
    StageRejected(CaptureStartStage, detail) =>
      assert_eq(detail, "capture finalize deadline overflow")
    error => fail("unexpected finalize grace error: \{Repr(error)}")
  } noraise {
    _ => fail("expected finalize grace overflow rejection")
  }
}

///|
fn verification_dumpcap_plan(
  policy : @pcapng.PcapngCapturePolicy,
) -> @pcapng.DumpcapCapturePlan {
  try! @pcapng.DumpcapCapturePlan::new(
    tool=try! @pcapng.HostToolIdentity::windows_dumpcap(
      absolute_path="C:\\Program Files\\Wireshark\\dumpcap.exe",
      version="4.6.3",
      sha256="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
    ),
    policy~,
    capture_filter=try! @pcapng.ProviderCaptureFilterAsset::new(
      provider_id="fixture.provider",
      operation_id="inspect-bus-identity",
      asset_id="fixture-filter-v1",
      canonical_bpf="ether broadcast",
    ),
  )
}

///|
fn verification_pcapng_fixture(interface_name : String) -> Bytes {
  let output : Array[Byte] = []
  let shb : Array[Byte] = []
  verification_push_u32(shb, 0x1a2b3c4dL)
  verification_push_u16(shb, 1)
  verification_push_u16(shb, 0)
  verification_push_u32(shb, 0xffffffffL)
  verification_push_u32(shb, 0xffffffffL)
  verification_append_block(output, 0x0a0d0d0aL, shb)

  let idb : Array[Byte] = []
  verification_push_u16(idb, 1)
  verification_push_u16(idb, 0)
  verification_push_u32(idb, 262144L)
  verification_push_option(idb, 2, @utf8.encode(interface_name))
  verification_push_option(idb, 9, Bytes::from_array([b'\x06']))
  verification_push_end_option(idb)
  verification_append_block(output, 1L, idb)

  let isb : Array[Byte] = []
  verification_push_u32(isb, 0L)
  verification_push_u32(isb, 0L)
  verification_push_u32(isb, 0L)
  verification_push_option(isb, 5, Bytes::make(8, b'\x00'))
  verification_push_option(isb, 7, Bytes::make(8, b'\x00'))
  verification_push_end_option(isb)
  verification_append_block(output, 5L, isb)
  Bytes::from_array(output)
}

///|
fn verification_append_block(
  output : Array[Byte],
  block_type : Int64,
  body : Array[Byte],
) -> Unit {
  verification_push_u32(output, block_type)
  let length = 12 + body.length()
  verification_push_u32(output, length.to_int64())
  for byte in body {
    output.push(byte)
  }
  verification_push_u32(output, length.to_int64())
}

///|
fn verification_push_option(
  output : Array[Byte],
  code : Int,
  data : Bytes,
) -> Unit {
  verification_push_u16(output, code)
  verification_push_u16(output, data.length())
  for byte in data {
    output.push(byte)
  }
  while output.length() % 4 != 0 {
    output.push(b'\x00')
  }
}

///|
fn verification_push_end_option(output : Array[Byte]) -> Unit {
  verification_push_u16(output, 0)
  verification_push_u16(output, 0)
}

///|
fn verification_push_u16(output : Array[Byte], value : Int) -> Unit {
  output.push((value & 0xff).to_byte())
  output.push(((value >> 8) & 0xff).to_byte())
}

///|
fn verification_push_u32(output : Array[Byte], value : Int64) -> Unit {
  for shift in [0, 8, 16, 24] {
    output.push(((value >> shift) & 0xffL).to_int().to_byte())
  }
}
