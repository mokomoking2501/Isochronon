///|
test "fixed Npcap preflight CLI accepts only closed no-open shapes" {
  assert_true(fixed_npcap_preflight_cli_command(["preflight"]) is RunPreflight)
  assert_true(
    fixed_npcap_preflight_cli_command(["preflight", "--help"]) is ShowHelp,
  )
  for
    args in [
      ["preflight", "--execute"],
      ["preflight", "--help", "extra"],
      ["preflight", "--interface", "以太网 2"],
      ["preflight", "--path", "project.json"],
    ] {
    assert_true(fixed_npcap_preflight_cli_command(args) is RejectArguments)
  }
  assert_true(fixed_npcap_preflight_help.contains("never opens an adapter"))
  assert_true(fixed_npcap_preflight_help.contains("never opens"))
  assert_true(
    fixed_npcap_preflight_cli_error().contains("\"live_evidence\":false"),
  )
}
