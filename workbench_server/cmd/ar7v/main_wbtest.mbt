///|
test "ar7v cli executes only with zero user arguments" {
  match ar7v_cli_command(["ar7v.exe"]) {
    Ar7vCliExecute => ()
    _ => fail("expected execute")
  }
  for
    args in [
      [],
      ["ar7v.exe", "--help"],
      ["ar7v.exe", "unexpected"],
      ["ar7v.exe", "--run"],
      ["ar7v.exe", "--inspect-bundle"],
      ["ar7v.exe", "--inspect-assessment"],
    ] {
    match ar7v_cli_command(args) {
      Ar7vCliReject(_) => ()
      _ => fail("expected reject")
    }
  }
}

///|
test "ar7v cli accepts only exact inspection shapes" {
  match
    ar7v_cli_command(["ar7v.exe", "--inspect-assessment", "assessment-digest"]) {
    Ar7vCliInspectAssessment(value) => assert_eq(value, "assessment-digest")
    _ => fail("expected assessment inspection")
  }
  match ar7v_cli_command(["ar7v.exe", "--inspect-bundle", "bundle-digest"]) {
    Ar7vCliInspectBundle(value) => assert_eq(value, "bundle-digest")
    _ => fail("expected bundle inspection")
  }
  for
    args in [
      ["ar7v.exe", "--inspect-assessment", ""],
      ["ar7v.exe", "--inspect-bundle", ""],
      ["ar7v.exe", "--inspect-assessment", "digest", "extra"],
      ["ar7v.exe", "--inspect-bundle", "digest", "extra"],
      [
        "ar7v.exe", "--inspect-assessment", "digest", "--inspect-bundle", "other",
      ],
      ["ar7v.exe", "--inspect-bundle", "digest", "--inspect-bundle", "other"],
      ["ar7v.exe", "--unknown", "digest"],
    ] {
    match ar7v_cli_command(args) {
      Ar7vCliReject(detail) => assert_true(detail.length() > 0)
      _ => fail("expected reject")
    }
  }
}
