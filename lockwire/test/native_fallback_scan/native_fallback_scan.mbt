///|
/// MoonBit contract wrapper for native fallback source lockdown facts.
///
/// The package does not read C files. It consumes aggregate fallback source
/// facts supplied by a runner and delegates correctness to
/// `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_fallback_lockdown_policy_schema() -> String {
  "lockwire.native-fallback-lockdown-policy.v1"
}

///|
pub fn native_fallback_lockdown_rules() -> Array[
  @native.NativeStubFallbackLockdownRule,
] {
  @native.native_stub_fallback_lockdown_rules()
}

///|
pub fn expected_native_fallback_lockdown_facts() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  @native.native_stub_expected_fallback_lockdown_facts()
}

///|
pub fn native_fallback_lockdown_policy_report(
  actual : Array[@native.NativeStubFallbackLockdownFact],
) -> @native.NativeStubFallbackLockdownPolicyReport {
  @native.native_stub_fallback_lockdown_policy_report(actual)
}
