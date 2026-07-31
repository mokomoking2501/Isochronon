///|
test "workbench server is fixed to IPv4 loopback" {
  assert_true(is_loopback_host("127.0.0.1"))
  assert_false(is_loopback_host("0.0.0.0"))
  assert_false(is_loopback_host("localhost"))
  assert_false(is_loopback_host("::1"))
}
