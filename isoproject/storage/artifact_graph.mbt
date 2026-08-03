///|
/// Closed artifact graph kinds owned by the existing ArtifactStore port.
pub(all) enum ArtifactNodeKind {
  RunArtifactNode
  EvidenceBlobNode
  AssuranceAssessmentNode
  VerificationClaimNode
  ClaimDispositionNode
  AssuranceGrantNode
} derive(Eq, Debug)

///|
pub fn ArtifactNodeKind::label(self : ArtifactNodeKind) -> String {
  match self {
    RunArtifactNode => "run-artifact"
    EvidenceBlobNode => "evidence-blob"
    AssuranceAssessmentNode => "assurance-assessment"
    VerificationClaimNode => "verification-claim"
    ClaimDispositionNode => "claim-disposition"
    AssuranceGrantNode => "assurance-grant"
  }
}

///|
/// One immutable content-addressed node. `artifact_digest` is the digest owned
/// by the payload's domain; the storage frame carries a separate integrity
/// checksum so this package never redefines another owner's content identity.
pub struct ArtifactGraphNode {
  priv kind : ArtifactNodeKind
  priv artifact_digest : String
  priv runnable_pin_digest : String?
  priv references : Array[String]
  priv canonical_payload : Bytes
}

///|
pub fn ArtifactGraphNode::run_artifact(
  artifact_digest~ : String,
  runnable_pin~ : @activation.RunnableRevisionPin,
  references? : Array[String] = [],
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  artifact_graph_node(
    RunArtifactNode,
    artifact_digest,
    Some(runnable_pin.digest_hex()),
    references,
    canonical_payload,
  )
}

///|
pub fn ArtifactGraphNode::evidence_blob(
  artifact_digest~ : String,
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  artifact_graph_node(
    EvidenceBlobNode,
    artifact_digest,
    None,
    [],
    canonical_payload,
  )
}

///|
pub fn ArtifactGraphNode::assurance_assessment(
  artifact_digest~ : String,
  references~ : Array[String],
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  artifact_graph_node(
    AssuranceAssessmentNode,
    artifact_digest,
    None,
    references,
    canonical_payload,
  )
}

///|
pub fn ArtifactGraphNode::verification_claim(
  artifact_digest~ : String,
  references~ : Array[String],
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  if references.is_empty() {
    raise InvalidStorageRecord(
      "verification claim must strongly reference its evidence graph",
    )
  }
  artifact_graph_node(
    VerificationClaimNode,
    artifact_digest,
    None,
    references,
    canonical_payload,
  )
}

///|
pub fn ArtifactGraphNode::claim_disposition(
  artifact_digest~ : String,
  references~ : Array[String],
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  artifact_graph_node(
    ClaimDispositionNode,
    artifact_digest,
    None,
    references,
    canonical_payload,
  )
}

///|
pub fn ArtifactGraphNode::assurance_grant(
  artifact_digest~ : String,
  references~ : Array[String],
  canonical_payload~ : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  if references.is_empty() {
    raise InvalidStorageRecord(
      "assurance grant must strongly reference its selected claims",
    )
  }
  artifact_graph_node(
    AssuranceGrantNode,
    artifact_digest,
    None,
    references,
    canonical_payload,
  )
}

///|
fn artifact_graph_node(
  kind : ArtifactNodeKind,
  artifact_digest : String,
  runnable_pin_digest : String?,
  references : Array[String],
  canonical_payload : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  if !valid_storage_digest(artifact_digest) || canonical_payload.length() == 0 {
    raise InvalidStorageRecord("artifact graph node is invalid")
  }
  match runnable_pin_digest {
    Some(value) =>
      if !valid_storage_digest(value) {
        raise InvalidStorageRecord("artifact runnable pin digest is invalid")
      }
    None => ()
  }
  let sorted = references.copy()
  sorted.sort()
  let mut previous : String? = None
  for reference in sorted {
    if !valid_storage_digest(reference) || reference == artifact_digest {
      raise InvalidStorageRecord("artifact graph reference is invalid")
    }
    if previous == Some(reference) {
      raise InvalidStorageRecord("artifact graph references contain duplicate")
    }
    previous = Some(reference)
  }
  {
    kind,
    artifact_digest,
    runnable_pin_digest,
    references: sorted,
    canonical_payload: copy_storage_bytes(canonical_payload),
  }
}

///|
pub fn ArtifactGraphNode::kind(self : ArtifactGraphNode) -> ArtifactNodeKind {
  self.kind
}

///|
pub fn ArtifactGraphNode::artifact_digest(self : ArtifactGraphNode) -> String {
  self.artifact_digest
}

///|
pub fn ArtifactGraphNode::runnable_pin_digest(
  self : ArtifactGraphNode,
) -> String? {
  self.runnable_pin_digest
}

///|
pub fn ArtifactGraphNode::references(self : ArtifactGraphNode) -> Array[String] {
  self.references.copy()
}

///|
pub fn ArtifactGraphNode::canonical_payload(self : ArtifactGraphNode) -> Bytes {
  copy_storage_bytes(self.canonical_payload)
}

///|
pub struct ArtifactGraphResolution {
  priv claim_digest : String
  priv reachable_digests : Array[String]
}

///|
fn ArtifactGraphResolution::new(
  claim_digest : String,
  reachable_digests : Array[String],
) -> ArtifactGraphResolution {
  let sorted = reachable_digests.copy()
  sorted.sort()
  { claim_digest, reachable_digests: sorted }
}

///|
pub fn ArtifactGraphResolution::claim_digest(
  self : ArtifactGraphResolution,
) -> String {
  self.claim_digest
}

///|
pub fn ArtifactGraphResolution::reachable_digests(
  self : ArtifactGraphResolution,
) -> Array[String] {
  self.reachable_digests.copy()
}

///|
pub struct GarbageCollectionReport {
  priv retained_count : Int
  priv removed_digests : Array[String]
}

///|
fn GarbageCollectionReport::new(
  retained_count : Int,
  removed_digests : Array[String],
) -> GarbageCollectionReport {
  let sorted = removed_digests.copy()
  sorted.sort()
  { retained_count, removed_digests: sorted }
}

///|
pub fn GarbageCollectionReport::retained_count(
  self : GarbageCollectionReport,
) -> Int {
  self.retained_count
}

///|
pub fn GarbageCollectionReport::removed_digests(
  self : GarbageCollectionReport,
) -> Array[String] {
  self.removed_digests.copy()
}

///|
fn copy_artifact_node(node : ArtifactGraphNode) -> ArtifactGraphNode {
  {
    kind: node.kind(),
    artifact_digest: node.artifact_digest(),
    runnable_pin_digest: node.runnable_pin_digest(),
    references: node.references(),
    canonical_payload: node.canonical_payload(),
  }
}
