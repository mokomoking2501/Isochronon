///|
/// Tracked Lockwire source fact collected by the thin PowerShell wrapper.
pub(all) struct LockwireProductionSource {
  path : String
  content : String
  generated_interface_required : Bool
  generated_interface_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct LockwireProductionVocabularyReport {
  source_count : Int
  production_source_count : Int
  exempt_source_count : Int
  violation_count : Int
  violation_paths : Array[String]
  generated_interface_requirement_count : Int
  generated_interface_present_count : Int
  missing_generated_interface_count : Int
  root_facade_interface_count : Int
  root_facade_lockwire_import_count : Int
  root_facade_allowed_import_count : Int
  root_facade_import_violation_count : Int
  root_facade_surface_violation_count : Int
  root_facade_structural_violation_count : Int
  root_facade_structural_violation_paths : Array[String]
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn LockwireProductionVocabularyReport::passes(
  self : LockwireProductionVocabularyReport,
) -> Bool {
  self.source_count > 0 &&
  self.production_source_count > 0 &&
  self.violation_count == 0 &&
  self.violation_paths.is_empty() &&
  self.generated_interface_requirement_count > 0 &&
  self.missing_generated_interface_count == 0 &&
  self.root_facade_interface_count == 1 &&
  self.root_facade_structural_violation_count == 0 &&
  self.root_facade_structural_violation_paths.is_empty() &&
  !self.live_io_evidence
}

///|
pub fn lockwire_production_vocabulary_report(
  sources : Array[LockwireProductionSource],
) -> LockwireProductionVocabularyReport {
  let violation_paths : Array[String] = []
  let mut production_source_count = 0
  let mut exempt_source_count = 0
  let mut violation_count = 0
  let mut generated_interface_requirement_count = 0
  let mut generated_interface_present_count = 0
  let mut missing_generated_interface_count = 0
  let mut root_facade_interface_count = 0
  let mut root_facade_lockwire_import_count = 0
  let mut root_facade_allowed_import_count = 0
  let mut root_facade_import_violation_count = 0
  let mut root_facade_surface_violation_count = 0
  let mut root_facade_structural_violation_count = 0
  let root_facade_structural_violation_paths : Array[String] = []
  for source in sources {
    if source.generated_interface_required {
      generated_interface_requirement_count += 1
      if source.generated_interface_present {
        generated_interface_present_count += 1
      } else {
        missing_generated_interface_count += 1
      }
    }
    if is_lockwire_production_source(source.path) {
      production_source_count += 1
      let mut source_has_violation = false
      for term in lockwire_forbidden_production_terms() {
        if contains_ascii_case_insensitive(source.content, term) {
          violation_count += 1
          source_has_violation = true
        }
      }
      if source_has_violation {
        violation_paths.push(source.path)
      }
      if source.path == "lockwire/pkg.generated.mbti" {
        root_facade_interface_count += 1
        root_facade_lockwire_import_count += count_root_facade_lockwire_imports(
          source.content,
        )
        root_facade_allowed_import_count += count_root_facade_allowed_imports(
          source.content,
        )
        let import_violation_count = root_facade_import_violations(
          source.content,
        )
        let surface_violation_count = root_facade_surface_violations(
          source.content,
        )
        root_facade_import_violation_count += import_violation_count
        root_facade_surface_violation_count += surface_violation_count
        let structural_violation_count = import_violation_count +
          surface_violation_count
        root_facade_structural_violation_count += structural_violation_count
        if structural_violation_count > 0 {
          root_facade_structural_violation_paths.push(source.path)
        }
      }
    } else {
      exempt_source_count += 1
    }
  }
  {
    source_count: sources.length(),
    production_source_count,
    exempt_source_count,
    violation_count,
    violation_paths,
    generated_interface_requirement_count,
    generated_interface_present_count,
    missing_generated_interface_count,
    root_facade_interface_count,
    root_facade_lockwire_import_count,
    root_facade_allowed_import_count,
    root_facade_import_violation_count,
    root_facade_surface_violation_count,
    root_facade_structural_violation_count,
    root_facade_structural_violation_paths,
    live_io_evidence: false,
  }
}

///|
pub fn lockwire_production_vocabulary_report_from_json(
  text : String,
) -> LockwireProductionVocabularyReport {
  let parsed = @json.parse(text[:]) catch {
    _ => return lockwire_production_vocabulary_report([])
  }
  let sources = match parsed {
    Array(items) => {
      let out : Array[LockwireProductionSource] = []
      for item in items {
        out.push(lockwire_production_source_from_json(item))
      }
      out
    }
    _ => []
  }
  lockwire_production_vocabulary_report(sources)
}

///|
pub(all) struct IsoProjectProductionVocabularyReport {
  source_count : Int
  production_source_count : Int
  retired_surface_violation_count : Int
  violation_paths : Array[String]
  root_facade_interface_count : Int
  root_facade_required_surface_missing_count : Int
  persistent_trait_count : Int
  persistent_trait_shape_violation_count : Int
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn IsoProjectProductionVocabularyReport::passes(
  self : IsoProjectProductionVocabularyReport,
) -> Bool {
  self.source_count > 0 &&
  self.production_source_count > 0 &&
  self.retired_surface_violation_count == 0 &&
  self.violation_paths.is_empty() &&
  self.root_facade_interface_count == 1 &&
  self.root_facade_required_surface_missing_count == 0 &&
  self.persistent_trait_count == 3 &&
  self.persistent_trait_shape_violation_count == 0 &&
  !self.live_io_evidence
}

///|
pub fn isoproject_production_vocabulary_report(
  sources : Array[LockwireProductionSource],
) -> IsoProjectProductionVocabularyReport {
  let violation_paths : Array[String] = []
  let mut production_source_count = 0
  let mut retired_surface_violation_count = 0
  let mut root_facade_interface_count = 0
  let mut root_facade_required_surface_missing_count = 0
  let mut persistent_trait_count = 0
  let mut persistent_trait_shape_violation_count = 0
  for source in sources {
    if is_isoproject_production_source(source.path) {
      production_source_count += 1
      let mut source_has_violation = false
      for term in isoproject_retired_surface_terms() {
        if source.content.contains(term) {
          retired_surface_violation_count += 1
          source_has_violation = true
        }
      }
      if source.path == "isoproject/pkg.generated.mbti" {
        root_facade_interface_count += 1
        for term in isoproject_required_root_surface_terms() {
          if !source.content.contains(term) {
            root_facade_required_surface_missing_count += 1
            source_has_violation = true
          }
        }
      }
      if source.path == "isoproject/storage/storage.mbt" {
        let expected = [
          "pub(open) trait ProjectRevisionStore", "pub(open) trait RunJournalStore",
          "pub(open) trait ArtifactStore",
        ]
        for term in expected {
          let count = count_text_occurrences(source.content, term)
          persistent_trait_count += count
          if count != 1 {
            persistent_trait_shape_violation_count += 1
            source_has_violation = true
          }
        }
        let total = count_text_occurrences(source.content, "pub(open) trait ")
        if total != expected.length() {
          persistent_trait_shape_violation_count += 1
          source_has_violation = true
        }
      } else if source.path == "isoproject/storage/filesystem.mbt" {
        let expected = count_text_occurrences(
          source.content,
          "pub(open) trait StorageFileSystem",
        )
        let total = count_text_occurrences(source.content, "pub(open) trait ")
        if expected != 1 || total != 1 {
          persistent_trait_shape_violation_count += 1
          source_has_violation = true
        }
      } else if source.path.has_prefix("isoproject/storage/") &&
        source.path.has_suffix(".mbt") &&
        source.content.contains("pub(open) trait ") {
        persistent_trait_shape_violation_count += 1
        source_has_violation = true
      }
      if source_has_violation {
        violation_paths.push(source.path)
      }
    }
  }
  {
    source_count: sources.length(),
    production_source_count,
    retired_surface_violation_count,
    violation_paths,
    root_facade_interface_count,
    root_facade_required_surface_missing_count,
    persistent_trait_count,
    persistent_trait_shape_violation_count,
    live_io_evidence: false,
  }
}

///|
pub fn isoproject_production_vocabulary_report_from_json(
  text : String,
) -> IsoProjectProductionVocabularyReport {
  let parsed = @json.parse(text[:]) catch {
    _ => return isoproject_production_vocabulary_report([])
  }
  let sources = match parsed {
    Array(items) => {
      let out : Array[LockwireProductionSource] = []
      for item in items {
        out.push(lockwire_production_source_from_json(item))
      }
      out
    }
    _ => []
  }
  isoproject_production_vocabulary_report(sources)
}

///|
fn is_isoproject_production_source(path : String) -> Bool {
  starts_with(path, "isoproject/") &&
  !path.contains("_test.mbt") &&
  !path.contains("_wbtest.mbt") &&
  (path.has_suffix(".mbt") || path.has_suffix(".mbti"))
}

///|
fn isoproject_retired_surface_terms() -> Array[String] {
  [
    "pub struct IsoProject", "type IsoProject", "RuntimeProfile", "LibraryRegistry",
    "ProjectAssetRef", "ProjectAssetKind", "ProviderSlot", "ProtocolAdapterBinding",
    "RunTestPlan", "lockwire_backend", "source_path", "source_symbol", "observation_source_id",
  ]
}

///|
fn isoproject_required_root_surface_terms() -> Array[String] {
  [
    "ProjectDocument", "ProjectInspection", "ActivatedProjectRevision", "RunnableRevision",
    "RunProfilePlan", "RunnerAssignment",
  ]
}

///|
fn count_text_occurrences(text : String, needle : String) -> Int {
  if needle.is_empty() {
    return 0
  }
  text.split(needle).length() - 1
}

///|
fn lockwire_production_source_from_json(
  json : Json,
) -> LockwireProductionSource {
  match json {
    { "path": path, "content": content, .. } =>
      {
        path: package_boundary_json_string(path),
        content: package_boundary_json_string(content),
        generated_interface_required: lockwire_optional_source_bool(
          json, "generated_interface_required",
        ),
        generated_interface_present: lockwire_optional_source_bool(
          json, "generated_interface_present",
        ),
      }
    _ =>
      {
        path: "",
        content: "",
        generated_interface_required: false,
        generated_interface_present: false,
      }
  }
}

///|
fn lockwire_optional_source_bool(json : Json, field : String) -> Bool {
  match (field, json) {
    (
      "generated_interface_required",
      { "generated_interface_required": True, .. },
    ) => true
    ("generated_interface_present", { "generated_interface_present": True, .. }) =>
      true
    _ => false
  }
}

///|
fn is_lockwire_production_source(path : String) -> Bool {
  starts_with(path, "lockwire/") &&
  !starts_with(path, "lockwire/test/") &&
  !path.contains("_test.mbt") &&
  !path.contains("_wbtest.mbt") &&
  (path.has_suffix(".mbt") || path.has_suffix(".mbti"))
}

///|
fn root_facade_import_violations(content : String) -> Int {
  let mut violation_count = 0
  for raw_line in content.split("\n") {
    let line = raw_line.trim().to_owned()
    if line.contains("\"mokomoking2501/lockwire/") {
      if !root_facade_import_allowed(line) {
        violation_count += 1
      }
    }
  }
  if count_root_facade_allowed_imports(content) !=
    root_facade_allowed_imports().length() {
    violation_count += 1
  }
  violation_count
}

///|
fn count_root_facade_lockwire_imports(content : String) -> Int {
  let mut count = 0
  for raw_line in content.split("\n") {
    if raw_line.contains("\"mokomoking2501/lockwire/") {
      count += 1
    }
  }
  count
}

///|
fn count_root_facade_allowed_imports(content : String) -> Int {
  let mut count = 0
  for import_id in root_facade_allowed_imports() {
    if content.contains("\"\{import_id}\"") {
      count += 1
    }
  }
  count
}

///|
fn root_facade_surface_violations(content : String) -> Int {
  let mut violation_count = 0
  for term in root_facade_forbidden_surface_terms() {
    if contains_ascii_case_insensitive(content, term) {
      violation_count += 1
    }
  }
  violation_count
}

///|
fn root_facade_import_allowed(line : String) -> Bool {
  root_facade_allowed_imports().any(fn(import_id) {
    line.contains("\"\{import_id}\"")
  })
}

///|
fn root_facade_allowed_imports() -> Array[String] {
  [
    "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/clock", "mokomoking2501/lockwire/core",
    "mokomoking2501/lockwire/fault", "mokomoking2501/lockwire/resource", "mokomoking2501/lockwire/runtime",
    "mokomoking2501/lockwire/scenario", "mokomoking2501/lockwire/sim", "mokomoking2501/lockwire/trace",
  ]
}

///|
fn root_facade_forbidden_surface_terms() -> Array[String] {
  [
    "fixture", "manual_smoke", "manual-smoke", "native_backend_registration", "embedded_backend_registration",
    "driver_", "live_transport", "reactor_", "hal_", "os_", "npcap", "raw_socket",
  ]
}

///|
fn lockwire_forbidden_production_terms() -> Array[String] {
  [
    "moonecat", "profinet", "ethercat", "pdo", "sdo", "wkc", "cia402", "cia 402",
    "mpst", "object contract",
  ]
}
