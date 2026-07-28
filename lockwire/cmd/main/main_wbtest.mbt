///|
test "b6 pcapng CLI dispatch emits the complete offline fixture as hex" {
  guard b6_session_pcapng_command(["lockwire", "b6-session-pcapng-hex"])
    is Some(line) else {
    fail("B6 CLI command was not dispatched")
  }
  let expected = bytes_to_hex(@trace.session_pcapng_ethernet_fixture())
  assert_eq(line, expected)
  assert_true(line.has_prefix("0a0d0d0a"))
  assert_eq(b6_session_pcapng_command(["lockwire", "other"]), None)
}
