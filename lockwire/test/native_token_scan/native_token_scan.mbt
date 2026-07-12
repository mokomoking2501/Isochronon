///|
/// MoonBit contract wrapper for native C source token facts.
///
/// The package does not read C files. It consumes token presence facts supplied
/// by a runner and delegates correctness to `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_source_token_policy_schema() -> String {
  "lockwire.native-source-token-policy.v1"
}

///|
pub fn expected_native_source_token_facts() -> Array[
  @native.NativeStubSourceTokenFact,
] {
  @native.native_stub_expected_source_token_facts()
}

///|
pub fn native_source_token_rules() -> Array[@native.NativeStubSourceTokenRule] {
  @native.native_stub_source_token_rules()
}

///|
pub fn native_source_token_policy_report(
  actual : Array[@native.NativeStubSourceTokenFact],
) -> @native.NativeStubSourceTokenPolicyReport {
  @native.native_stub_source_token_policy_report(actual)
}
