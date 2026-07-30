///|
priv enum ProjectDocumentDomain {
  ProjectDocumentDomain
}

///|
impl @isocontent.ContentDomain for ProjectDocumentDomain with fn separator(
  _self,
) {
  "isochronon.project-document"
}

///|
priv enum ReportDomain {
  ReportDomain
}

///|
impl @isocontent.ContentDomain for ReportDomain with fn separator(_self) {
  "isochronon.commissioning-report"
}

///|
priv enum InvalidDomain {
  InvalidDomain
}

///|
impl @isocontent.ContentDomain for InvalidDomain with fn separator(_self) {
  "Invalid Domain"
}

///|
test "domain separated SHA256 has a stable external vector" {
  let canonical = @isocontent.CanonicalBytes::new(
    ProjectDocumentDomain,
    schema_version=1,
    b"{\"id\":\"demo\"}",
  )
  inspect(
    canonical.digest().to_hex(),
    content="a530f48f5310a453a34186ceeaf5372a72665b804bcf398d77a9931616161f10",
  )
  assert_eq(canonical.schema_version(), 1)
  assert_eq(canonical.length(), 13)
  assert_eq(canonical.bytes(), b"{\"id\":\"demo\"}")
}

///|
test "domain and schema version both separate equal payloads" {
  let project = @isocontent.CanonicalBytes::new(
    ProjectDocumentDomain,
    schema_version=1,
    b"same",
  )
  let report = @isocontent.CanonicalBytes::new(
    ReportDomain,
    schema_version=1,
    b"same",
  )
  let next_project = @isocontent.CanonicalBytes::new(
    ProjectDocumentDomain,
    schema_version=2,
    b"same",
  )
  assert_true(project.digest().to_hex() != report.digest().to_hex())
  assert_true(project.digest().to_hex() != next_project.digest().to_hex())
}

///|
test "digest wire form is canonical lowercase and roundtrips" {
  let canonical = @isocontent.CanonicalBytes::new(
    ProjectDocumentDomain,
    schema_version=1,
    b"roundtrip",
  )
  let digest = canonical.digest()
  let parsed = @isocontent.ContentDigest::parse_hex(
    ProjectDocumentDomain,
    digest.to_hex(),
  )
  assert_true(parsed.matches(canonical))
  assert_eq(parsed.bytes().length(), 32)
  assert_eq(parsed.to_hex().length(), 64)
}

///|
test "invalid schema domain and digest text fail closed" {
  try
    @isocontent.CanonicalBytes::new(
      ProjectDocumentDomain,
      schema_version=0,
      b"x",
    )
  catch {
    InvalidSchemaVersion(0) => ()
    error => fail("unexpected schema error: \{Repr(error)}")
  } noraise {
    _ => fail("expected invalid schema version")
  }
  try
    @isocontent.CanonicalBytes::new(InvalidDomain, schema_version=1, b"x")
  catch {
    InvalidDomainSeparator("Invalid Domain") => ()
    error => fail("unexpected domain error: \{Repr(error)}")
  } noraise {
    _ => fail("expected invalid domain separator")
  }
  try
    @isocontent.ContentDigest::parse_hex(ProjectDocumentDomain, "ABCDEF")
  catch {
    InvalidDigestText("ABCDEF") => ()
    error => fail("unexpected digest error: \{Repr(error)}")
  } noraise {
    _ => fail("expected invalid digest text")
  }
}
