///|
pub(all) extenum @fault.FaultKind += {
  UnsupportedRootFixtureFault
}

///|
test "root facade exposes only stable protocol neutral packages" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 10)
  assert_true(@lockwire.package_ids().contains("lockwire/capture/pcapng"))
  assert_eq(
    @lockwire.m0_scope(),
    "Protocol-neutral deterministic run-test substrate",
  )
  let native = @lockwire.native_contract_backend_registration(
    id=@lockwire.BackendId::new("native.contract"),
  )
  assert_eq(native.mode(), @core.NativeMode)
}

///|
test "unbound compile-time fault extensions fail closed before a run" {
  try @fault.FaultRule::new(UnsupportedRootFixtureFault, @fault.Once) catch {
    @fault.UnsupportedFaultKind => ()
    _ => fail("unexpected fault extension error")
  } noraise {
    _ => fail("unbound fault extension must be rejected")
  }
}
