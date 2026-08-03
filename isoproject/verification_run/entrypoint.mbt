///|
/// The single headless entry used by CLI and Workbench adapters. Neither
/// adapter owns lifecycle policy or calls a provider executable.
pub(open) trait VerificationRunEntryPoint {
  fn execute(Self, VerificationRunRequest) -> VerificationRunResult raise VerificationRunError
}

///|
pub struct VerificationRunApplicationEntry[T, L, C, E, O, P, V, I] {
  priv application : VerificationRunApplication
  priv clock_port : T
  priv lease_port : L
  priv capture_port : C
  priv environment_port : E
  priv operation_port : O
  priv persistence_port : P
  priv verifier_port : V
  priv claim_issuer : I
}

///|
pub fn[T, L, C, E, O, P, V, I] VerificationRunApplicationEntry::new(
  clock_port~ : T,
  lease_port~ : L,
  capture_port~ : C,
  environment_port~ : E,
  operation_port~ : O,
  persistence_port~ : P,
  verifier_port~ : V,
  claim_issuer~ : I,
) -> VerificationRunApplicationEntry[T, L, C, E, O, P, V, I] {
  {
    application: VerificationRunApplication::new(),
    clock_port,
    lease_port,
    capture_port,
    environment_port,
    operation_port,
    persistence_port,
    verifier_port,
    claim_issuer,
  }
}

///|
pub impl[
  T : VerificationAdmissionClockPort,
  L : VerificationLeasePort,
  C : VerificationCapturePort,
  E : VerificationEnvironmentPort,
  O : VerificationOperationPort,
  P : VerificationPersistencePort,
  V : VerificationVerifierPort,
  I : VerificationClaimIssuerPort,
] VerificationRunEntryPoint for VerificationRunApplicationEntry[
  T,
  L,
  C,
  E,
  O,
  P,
  V,
  I,
] with fn execute(self, request) {
  self.application.run(
    request,
    clock_port=self.clock_port,
    lease_port=self.lease_port,
    capture_port=self.capture_port,
    environment_port=self.environment_port,
    operation_port=self.operation_port,
    persistence_port=self.persistence_port,
    verifier_port=self.verifier_port,
    claim_issuer=self.claim_issuer,
  )
}

///|
/// Thin CLI adapter. Parsing, prompting and printing stay outside the
/// application; this function cannot spawn a provider CLI.
pub fn[E : VerificationRunEntryPoint] execute_verification_from_cli(
  entry : E,
  request : VerificationRunRequest,
) -> VerificationRunResult raise VerificationRunError {
  VerificationRunEntryPoint::execute(entry, request)
}
