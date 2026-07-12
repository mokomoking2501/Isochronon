///|
/// MoonBit contract wrapper for native C source symbol-owner facts.
///
/// The package does not read C files. It consumes source-scan facts supplied by
/// a runner and delegates correctness to `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_source_symbol_policy_schema() -> String {
  "lockwire.native-source-symbol-policy.v1"
}

///|
pub fn expected_native_source_symbol_facts() -> Array[
  @native.NativeStubSourceSymbolFact,
] {
  @native.native_stub_expected_source_symbol_facts()
}

///|
pub fn native_source_symbol_policy_report(
  actual : Array[@native.NativeStubSourceSymbolFact],
) -> @native.NativeStubSourceSymbolPolicyReport {
  @native.native_stub_source_symbol_policy_report(actual)
}
