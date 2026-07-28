///|
test "concrete Npcap Link Session Adapter descriptor stays live-unverified" {
  let descriptor = native_npcap_link_session_adapter_descriptor()
  assert_true(descriptor.passes_no_live())
  assert_true(!descriptor.live_evidence_present)
}

///|
test "Npcap Link Session no-live gate refuses before native open" {
  let report = native_npcap_link_session_open_gate(
    "\\Device\\NPF_{B7-NO-LIVE}", false,
  )
  assert_true(!report.permitted)
  assert_true(!report.native_open_attempted)
  assert_true(report.reason.contains("before native open"))
}

///|
test "Npcap Link Session gate requires an explicit interface" {
  let report = native_npcap_link_session_open_gate("", true)
  assert_true(!report.permitted)
  assert_true(!report.native_open_attempted)
  assert_eq(report.reason, "manual interface required")
}

///|
test "Npcap Link Session epoch clock carries an opaque native origin" {
  let result : Result[NativeHighresEpochClock, @session.SessionError] = Result::Ok(
    native_highres_epoch_clock(),
  ) catch {
    error => Result::Err(error)
  }
  match result {
    Ok(clock) => {
      assert_eq(clock.domain().name(), "lockwire.native.highres")
      assert_true(clock.started_at_ns() > 0L)
      assert_true(clock.now_ns() >= clock.started_at_ns())
    }
    Err(@session.SessionError::Unsupported(_)) => ()
    Err(_) => fail("unexpected native epoch clock error")
  }
}
