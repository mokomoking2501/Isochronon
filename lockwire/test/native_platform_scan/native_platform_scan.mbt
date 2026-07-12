///|
/// MoonBit contract wrapper for native C source platform-gate facts.
///
/// The package does not read C files. It consumes platform facts supplied by a
/// runner and delegates correctness to `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_platform_gate_policy_schema() -> String {
  "lockwire.native-platform-gate-policy.v1"
}

///|
pub fn expected_native_platform_gate_facts() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  @native.native_stub_expected_source_platform_gate_facts()
}

///|
pub fn native_platform_gate_rules() -> Array[
  @native.NativeStubSourcePlatformGateRule,
] {
  @native.native_stub_source_platform_gate_rules()
}

///|
pub fn native_platform_gate_policy_report(
  actual : Array[@native.NativeStubSourcePlatformGateFact],
) -> @native.NativeStubSourcePlatformGatePolicyReport {
  @native.native_stub_source_platform_gate_policy_report(actual)
}
