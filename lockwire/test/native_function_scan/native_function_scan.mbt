///|
/// MoonBit contract wrapper for native C source function symbol facts.
///
/// The package does not read C files. It consumes function-symbol facts
/// supplied by a runner and delegates correctness to `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_source_function_policy_schema() -> String {
  "lockwire.native-source-function-policy.v1"
}

///|
pub fn expected_native_source_function_facts() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  @native.native_stub_expected_source_function_facts()
}

///|
pub fn native_source_function_rules() -> Array[
  @native.NativeStubSourceFunctionRule,
] {
  @native.native_stub_source_function_rules()
}

///|
pub fn native_source_function_policy_report(
  actual : Array[@native.NativeStubSourceFunctionFact],
) -> @native.NativeStubSourceFunctionPolicyReport {
  @native.native_stub_source_function_policy_report(actual)
}
