///|
priv enum ClaimDispositionContentDomain {
  ClaimDispositionContent
}

///|
impl @isocontent.ContentDomain for ClaimDispositionContentDomain with fn separator(
  _self,
) {
  "isochronon.claim-disposition"
}

///|
pub(all) enum ClaimDispositionKind {
  RevokeClaim
  SupersedeClaim
} derive(Eq, Debug)

///|
pub fn ClaimDispositionKind::label(self : ClaimDispositionKind) -> String {
  match self {
    RevokeClaim => "revoke"
    SupersedeClaim => "supersede"
  }
}

///|
pub struct ClaimDispositionBody {
  priv kind : ClaimDispositionKind
  priv prior_claim_digest : String
  priv replacement_claim_digest : String?
  priv verifier_id : String
  priv key_id : String
  priv issued_at_ns : Int64
  priv reason : String
  priv signing_bytes : Bytes
}

///|
pub fn ClaimDispositionBody::revoke(
  prior_claim_digest~ : String,
  verifier_id~ : String,
  key_id~ : String,
  issued_at_ns~ : Int64,
  reason~ : String,
) -> ClaimDispositionBody raise AssuranceError {
  ClaimDispositionBody::new_internal(
    RevokeClaim,
    prior_claim_digest~,
    replacement_claim_digest=None,
    verifier_id~,
    key_id~,
    issued_at_ns~,
    reason~,
  )
}

///|
pub fn ClaimDispositionBody::supersede(
  prior_claim_digest~ : String,
  replacement_claim_digest~ : String,
  verifier_id~ : String,
  key_id~ : String,
  issued_at_ns~ : Int64,
  reason~ : String,
) -> ClaimDispositionBody raise AssuranceError {
  ClaimDispositionBody::new_internal(
    SupersedeClaim,
    prior_claim_digest~,
    replacement_claim_digest=Some(replacement_claim_digest),
    verifier_id~,
    key_id~,
    issued_at_ns~,
    reason~,
  )
}

///|
fn ClaimDispositionBody::new_internal(
  kind : ClaimDispositionKind,
  prior_claim_digest~ : String,
  replacement_claim_digest~ : String?,
  verifier_id~ : String,
  key_id~ : String,
  issued_at_ns~ : Int64,
  reason~ : String,
) -> ClaimDispositionBody raise AssuranceError {
  validate_digest(prior_claim_digest)
  validate_assurance_identity("verifier", verifier_id)
  validate_assurance_identity("verifier key", key_id)
  if issued_at_ns < 0L || reason.is_empty() {
    raise InvalidTime("claim disposition fields are invalid")
  }
  match (kind, replacement_claim_digest) {
    (RevokeClaim, None) => ()
    (SupersedeClaim, Some(replacement)) => {
      validate_digest(replacement)
      if replacement == prior_claim_digest {
        raise DuplicateEntry("claim cannot supersede itself")
      }
    }
    _ => raise InvalidDigest("claim disposition replacement mismatch")
  }
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.claim-disposition.ed25519-v1")
  assurance_field(builder, "kind", kind.label())
  assurance_field(builder, "prior-claim-digest", prior_claim_digest)
  assurance_field(
    builder,
    "replacement-claim-digest",
    match replacement_claim_digest {
      Some(value) => value
      None => "none"
    },
  )
  assurance_field(builder, "verifier-id", verifier_id)
  assurance_field(builder, "key-id", key_id)
  assurance_field(builder, "issued-at-ns", issued_at_ns.to_string())
  assurance_field(builder, "reason", reason)
  {
    kind,
    prior_claim_digest,
    replacement_claim_digest,
    verifier_id,
    key_id,
    issued_at_ns,
    reason,
    signing_bytes: @utf8.encode(builder.to_string()),
  }
}

///|
pub fn ClaimDispositionBody::kind(
  self : ClaimDispositionBody,
) -> ClaimDispositionKind {
  self.kind
}

///|
pub fn ClaimDispositionBody::prior_claim_digest(
  self : ClaimDispositionBody,
) -> String {
  self.prior_claim_digest
}

///|
pub fn ClaimDispositionBody::replacement_claim_digest(
  self : ClaimDispositionBody,
) -> String? {
  self.replacement_claim_digest
}

///|
pub fn ClaimDispositionBody::verifier_id(self : ClaimDispositionBody) -> String {
  self.verifier_id
}

///|
pub fn ClaimDispositionBody::key_id(self : ClaimDispositionBody) -> String {
  self.key_id
}

///|
pub fn ClaimDispositionBody::issued_at_ns(self : ClaimDispositionBody) -> Int64 {
  self.issued_at_ns
}

///|
pub fn ClaimDispositionBody::reason(self : ClaimDispositionBody) -> String {
  self.reason
}

///|
pub fn ClaimDispositionBody::signing_bytes(
  self : ClaimDispositionBody,
) -> Bytes {
  Bytes::from_array(self.signing_bytes.to_array())
}

///|
pub struct SignedClaimDisposition {
  priv body : ClaimDispositionBody
  priv signature : Bytes
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[ClaimDispositionContentDomain]
}

