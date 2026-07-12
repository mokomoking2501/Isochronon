///|
/// MoonBit contract wrapper for native C local include facts.
///
/// The package does not read C files. It consumes include facts supplied by a
/// runner and delegates correctness to `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_include_policy_schema() -> String {
  "lockwire.native-include-policy.v1"
}

///|
pub fn expected_native_include_facts() -> Array[
  @native.NativeStubSourceIncludeFact,
] {
  @native.native_stub_expected_source_include_facts()
}

///|
pub fn native_include_rules() -> Array[@native.NativeStubSourceIncludeRule] {
  @native.native_stub_source_include_rules()
}

///|
pub fn native_include_policy_report(
  actual : Array[@native.NativeStubSourceIncludeFact],
) -> @native.NativeStubSourceIncludePolicyReport {
  @native.native_stub_source_include_policy_report(actual)
}
