///|
priv enum FixtureProjectDomain {
  FixtureProjectDomain
}

///|
impl @isocontent.ContentDomain for FixtureProjectDomain with fn separator(_self) {
  "fixture.project"
}

///|
priv enum FixtureArtifactDomain {
  FixtureArtifactDomain
}

///|
impl @isocontent.ContentDomain for FixtureArtifactDomain with fn separator(
  _self,
) {
  "fixture.artifact"
}

///|
pub fn project_digest(payload : Bytes) -> String raise @isocontent.ContentError {
  @isocontent.CanonicalBytes::new(
    FixtureProjectDomain,
    schema_version=1,
    payload,
  )
  .digest()
  .to_hex()
}

///|
pub fn artifact_digest(
  payload : Bytes,
) -> String raise @isocontent.ContentError {
  @isocontent.CanonicalBytes::new(
    FixtureArtifactDomain,
    schema_version=1,
    payload,
  )
  .digest()
  .to_hex()
}

///|
pub fn project_digest_matches(
  payload : Bytes,
  digest_text : String,
) -> Bool raise @isocontent.ContentError {
  let canonical = @isocontent.CanonicalBytes::new(
    FixtureProjectDomain,
    schema_version=1,
    payload,
  )
  @isocontent.ContentDigest::parse_hex(FixtureProjectDomain, digest_text).matches(
    canonical,
  )
}