///|
pub fn SignedClaimDisposition::new(
  body~ : ClaimDispositionBody,
  signature~ : Bytes,
) -> SignedClaimDisposition raise AssuranceError {
  if signature.length() != 64 {
    raise InvalidSignatureLength(signature.length())
  }
  let signature_copy = Bytes::from_array(signature.to_array())
  let payload : Array[Byte] = []
  for byte in body.signing_bytes() {
    payload.push(byte)
  }
  for byte in signature_copy {
    payload.push(byte)
  }
  let canonical_bytes = Bytes::from_array(payload)
  let content = try! @isocontent.CanonicalBytes::new(
    ClaimDispositionContent,
    schema_version=1,
    canonical_bytes,
  )
  { body, signature: signature_copy, canonical_bytes, digest: content.digest() }
}

///|
pub fn SignedClaimDisposition::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> SignedClaimDisposition raise AssuranceError {
  if canonical_bytes.length() <= 64 || canonical_bytes.length() > 1024 * 1024 {
    raise InvalidIdentity("claim disposition canonical size")
  }
  let body_length = canonical_bytes.length() - 64
  let signing_bytes = Bytes::makei(body_length, index => canonical_bytes[index])
  let signature = Bytes::makei(64, index => canonical_bytes[body_length + index])
  let fields = parse_assurance_fields(signing_bytes, "claim disposition")
  if fields.length() != 8 ||
    fields[0] != ("scheme", "isochronon.claim-disposition.ed25519-v1") ||
    fields[1].0 != "kind" ||
    fields[2].0 != "prior-claim-digest" ||
    fields[3].0 != "replacement-claim-digest" ||
    fields[4].0 != "verifier-id" ||
    fields[5].0 != "key-id" ||
    fields[6].0 != "issued-at-ns" ||
    fields[7].0 != "reason" {
    raise InvalidIdentity("claim disposition canonical shape")
  }
  let issued_at_ns = @string.parse_int64(fields[6].1[:]) catch {
    _ => raise InvalidTime("claim disposition issue time")
  }
  if issued_at_ns.to_string() != fields[6].1 {
    raise InvalidIdentity("claim disposition non-canonical time")
  }
  let body = match (fields[1].1, fields[3].1) {
    ("revoke", "none") =>
      ClaimDispositionBody::revoke(
        prior_claim_digest=fields[2].1,
        verifier_id=fields[4].1,
        key_id=fields[5].1,
        issued_at_ns~,
        reason=fields[7].1,
      )
    ("supersede", replacement) if replacement != "none" =>
      ClaimDispositionBody::supersede(
        prior_claim_digest=fields[2].1,
        replacement_claim_digest=replacement,
        verifier_id=fields[4].1,
        key_id=fields[5].1,
        issued_at_ns~,
        reason=fields[7].1,
      )
    _ => raise InvalidIdentity("claim disposition kind")
  }
  let disposition = SignedClaimDisposition::new(body~, signature~)
  if disposition.canonical_bytes() != canonical_bytes {
    raise InvalidIdentity("claim disposition payload is non-canonical")
  }
  disposition
}

///|
pub fn SignedClaimDisposition::body(
  self : SignedClaimDisposition,
) -> ClaimDispositionBody {
  self.body
}

///|
pub fn SignedClaimDisposition::signature(
  self : SignedClaimDisposition,
) -> Bytes {
  Bytes::from_array(self.signature.to_array())
}

///|
pub fn SignedClaimDisposition::canonical_bytes(
  self : SignedClaimDisposition,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn SignedClaimDisposition::digest_hex(
  self : SignedClaimDisposition,
) -> String {
  self.digest.to_hex()
}

///|
pub struct TrustedDisposition {
  priv disposition : SignedClaimDisposition
}

///|
pub fn TrustedDisposition::disposition(
  self : TrustedDisposition,
) -> SignedClaimDisposition {
  self.disposition
}

///|
pub fn VerifierTrustBundle::verify_disposition(
  self : VerifierTrustBundle,
  disposition : SignedClaimDisposition,
  now_ns~ : Int64,
) -> TrustedDisposition raise AssuranceError {
  if now_ns < 0L {
    raise InvalidTime("disposition verification time must not be negative")
  }
  let body = disposition.body()
  let matches = self
    .keys()
    .filter(key => {
      key.verifier_id() == body.verifier_id() && key.key_id() == body.key_id()
    })
  if matches.length() != 1 {
    raise UntrustedVerifier(body.verifier_id() + "/" + body.key_id())
  }
  let key = matches[0]
  if key.trust() != AcceptedVerifierKey {
    raise UntrustedVerifier("test-only-disposition:" + body.key_id())
  }
  if body.issued_at_ns() < key.valid_from_ns ||
    body.issued_at_ns() >= key.valid_until_ns ||
    body.issued_at_ns() > now_ns {
    raise UntrustedVerifier("disposition-key-lifetime:" + body.key_id())
  }
  if !@ed25519.verify(
      key.public_key(),
      body.signing_bytes(),
      disposition.signature(),
    ) {
    raise SignatureRejected
  }
  { disposition, }
}
