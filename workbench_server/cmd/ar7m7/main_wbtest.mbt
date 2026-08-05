///|
test "ar7m7 cli executes only with zero user arguments" {
  match ar7m7_cli_decision(["ar7m7.exe"]) {
    Ar7m7CliExecute => ()
    _ => fail("expected execute")
  }
}

///|
test "ar7m7 cli rejects every nonempty user argument vector" {
  for
    args in [
      [],
      ["ar7m7.exe", "--help"],
      ["ar7m7.exe", "unexpected"],
      ["ar7m7.exe", "--run"],
      ["ar7m7.exe", "extra", "arguments"],
      ["ar7m7.exe", "--inspect-bundle", "digest"],
    ] {
    match ar7m7_cli_decision(args) {
      Ar7m7CliReject(detail) => assert_true(detail.length() > 0)
      _ => fail("expected reject")
    }
  }
}
