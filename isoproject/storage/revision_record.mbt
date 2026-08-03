///|
const PROJECT_REVISION_RECORD_SCHEMA : String = "isochronon.project-revision-record"

///|
const PROJECT_REVISION_RECORD_VERSION : Int = 1

///|
priv enum ProjectRevisionRecordContentDomain {
  ProjectRevisionRecordContent
}

///|
impl @isocontent.ContentDomain for ProjectRevisionRecordContentDomain with fn separator(
  _self,
) {
  "isochronon.project-revision-record"
}

///|
pub struct SelectedProjectAssetPin {
  priv kind : @activation.ResolvedDependencyKind
  priv requirement_id : String
  priv owner_identity : String
  priv asset_identity : String
  priv revision : Int
  priv digest : String
}

///|
fn SelectedProjectAssetPin::new(
  kind : @activation.ResolvedDependencyKind,
  requirement_id : String,
  owner_identity : String,
  asset_identity : String,
  revision : Int,
  digest : String,
) -> SelectedProjectAssetPin raise ProjectStorageError {
  if requirement_id.is_empty() ||
    asset_identity.is_empty() ||
    revision <= 0 ||
    !valid_storage_digest(digest) {
    raise InvalidStorageRecord("selected project asset pin is invalid")
  }
  if kind == @activation.ProviderManifestDependency && owner_identity.is_empty() {
    raise InvalidStorageRecord("provider manifest asset owner is missing")
  }
  if kind != @activation.ProviderManifestDependency &&
    !owner_identity.is_empty() {
    raise InvalidStorageRecord("non-provider asset cannot declare an owner")
  }
  { kind, requirement_id, owner_identity, asset_identity, revision, digest }
}

///|
pub fn SelectedProjectAssetPin::kind(
  self : SelectedProjectAssetPin,
) -> @activation.ResolvedDependencyKind {
  self.kind
}

///|
pub fn SelectedProjectAssetPin::requirement_id(
  self : SelectedProjectAssetPin,
) -> String {
  self.requirement_id
}

///|
pub fn SelectedProjectAssetPin::owner_identity(
  self : SelectedProjectAssetPin,
) -> String {
  self.owner_identity
}

///|
pub fn SelectedProjectAssetPin::asset_identity(
  self : SelectedProjectAssetPin,
) -> String {
  self.asset_identity
}

///|
pub fn SelectedProjectAssetPin::revision(self : SelectedProjectAssetPin) -> Int {
  self.revision
}

///|
pub fn SelectedProjectAssetPin::digest(
  self : SelectedProjectAssetPin,
) -> String {
  self.digest
}

///|
fn SelectedProjectAssetPin::canonical_key(
  self : SelectedProjectAssetPin,
) -> String {
  self.kind.label() +
  "\u{0000}" +
  self.requirement_id +
  "\u{0000}" +
  self.owner_identity +
  "\u{0000}" +
  self.asset_identity +
  "\u{0000}" +
  self.revision.to_string() +
  "\u{0000}" +
  self.digest
}

///|
pub struct ProjectRevisionRecord {
  priv pin : @document.ProjectRevisionPin
  priv document : @model.ProjectDocument
  priv composition_generation : Int64
  priv composition_digest : String
  priv selected_assets : Array[SelectedProjectAssetPin]
}

///|
pub fn ProjectRevisionRecord::new(
  document : @model.ProjectDocument,
  activated : @activation.ActivatedProjectRevision,
) -> ProjectRevisionRecord raise ProjectStorageError {
  let inspection = activated.inspection()
  if !inspection.passes() || !inspection.revision_pin().matches(document) {
    raise ProjectPinMismatch
  }
  let assets = selected_assets_from_dependencies(
    inspection.resolved_dependencies(),
  )
  {
    pin: inspection.revision_pin(),
    document,
    composition_generation: inspection.composition_pin().generation(),
    composition_digest: inspection.composition_pin().digest_hex(),
    selected_assets: assets,
  }
}

///|
fn project_revision_record_from_fields(
  document : @model.ProjectDocument,
  revision : @document.ProjectRevision,
  composition_generation : Int64,
  composition_digest : String,
  selected_assets : Array[SelectedProjectAssetPin],
) -> ProjectRevisionRecord raise ProjectStorageError {
  if composition_generation <= 0L || !valid_storage_digest(composition_digest) {
    raise InvalidStorageRecord("project revision composition pin is invalid")
  }
  ensure_sorted_unique_assets(selected_assets)
  {
    pin: @document.ProjectRevisionPin::new(document, revision),
    document,
    composition_generation,
    composition_digest,
    selected_assets: selected_assets.copy(),
  }
}

