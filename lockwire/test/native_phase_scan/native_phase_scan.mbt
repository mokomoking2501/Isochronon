///|
/// MoonBit contract wrapper for Npcap source phase symbol facts.
///
/// The package does not read C files. It consumes file/function facts supplied
/// by a runner and delegates phase exact-set correctness to
/// `mokomoking2501/lockwire/driver/native`.

///|
pub fn native_source_phase_policy_schema() -> String {
  "lockwire.native-source-phase-policy.v1"
}

///|
pub fn expected_native_source_phase_facts() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  @native.native_stub_expected_source_phase_facts()
}

///|
pub fn native_source_phase_rules() -> Array[@native.NativeStubSourcePhaseRule] {
  @native.native_stub_source_phase_rules()
}

///|
pub fn native_source_phase_policy_report(
  actual : Array[@native.NativeStubSourceFunctionFact],
) -> @native.NativeStubSourcePhasePolicyReport {
  @native.native_stub_source_phase_policy_report(actual)
}
