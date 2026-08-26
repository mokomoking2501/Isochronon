///|
priv enum MoonEcatFullRunLiveAssurancePlanContentDomain {
  MoonEcatFullRunLiveAssurancePlanContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunLiveAssurancePlanContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-full-run-live-assurance-plan"
}

///|
pub(all) enum MoonEcatFullRunAssuranceScopeOwner {
  LockwireLinkOwner
  MoonEcatProtocolOwner
  Cia402ProfileEffectOwner
} derive(Eq, Debug)

///|
pub fn MoonEcatFullRunAssuranceScopeOwner::label(
  self : MoonEcatFullRunAssuranceScopeOwner,
) -> String {
  match self {
    LockwireLinkOwner => "lockwire-link"
    MoonEcatProtocolOwner => "moonecat-protocol"
    Cia402ProfileEffectOwner => "cia402-profile-effect"
  }
}

///|
pub fn MoonEcatFullRunAssuranceScopeOwner::package_id(
  self : MoonEcatFullRunAssuranceScopeOwner,
) -> String {
  match self {
    LockwireLinkOwner => "lockwire/driver/native"
    MoonEcatProtocolOwner =>
      @isochronon_provider.isochronon_provider_package_id()
    Cia402ProfileEffectOwner => @profile_cia402.package_id()
  }
}

///|
pub(all) enum MoonEcatFullRunEvidenceTrack {
  V1OpPdoCoeTrack
  V2DistributedClocksTrack
} derive(Eq, Debug)

///|
pub fn MoonEcatFullRunEvidenceTrack::label(
  self : MoonEcatFullRunEvidenceTrack,
) -> String {
  match self {
    V1OpPdoCoeTrack => "v1-op-pdo-coe"
    V2DistributedClocksTrack => "v2-distributed-clocks"
  }
}

///|
pub struct MoonEcatFullRunAssuranceScopeEntry {
  priv owner : MoonEcatFullRunAssuranceScopeOwner
  priv track : MoonEcatFullRunEvidenceTrack
  priv operation : String
}

///|
fn MoonEcatFullRunAssuranceScopeEntry::make(
  owner : MoonEcatFullRunAssuranceScopeOwner,
  track : MoonEcatFullRunEvidenceTrack,
  operation : String,
) -> MoonEcatFullRunAssuranceScopeEntry {
  { owner, track, operation }
}

///|
pub fn MoonEcatFullRunAssuranceScopeEntry::owner(
  self : MoonEcatFullRunAssuranceScopeEntry,
) -> MoonEcatFullRunAssuranceScopeOwner {
  self.owner
}

///|
pub fn MoonEcatFullRunAssuranceScopeEntry::owner_package_id(
  self : MoonEcatFullRunAssuranceScopeEntry,
) -> String {
  self.owner.package_id()
}

///|
pub fn MoonEcatFullRunAssuranceScopeEntry::track(
  self : MoonEcatFullRunAssuranceScopeEntry,
) -> MoonEcatFullRunEvidenceTrack {
  self.track
}

///|
pub fn MoonEcatFullRunAssuranceScopeEntry::operation(
  self : MoonEcatFullRunAssuranceScopeEntry,
) -> String {
  self.operation
}

///|
pub struct MoonEcatFullRunLiveAssurancePlan {
  priv environment : String
  priv verifier_id : String
  priv protocol_operation_id : String
  priv protocol_operation_revision : Int
  priv protocol_result_schema_id : String
  priv protocol_operation_digest : String
  priv profile_id : String
  priv profile_revision : Int
  priv profile_digest : String
  priv entries : Array[MoonEcatFullRunAssuranceScopeEntry]
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
fn full_run_assurance_entry_compare(
  left : MoonEcatFullRunAssuranceScopeEntry,
  right : MoonEcatFullRunAssuranceScopeEntry,
) -> Int {
  full_run_assurance_text_compare(left.operation(), right.operation())
}

///|
fn full_run_assurance_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    let order = left_bytes[index].to_int() - right_bytes[index].to_int()
    if order != 0 {
      return order
    }
  }
  left_bytes.length() - right_bytes.length()
}

