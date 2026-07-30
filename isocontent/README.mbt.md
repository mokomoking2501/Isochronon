# isocontent

`mokomoking2501/isocontent` is Isochronon's narrow content-identity module. A
domain owner produces versioned canonical bytes; this module validates the
typed domain marker and computes a domain-separated SHA-256 `ContentDigest[D]`.

It does not define JSON schemas, project models, protocol payload checksums,
simulation fingerprints, storage, or global domain registries.

```mbt nocheck
///|
enum ProjectDocumentDomain {
  ProjectDocumentDomain
}

///|
impl @isocontent.ContentDomain for ProjectDocumentDomain with fn separator(
  _self,
) {
  "isochronon.project-document"
}

///|
test {
  let canonical = @isocontent.CanonicalBytes::new(
    ProjectDocumentDomain,
    schema_version=1,
    b"{\"id\":\"demo\"}",
  )
  let digest = canonical.digest()
  assert_eq(digest.to_hex().length(), 64)
  assert_true(
    @isocontent.ContentDigest::parse_hex(ProjectDocumentDomain, digest.to_hex()).matches(
      canonical,
    ),
  )
}
```

The SHA-256 preimage scheme is documented in
`docs/research/ar1-isocontent-foundation.md`. The public interface is the
compatibility seam; domain-specific canonicalization remains with each owner.
