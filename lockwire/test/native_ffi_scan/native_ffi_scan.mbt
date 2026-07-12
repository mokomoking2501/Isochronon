///|
/// MoonBit contract wrapper for native/fallback FFI shim source facts.
///
/// The package does not read `.mbt` files. It consumes FFI wrapper/extern facts
/// supplied by a runner and delegates correctness to
/// `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_ffi_shim_policy_schema() -> String {
  "lockwire.native-ffi-shim-policy.v1"
}

///|
pub fn expected_native_ffi_shim_facts() -> Array[@native.NativeStubFfiShimFact] {
  @native.native_stub_expected_ffi_shim_facts()
}

///|
pub fn native_ffi_shim_policy_report(
  actual : Array[@native.NativeStubFfiShimFact],
) -> @native.NativeStubFfiShimPolicyReport {
  @native.native_stub_ffi_shim_policy_report(actual)
}