///|
pub fn ProjectRevisionRecord::pin(
  self : ProjectRevisionRecord,
) -> @document.ProjectRevisionPin {
  self.pin
}

///|
pub fn ProjectRevisionRecord::document(
  self : ProjectRevisionRecord,
) -> @model.ProjectDocument {
  self.document
}

///|
pub fn ProjectRevisionRecord::composition_generation(
  self : ProjectRevisionRecord,
) -> Int64 {
  self.composition_generation
}

///|
pub fn ProjectRevisionRecord::composition_digest(
  self : ProjectRevisionRecord,
) -> String {
  self.composition_digest
}

///|
pub fn ProjectRevisionRecord::selected_assets(
  self : ProjectRevisionRecord,
) -> Array[SelectedProjectAssetPin] {
  self.selected_assets.copy()
}

///|
pub fn ProjectRevisionRecord::matches_activated(
  self : ProjectRevisionRecord,
  activated : @activation.ActivatedProjectRevision,
) -> Bool {
  let inspection = activated.inspection()
  if self.pin.project_id() != inspection.revision_pin().project_id() ||
    self.pin.revision().value() != inspection.revision_pin().revision().value() ||
    self.pin.document_digest().to_hex() !=
    inspection.revision_pin().document_digest().to_hex() ||
    self.composition_generation != inspection.composition_pin().generation() ||
    self.composition_digest != inspection.composition_pin().digest_hex() {
    return false
  }
  let actual = selected_assets_from_dependencies(
    inspection.resolved_dependencies(),
  ) catch {
    _ => return false
  }
  same_selected_assets(self.selected_assets, actual)
}

///|
pub fn ProjectRevisionRecord::digest_hex(
  self : ProjectRevisionRecord,
) -> String {
  let canonical = try! @isocontent.CanonicalBytes::new(
    ProjectRevisionRecordContent,
    schema_version=PROJECT_REVISION_RECORD_VERSION,
    @utf8.encode(project_revision_record_to_canonical_json(self)),
  )
  canonical.digest().to_hex()
}

///|
priv struct SelectedProjectAssetWire {
  kind : String
  requirement_id : String
  owner_identity : String
  asset_identity : String
  revision : Int
  digest : String
} derive(ToJson, FromJson)

///|
priv struct ProjectRevisionRecordWire {
  schema : String
  version : Int
  revision : String
  canonical_document : String
  composition_generation : String
  composition_digest : String
  selected_assets : Array[SelectedProjectAssetWire]
} derive(ToJson, FromJson)

///|
pub fn project_revision_record_to_canonical_json(
  record : ProjectRevisionRecord,
) -> String {
  let assets : Array[SelectedProjectAssetWire] = []
  for asset in record.selected_assets {
    assets.push({
      kind: asset.kind().label(),
      requirement_id: asset.requirement_id(),
      owner_identity: asset.owner_identity(),
      asset_identity: asset.asset_identity(),
      revision: asset.revision(),
      digest: asset.digest(),
    })
  }
  let wire : ProjectRevisionRecordWire = {
    schema: PROJECT_REVISION_RECORD_SCHEMA,
    version: PROJECT_REVISION_RECORD_VERSION,
    revision: record.pin.revision().value().to_string(),
    canonical_document: @document.project_document_to_canonical_json(
      record.document,
    ),
    composition_generation: record.composition_generation.to_string(),
    composition_digest: record.composition_digest,
    selected_assets: assets,
  }
  ToJson::to_json(wire).stringify()
}

