///|
pub fn package_id() -> String {
  "mokomoking2501/isoassurance"
}

///|
pub(all) suberror AssuranceError {
  InvalidIdentity(String)
  InvalidDigest(String)
  InvalidTime(String)
  InvalidKeyLength(Int)
  InvalidSignatureLength(Int)
  EmptyCollection(String)
  DuplicateEntry(String)
  AssessmentNotPassed
  UntrustedVerifier(String)
  SignatureRejected
  ClaimExpired(String)
  ClaimNotYetValid(String)
  ClaimScopeMismatch(String)
  ClaimDispositionMismatch(String)
  MissingClaim(String)
  AmbiguousClaim(String)
  GrantRequired
  GrantMismatch(String)
  GrantExpired
} derive(Eq, Debug)

///|
pub(all) enum RunPurpose {
  VerificationRun
  ProductionRun
} derive(Eq, Debug)

///|
pub fn RunPurpose::label(self : RunPurpose) -> String {
  match self {
    VerificationRun => "verification-run"
    ProductionRun => "production-run"
  }
}

///|
pub struct AssuranceScope {
  priv subject : String
  priv operation : String
  priv environment : String
} derive(Eq, Debug)

///|
pub fn AssuranceScope::new(
  subject~ : String,
  operation~ : String,
  environment~ : String,
) -> AssuranceScope raise AssuranceError {
  validate_assurance_identity("subject", subject)
  validate_assurance_identity("operation", operation)
  validate_assurance_identity("environment", environment)
  { subject, operation, environment }
}

///|
pub fn AssuranceScope::subject(self : AssuranceScope) -> String {
  self.subject
}

///|
pub fn AssuranceScope::operation(self : AssuranceScope) -> String {
  self.operation
}

///|
pub fn AssuranceScope::environment(self : AssuranceScope) -> String {
  self.environment
}

///|
fn AssuranceScope::canonical_key(self : AssuranceScope) -> String {
  self.subject + "|" + self.operation + "|" + self.environment
}

///|
fn validate_assurance_identity(
  kind : String,
  value : String,
) -> Unit raise AssuranceError {
  let bytes = @utf8.encode(value)
  if bytes.length() == 0 || bytes.length() > 256 {
    raise InvalidIdentity(kind + ":" + value)
  }
  for byte in bytes {
    let code = byte.to_int()
    if !((code >= b'a'.to_int() && code <= b'z'.to_int()) ||
      (code >= b'0'.to_int() && code <= b'9'.to_int()) ||
      code == b'.'.to_int() ||
      code == b'-'.to_int() ||
      code == b'_'.to_int() ||
      code == b'/'.to_int() ||
      code == b':'.to_int()) {
      raise InvalidIdentity(kind + ":" + value)
    }
  }
}

///|
fn validate_digest(value : String) -> Unit raise AssuranceError {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    raise InvalidDigest(value)
  }
  for byte in bytes {
    let code = byte.to_int()
    if !((code >= b'0'.to_int() && code <= b'9'.to_int()) ||
      (code >= b'a'.to_int() && code <= b'f'.to_int())) {
      raise InvalidDigest(value)
    }
  }
}

///|
fn sorted_unique_digests(
  kind : String,
  values : Array[String],
) -> Array[String] raise AssuranceError {
  if values.is_empty() {
    raise EmptyCollection(kind)
  }
  let copied = values.copy()
  for value in copied {
    validate_digest(value)
  }
  copied.sort()
  for index in 1..<copied.length() {
    if copied[index - 1] == copied[index] {
      raise DuplicateEntry(kind + ":" + copied[index])
    }
  }
  copied
}

///|
fn assurance_field(
  builder : StringBuilder,
  name : String,
  value : String,
) -> Unit {
  builder.write_string(name)
  builder.write_char(':')
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('\n')
}

///|
fn append_scope(builder : StringBuilder, scope : AssuranceScope) -> Unit {
  assurance_field(builder, "subject", scope.subject())
  assurance_field(builder, "operation", scope.operation())
  assurance_field(builder, "environment", scope.environment())
}

///|
fn assurance_text_compare(left : String, right : String) -> Int {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}
