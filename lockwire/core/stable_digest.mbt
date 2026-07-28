///|
/// Stable positive digest shared by protocol-neutral runtime artifacts.
pub fn stable_bytes_digest(payload : Bytes) -> Int64 {
  let mut digest = 97L
  for index in 0..<payload.length() {
    digest = stable_digest_mix(digest, Int64::from_int(payload[index].to_int()))
  }
  stable_digest_mix(digest, Int64::from_int(payload.length()))
}

///|
fn stable_digest_mix(state : Int64, value : Int64) -> Int64 {
  let modulus = 1_000_000_007L
  let normalized = (value % modulus + modulus) % modulus
  (state * 257L + normalized + 1L) % modulus
}