///|
pub fn project_revision_record_from_canonical_json(
  text : String,
) -> ProjectRevisionRecord raise ProjectStorageError {
  let parsed = @json.parse(text[:]) catch {
    error =>
      raise InvalidStorageRecord("invalid revision record JSON: \{Repr(error)}")
  }
  let wire : ProjectRevisionRecordWire = @json.from_json(parsed) catch {
    error =>
      raise InvalidStorageRecord(
        "invalid revision record fields: \{Repr(error)}",
      )
  }
  if ToJson::to_json(wire).stringify() != text ||
    wire.schema != PROJECT_REVISION_RECORD_SCHEMA ||
    wire.version != PROJECT_REVISION_RECORD_VERSION {
    raise InvalidStorageRecord("non-canonical or unsupported revision record")
  }
  let document = @document.project_document_from_canonical_json(
    wire.canonical_document,
  ) catch {
    error =>
      raise InvalidStorageRecord(
        "invalid embedded project document: \{Repr(error)}",
      )
  }
  let revision_value = parse_positive_storage_int64(wire.revision)
  let generation = parse_positive_storage_int64(wire.composition_generation)
  let assets : Array[SelectedProjectAssetPin] = []
  for asset in wire.selected_assets {
    assets.push(
      SelectedProjectAssetPin::new(
        resolved_dependency_kind_from_label(asset.kind),
        asset.requirement_id,
        asset.owner_identity,
        asset.asset_identity,
        asset.revision,
        asset.digest,
      ),
    )
  }
  let record = project_revision_record_from_fields(
    document,
    @document.ProjectRevision::new(revision_value) catch {
      error =>
        raise InvalidStorageRecord("invalid project revision: \{Repr(error)}")
    },
    generation,
    wire.composition_digest,
    assets,
  )
  if project_revision_record_to_canonical_json(record) != text {
    raise InvalidStorageRecord("revision record did not round-trip canonically")
  }
  record
}

///|
fn selected_assets_from_dependencies(
  dependencies : Array[@activation.ResolvedDependency],
) -> Array[SelectedProjectAssetPin] raise ProjectStorageError {
  let assets : Array[SelectedProjectAssetPin] = []
  for dependency in dependencies {
    let (owner_identity, asset_identity) = match dependency.identity() {
      @activation.ObjectContractIdentity(identity) => ("", identity)
      @activation.ProtocolIdentity(identity) => ("", identity)
      @activation.ProfileIdentity(identity) => ("", identity)
      @activation.ProviderManifestIdentity(provider_id, manifest_id) =>
        (provider_id.value(), manifest_id.value())
    }
    assets.push(
      SelectedProjectAssetPin::new(
        dependency.kind(),
        dependency.requirement_id(),
        owner_identity,
        asset_identity,
        dependency.revision(),
        dependency.digest(),
      ),
    )
  }
  assets.sort_by((left, right) => {
    left.canonical_key().compare(right.canonical_key())
  })
  ensure_sorted_unique_assets(assets)
  assets
}

///|
fn ensure_sorted_unique_assets(
  assets : Array[SelectedProjectAssetPin],
) -> Unit raise ProjectStorageError {
  let mut previous : String? = None
  for asset in assets {
    let key = asset.canonical_key()
    match previous {
      Some(value) =>
        if value >= key {
          raise InvalidStorageRecord(
            "selected project assets are not strictly canonical",
          )
        }
      None => ()
    }
    previous = Some(key)
  }
}

///|
fn same_selected_assets(
  left : Array[SelectedProjectAssetPin],
  right : Array[SelectedProjectAssetPin],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for index in 0..<left.length() {
    if left[index].canonical_key() != right[index].canonical_key() {
      return false
    }
  }
  true
}

///|
fn resolved_dependency_kind_from_label(
  label : String,
) -> @activation.ResolvedDependencyKind raise ProjectStorageError {
  match label {
    "object-contract" => @activation.ObjectContractDependency
    "protocol" => @activation.ProtocolDependency
    "profile" => @activation.ProfileDependency
    "provider-manifest" => @activation.ProviderManifestDependency
    _ => raise InvalidStorageRecord("unknown selected asset kind")
  }
}

///|
fn parse_positive_storage_int64(
  text : String,
) -> Int64 raise ProjectStorageError {
  if text.is_empty() || (text.length() > 1 && text[0] == '0') {
    raise InvalidStorageRecord("invalid canonical positive integer")
  }
  let mut value = 0L
  for char in text {
    if char < '0' || char > '9' {
      raise InvalidStorageRecord("invalid canonical positive integer")
    }
    let digit = char.to_int() - '0'.to_int()
    if value > (9_223_372_036_854_775_807L - digit.to_int64()) / 10L {
      raise InvalidStorageRecord("positive integer overflows Int64")
    }
    value = value * 10L + digit.to_int64()
  }
  if value <= 0L {
    raise InvalidStorageRecord("positive integer must be greater than zero")
  }
  value
}
