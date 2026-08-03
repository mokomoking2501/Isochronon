///|
/// Exact deployment pin for the independently built verifier executable.
/// This package is imported by the runner only, never by the verifier.
pub let ar7v_verifier_sha256 : String = "dc6e52d72a6c58ed7883a21786dc767789ac5bf18117eaac0c4b78224c78ef08"

///|
pub let ar7v_verifier_public_key_hex : String = "3b2e84640e95ff4937fc2c525bd41756da07cea02cb81549bd1609b66d9f3580"

///|
pub fn ar7v_verifier_tool() -> @pcapng.HostToolIdentity raise @pcapng.PcapngError {
  @pcapng.HostToolIdentity::windows_independent_verifier(
    absolute_path=@contract.ar7v_verifier_path,
    sha256=ar7v_verifier_sha256,
  )
}

///|
pub fn ar7v_verifier_public_key() -> Bytes raise @contract.Ar7vVerifierProtocolError {
  @contract.ar7v_public_key_from_hex(ar7v_verifier_public_key_hex)
}
