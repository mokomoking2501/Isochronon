///|
/// Public provider-fault facade. The implementation is co-located with the
/// Session recorder so live output cannot be separated from its exact trace.

///|
pub using @trace {
  type ProviderFaultError,
  type ProviderFaultExecutor,
  type ProviderFaultFact,
  type ProviderFaultOutcome,
}