///|
fn full_run_expected_protocol_track(
  operation : String,
) -> MoonEcatFullRunEvidenceTrack raise @application.WorkbenchApplicationError {
  match operation {
    "moonecat.base-coe"
    | "moonecat.cyclic-rxpdo"
    | "moonecat.cyclic-txpdo"
    | "moonecat.cyclic-wkc"
    | "moonecat.esm-op" => V1OpPdoCoeTrack
    "moonecat.dc-register-configuration" | "moonecat.dc-register-lock" =>
      V2DistributedClocksTrack
    unknown =>
      raise @application.InvalidComposition(
        "unknown MoonECAT full-run protocol assurance scope: " + unknown,
      )
  }
}

///|
fn MoonEcatFullRunLiveAssurancePlan::make(
  operation : @isochronon_provider.ProductionOperationContract,
  entries : Array[MoonEcatFullRunAssuranceScopeEntry],
) -> MoonEcatFullRunLiveAssurancePlan raise @application.WorkbenchApplicationError {
  validate_moonecat_full_run_operation(operation)
  let environment = moonecat_full_run_environment
  let verifier_id = moonecat_full_run_verifier_id
  let profile = @profile_cia402.cia402_profile_manifest()
  let sorted = entries.copy()
  sorted.sort_by(full_run_assurance_entry_compare)
  if sorted.length() != 9 {
    raise @application.InvalidComposition(
      "MoonECAT full-run live assurance plan must contain exactly nine scopes",
    )
  }
  for index in 1..<sorted.length() {
    if sorted[index - 1].operation() == sorted[index].operation() {
      raise @application.InvalidComposition(
        "duplicate MoonECAT full-run live assurance operation: " +
        sorted[index].operation(),
      )
    }
  }
  let protocol_scopes : Array[String] = []
  let mut link_count = 0
  let mut profile_count = 0
  for entry in sorted {
    ignore(
      @isoassurance.ClaimRequirement::new(
        operation=entry.operation(),
        environment~,
        verifier_id~,
      ) catch {
        error =>
          raise @application.InvalidComposition(
            "invalid MoonECAT full-run live assurance identity: \{Repr(error)}",
          )
      },
    )
    match entry.owner() {
      LockwireLinkOwner => {
        link_count = link_count + 1
        if entry.operation() != @ar7v_contract.ar7v_link_scope_operation ||
          entry.track() != V1OpPdoCoeTrack {
          raise @application.InvalidComposition(
            "MoonECAT full-run link assurance scope is not exact",
          )
        }
      }
      MoonEcatProtocolOwner => {
        if entry.track() != full_run_expected_protocol_track(entry.operation()) {
          raise @application.InvalidComposition(
            "MoonECAT full-run protocol assurance track is not exact",
          )
        }
        protocol_scopes.push(entry.operation())
      }
      Cia402ProfileEffectOwner => {
        profile_count = profile_count + 1
        if entry.operation() !=
          @profile_cia402.cia402_safe_output_effect_assurance_operation ||
          entry.track() != V1OpPdoCoeTrack {
          raise @application.InvalidComposition(
            "MoonECAT full-run profile effect assurance scope is not exact",
          )
        }
      }
    }
  }
  if link_count != 1 ||
    profile_count != 1 ||
    protocol_scopes != operation.assurance_scopes() {
    raise @application.InvalidComposition(
      "MoonECAT full-run live assurance owner closure is not exact: link=" +
      link_count.to_string() +
      ";profile=" +
      profile_count.to_string() +
      ";protocol=" +
      "\{Repr(protocol_scopes)}" +
      ";expected=" +
      "\{Repr(operation.assurance_scopes())}",
    )
  }
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-live-assurance-plan.v1",
      environment,
      verifier_id,
      operation.operation_id(),
      operation.revision().to_string(),
      operation.result_schema_id(),
      operation.digest(),
      profile.profile_id(),
      profile.revision().to_string(),
      profile.digest_hex(),
      sorted.length().to_string(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  for entry in sorted {
    write_moonecat_composition_field(builder, entry.owner().label())
    write_moonecat_composition_field(builder, entry.owner_package_id())
    write_moonecat_composition_field(builder, entry.track().label())
    write_moonecat_composition_field(builder, entry.operation())
  }
  let canonical = @isocontent.CanonicalBytes::new(
    MoonEcatFullRunLiveAssurancePlanContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run live assurance canonical content: \{Repr(error)}",
      )
  }
  {
    environment,
    verifier_id,
    protocol_operation_id: operation.operation_id(),
    protocol_operation_revision: operation.revision(),
    protocol_result_schema_id: operation.result_schema_id(),
    protocol_operation_digest: operation.digest(),
    profile_id: profile.profile_id(),
    profile_revision: profile.revision(),
    profile_digest: profile.digest_hex(),
    entries: sorted,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn moonecat_full_run_live_assurance_plan() -> MoonEcatFullRunLiveAssurancePlan raise @application.WorkbenchApplicationError {
  let operation = moonecat_full_run_operation_contract()
  let entries = operation
    .assurance_scopes()
    .map(scope => {
      MoonEcatFullRunAssuranceScopeEntry::make(
        MoonEcatProtocolOwner,
        full_run_expected_protocol_track(scope),
        scope,
      )
    })
  entries.push(
    MoonEcatFullRunAssuranceScopeEntry::make(
      LockwireLinkOwner,
      V1OpPdoCoeTrack,
      @ar7v_contract.ar7v_link_scope_operation,
    ),
  )
  entries.push(
    MoonEcatFullRunAssuranceScopeEntry::make(
      Cia402ProfileEffectOwner,
      V1OpPdoCoeTrack,
      @profile_cia402.cia402_safe_output_effect_assurance_operation,
    ),
  )
  MoonEcatFullRunLiveAssurancePlan::make(operation, entries)
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::schema_id(
  _self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  "isochronon.moonecat-full-run-live-assurance-plan.v1"
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::environment(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.environment
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::verifier_id(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.verifier_id
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::protocol_operation_id(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.protocol_operation_id
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::protocol_operation_revision(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> Int {
  self.protocol_operation_revision
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::protocol_result_schema_id(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.protocol_result_schema_id
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::protocol_operation_digest(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.protocol_operation_digest
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::profile_id(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.profile_id
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::profile_revision(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> Int {
  self.profile_revision
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::profile_digest(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.profile_digest
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::entries(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> Array[MoonEcatFullRunAssuranceScopeEntry] {
  self.entries.copy()
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::entries_for_track(
  self : MoonEcatFullRunLiveAssurancePlan,
  track : MoonEcatFullRunEvidenceTrack,
) -> Array[MoonEcatFullRunAssuranceScopeEntry] {
  self.entries.filter(entry => entry.track() == track)
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::assurance_scopes(
  self : MoonEcatFullRunLiveAssurancePlan,
  subject : String,
) -> Array[@isoassurance.AssuranceScope] raise @application.WorkbenchApplicationError {
  self.entries.map(entry => {
    @isoassurance.AssuranceScope::new(
      subject~,
      operation=entry.operation(),
      environment=self.environment,
    ) catch {
      error =>
        raise @application.InvalidComposition(
          "MoonECAT full-run live assurance scope: \{Repr(error)}",
        )
    }
  })
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::canonical_bytes(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunLiveAssurancePlan::digest_hex(
  self : MoonEcatFullRunLiveAssurancePlan,
) -> String {
  self.digest
}
