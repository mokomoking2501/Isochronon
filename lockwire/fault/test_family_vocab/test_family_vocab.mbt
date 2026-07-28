///|
/// Test-only family vocabulary used to prove compile-time `FaultKind`
/// extension without committing a concrete CAN/Serial/Fabric executor.
pub(all) extenum @fault.FaultKind += {
  TestNoopFault
}

///|
pub fn test_noop_fault() -> @fault.FaultKind {
  TestNoopFault
}

///|
pub fn test_family() -> @session.LinkFamily {
  @session.Can
}
