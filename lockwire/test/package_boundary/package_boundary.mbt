///|
/// MoonBit policy tests for workspace package import boundaries.
///
/// This package owns the architecture rules that used to live inside
/// `check-package-boundaries.ps1`: reverse dependencies, deterministic package
/// purity, wasm/runtime separation, provider harness descriptor-only rules, and
/// native-stub placement. It does not discover tracked files, read `moon.pkg`
/// text, invoke git, or prove live I/O.

///|
pub(all) struct PackageBoundaryDescriptor {
  path : String
  imports : Array[String]
  declares_native_stub : Bool
  declares_native_ffi_target : Bool
  /// Imports declared under `import { ... } for "test"`. These are test-only
  /// dependencies (e.g. linking the runtime under test to construct extenum
  /// kind variants); they are NOT counted by any production boundary rule —
  /// test dependencies are not production architecture violations.
  test_imports : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct PackageBoundaryPolicyReport {
  package_count : Int
  lockwire_reverse_dependency_count : Int
  deterministic_runtime_dependency_count : Int
  wasm_live_runtime_dependency_count : Int
  wasm_zenoh_runtime_dependency_count : Int
  fieldbus_protocol_runtime_dependency_count : Int
  provider_harness_descriptor_dependency_count : Int
  retired_lockwire_dependency_count : Int
  lockwire_core_dependency_count : Int
  isocontract_dependency_count : Int
  concord_runtime_dependency_count : Int
  isoconformance_dependency_shape_count : Int
  isoproject_dependency_shape_count : Int
  retired_isoproject_dependency_count : Int
  native_stub_placement_count : Int
  native_ffi_target_placement_count : Int
  /// Total `for "test"` import count across all packages (visibility only —
  /// test imports are not counted by any production rule and do not affect
  /// `passes()`). Lets the report surface that test deps were observed without
  /// treating them as violations.
  test_import_count : Int
  replaces_git_discovery : Bool
  replaces_moon_pkg_parsing : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn package_boundary_policy_report(
  packages : Array[PackageBoundaryDescriptor],
) -> PackageBoundaryPolicyReport {
  {
    package_count: packages.length(),
    lockwire_reverse_dependency_count: count_lockwire_reverse_dependencies(
      packages,
    ),
    deterministic_runtime_dependency_count: count_deterministic_runtime_deps(
      packages,
    ),
    wasm_live_runtime_dependency_count: count_wasm_live_runtime_deps(packages),
    wasm_zenoh_runtime_dependency_count: count_wasm_zenoh_runtime_deps(packages),
    fieldbus_protocol_runtime_dependency_count: count_fieldbus_protocol_runtime_deps(
      packages,
    ),
    provider_harness_descriptor_dependency_count: count_provider_harness_descriptor_deps(
      packages,
    ),
    retired_lockwire_dependency_count: count_retired_lockwire_dependencies(
      packages,
    ),
    lockwire_core_dependency_count: count_lockwire_core_deps(packages),
    isocontract_dependency_count: count_isocontract_dependencies(packages),
    concord_runtime_dependency_count: count_concord_runtime_dependencies(
      packages,
    ),
    isoconformance_dependency_shape_count: count_isoconformance_dependency_shape(
      packages,
    ),
    isoproject_dependency_shape_count: count_isoproject_dependency_shape(
      packages,
    ),
    retired_isoproject_dependency_count: count_retired_isoproject_dependencies(
      packages,
    ),
    native_stub_placement_count: count_native_stub_placement(packages),
    native_ffi_target_placement_count: count_native_ffi_target_placement(
      packages,
    ),
    test_import_count: count_test_imports(packages),
    replaces_git_discovery: false,
    replaces_moon_pkg_parsing: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
/// Apply the boundary rules to descriptor facts the thin ps1 wrapper collects.
/// The ps1 owns `git ls-files` discovery and `moon.pkg` parsing (imports +
/// native-stub / native-ffi-target detection) and writes a JSON array of
/// `{path, imports, declares_native_stub, declares_native_ffi_target}`; this
/// only unmarshals that array and delegates to `package_boundary_policy_report`.
/// Lenient: a missing or malformed field degrades to an empty descriptor so a
/// violation is reported rather than aborting.
pub fn package_boundary_policy_report_from_json(
  text : String,
) -> PackageBoundaryPolicyReport {
  let parsed = @json.parse(text[:]) catch {
    _ => return package_boundary_policy_report([])
  }
  let descriptors = match parsed {
    Array(items) => {
      let out : Array[PackageBoundaryDescriptor] = []
      for item in items {
        out.push(package_boundary_descriptor_from_json(item))
      }
      out
    }
    _ => []
  }
  package_boundary_policy_report(descriptors)
}

///|
fn package_boundary_descriptor_from_json(
  json : Json,
) -> PackageBoundaryDescriptor {
  match json {
    {
      "path": path,
      "imports": imports,
      "declares_native_stub": stub,
      "declares_native_ffi_target": ffi,
      ..
    } =>
      {
        path: package_boundary_json_string(path),
        imports: package_boundary_json_string_array(imports),
        declares_native_stub: package_boundary_json_bool(stub),
        declares_native_ffi_target: package_boundary_json_bool(ffi),
        test_imports: package_boundary_optional_string_array(
          json, "test_imports",
        ),
      }
    _ =>
      {
        path: "",
        imports: [],
        declares_native_stub: false,
        declares_native_ffi_target: false,
        test_imports: [],
      }
  }
}

///|
fn package_boundary_json_string(json : Json) -> String {
  match json {
    String(value) => value
    _ => ""
  }
}

///|
fn package_boundary_json_bool(json : Json) -> Bool {
  match json {
    True => true
    False => false
    _ => @json.from_json(json) catch { _ => false }
  }
}

///|
fn package_boundary_json_string_array(json : Json) -> Array[String] {
  match json {
    Array(items) => {
      let values : Array[String] = []
      for item in items {
        values.push(package_boundary_json_string(item))
      }
      values
    }
    _ => []
  }
}

///|
/// Extract an optional string array field from a JSON object, returning `[]`
/// when the field is absent (test_imports is optional — ps1 may omit it for
/// packages with no `for "test"` import block).
fn package_boundary_optional_string_array(
  json : Json,
  field : String,
) -> Array[String] {
  match (field, json) {
    ("test_imports", { "test_imports": Array(items), .. }) => {
      let values : Array[String] = []
      for item in items {
        values.push(package_boundary_json_string(item))
      }
      values
    }
    _ => []
  }
}

///|
pub fn PackageBoundaryPolicyReport::passes(
  self : PackageBoundaryPolicyReport,
) -> Bool {
  self.package_count > 0 &&
  self.lockwire_reverse_dependency_count == 0 &&
  self.deterministic_runtime_dependency_count == 0 &&
  self.wasm_live_runtime_dependency_count == 0 &&
  self.wasm_zenoh_runtime_dependency_count == 0 &&
  self.fieldbus_protocol_runtime_dependency_count == 0 &&
  self.provider_harness_descriptor_dependency_count == 0 &&
  self.retired_lockwire_dependency_count == 0 &&
  self.lockwire_core_dependency_count == 0 &&
  self.isocontract_dependency_count == 0 &&
  self.concord_runtime_dependency_count == 0 &&
  self.isoconformance_dependency_shape_count == 0 &&
  self.isoproject_dependency_shape_count == 0 &&
  self.retired_isoproject_dependency_count == 0 &&
  self.native_stub_placement_count == 0 &&
  self.native_ffi_target_placement_count == 0 &&
  !self.replaces_git_discovery &&
  !self.replaces_moon_pkg_parsing &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn count_lockwire_reverse_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) { starts_with(pkg.path, "lockwire/") },
    provider_prefixes(),
  )
}

///|
fn count_deterministic_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) { is_deterministic_lockwire_package(pkg.path) },
    deterministic_forbidden_prefixes(),
  )
}

///|
fn count_wasm_live_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) { pkg.path == "lockwire/wasm/moon.pkg" },
    deterministic_forbidden_prefixes(),
  )
}

///|
fn count_wasm_zenoh_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { pkg.path == "lockwire/wasm/moon.pkg" },
    fn(import_id) { contains_ascii_case_insensitive(import_id, "zenoh") },
  )
}

///|
fn count_fieldbus_protocol_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) {
      starts_with(pkg.path, "fieldbus_core/") &&
      !is_fieldbus_harness_package(pkg.path) &&
      !is_fieldbus_provider_evidence_package(pkg.path) &&
      !is_fieldbus_runtime_adapter_package(pkg.path)
    },
    fieldbus_protocol_forbidden_prefixes(),
  )
}

///|
fn count_provider_harness_descriptor_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_provider_harness_disallowed_imports(packages) +
  count_provider_evidence_disallowed_imports(packages)
}

///|
fn count_provider_harness_disallowed_imports(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let forbidden = provider_harness_forbidden_prefixes()
  count_matching_imports(
    packages,
    fn(pkg) { is_fieldbus_harness_package(pkg.path) },
    fn(import_id) {
      import_id != "mokomoking2501/fieldbus_core/provider_harness_contract" &&
      starts_with_any(import_id, forbidden)
    },
  )
}

///|
fn count_retired_lockwire_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(packages, fn(_pkg) { true }, fn(import_id) {
    is_retired_lockwire_import(import_id)
  })
}

///|
fn count_lockwire_core_deps(packages : Array[PackageBoundaryDescriptor]) -> Int {
  let mut count = 0
  for pkg in packages {
    if pkg.path == "lockwire/core/moon.pkg" {
      count += pkg.imports.length()
    }
  }
  count
}

///|
fn count_isocontract_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let allowed = [
    "mokomoking2501/isocontent", "moonbitlang/core/encoding/utf8", "moonbitlang/core/json",
    "moonbitlang/core/string",
  ]
  count_matching_imports(
    packages,
    fn(pkg) { pkg.path == "isocontract/moon.pkg" },
    fn(import_id) { !allowed.contains(import_id) },
  )
}

///|
fn count_concord_runtime_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "concord/") },
    fn(import_id) {
      starts_with_any(import_id, [
        "mokomoking2501/fieldbus_core", "mokomoking2501/isoconformance", "mokomoking2501/isoproject",
        "mokomoking2501/lockwire", "mokomoking2501/MoonECAT", "mokomoking2501/profinet_master",
      ])
    },
  )
}

///|
fn count_isoconformance_dependency_shape(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let matches = packages.filter(pkg => pkg.path == "isoconformance/moon.pkg")
  if matches.is_empty() {
    return 0
  }
  if matches.length() > 1 {
    return 1
  }
  let imports = matches[0].imports
  let required = [
    "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
    "mokomoking2501/lockwire/trace",
  ]
  let mut count = 0
  for item in required {
    if !imports.contains(item) {
      count += 1
    }
  }
  for item in imports {
    if !required.contains(item) {
      count += 1
    }
  }
  count
}

///|
fn count_isoproject_dependency_shape(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  if !packages.any(pkg => starts_with(pkg.path, "isoproject/")) {
    return 0
  }
  count_exact_package_import_shape(packages, "isoproject/model/moon.pkg", [
    "mokomoking2501/isocontent",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/document/moon.pkg", [
    "mokomoking2501/isocontent", "mokomoking2501/isoproject/model", "moonbitlang/core/encoding/utf8",
    "moonbitlang/core/json", "moonbitlang/core/string",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/activation/moon.pkg", [
    "mokomoking2501/concord", "mokomoking2501/isocontent", "mokomoking2501/isocontract",
    "mokomoking2501/isoproject/document", "mokomoking2501/isoproject/model", "moonbitlang/core/encoding/utf8",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/storage/moon.pkg", [
    "mokomoking2501/isocontent", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
    "mokomoking2501/isoproject/model",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/moon.pkg", [
    "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
    "mokomoking2501/isoproject/model",
  ])
}

///|
fn count_exact_package_import_shape(
  packages : Array[PackageBoundaryDescriptor],
  path : String,
  required : Array[String],
) -> Int {
  let matches = packages.filter(pkg => pkg.path == path)
  if matches.length() != 1 {
    return 1
  }
  let imports = matches[0].imports
  let mut violations = 0
  for item in required {
    if !imports.contains(item) {
      violations += 1
    }
  }
  for item in imports {
    if !required.contains(item) {
      violations += 1
    }
  }
  violations
}

///|
fn count_retired_isoproject_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(packages, fn(_package) { true }, fn(import_id) {
    retired_isoproject_imports().contains(import_id)
  })
}

///|
fn retired_isoproject_imports() -> Array[String] {
  [
    "mokomoking2501/isoproject/bottom_layer_operator_acceptance", "mokomoking2501/isoproject/commissioning",
    "mokomoking2501/isoproject/ingest", "mokomoking2501/isoproject/object_contract_binding",
    "mokomoking2501/isoproject/operator_evidence_package", "mokomoking2501/isoproject/operator_handoff_report",
    "mokomoking2501/isoproject/plan", "mokomoking2501/isoproject/protocol_session_binding",
    "mokomoking2501/isoproject/workbench_artifact_bundle", "mokomoking2501/isoproject/workbench_backend",
    "mokomoking2501/isoproject/workbench_capability_matrix", "mokomoking2501/isoproject/workbench_contract_monitor",
    "mokomoking2501/isoproject/workbench_contract_requirements", "mokomoking2501/isoproject/workbench_interface_discovery",
    "mokomoking2501/isoproject/workbench_library_registry", "mokomoking2501/isoproject/workbench_project_validation",
    "mokomoking2501/isoproject/workbench_protocol_monitor", "mokomoking2501/isoproject/workbench_protocol_sessions",
    "mokomoking2501/isoproject/workbench_report", "mokomoking2501/isoproject/workbench_response_boundary",
    "mokomoking2501/isoproject/workbench_run_plan", "mokomoking2501/isoproject/workbench_runner",
    "mokomoking2501/isoproject/workbench_runtime", "mokomoking2501/isoproject/workbench_server",
    "mokomoking2501/isoproject/workbench_shared", "mokomoking2501/isoproject/workbench_view",
  ]
}

///|
fn count_native_stub_placement(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let mut count = 0
  for pkg in packages {
    if pkg.declares_native_stub && pkg.path != "lockwire/driver/native/moon.pkg" {
      count += 1
    }
  }
  count
}

///|
fn count_native_ffi_target_placement(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let mut count = 0
  for pkg in packages {
    if pkg.declares_native_ffi_target &&
      pkg.path != "lockwire/driver/native/moon.pkg" {
      count += 1
    }
  }
  count
}

///|
/// Total `for "test"` import count across all packages. Visibility only —
/// test imports are not production architecture and are never counted by a
/// boundary rule (they never feed `passes()`).
fn count_test_imports(packages : Array[PackageBoundaryDescriptor]) -> Int {
  let mut count = 0
  for pkg in packages {
    count += pkg.test_imports.length()
  }
  count
}

///|
fn count_import_violations(
  packages : Array[PackageBoundaryDescriptor],
  package_filter : (PackageBoundaryDescriptor) -> Bool,
  forbidden_prefixes : Array[String],
) -> Int {
  count_matching_imports(packages, package_filter, fn(import_id) {
    starts_with_any(import_id, forbidden_prefixes)
  })
}

///|
fn count_matching_imports(
  packages : Array[PackageBoundaryDescriptor],
  package_filter : (PackageBoundaryDescriptor) -> Bool,
  import_filter : (String) -> Bool,
) -> Int {
  let mut count = 0
  for pkg in packages {
    if package_filter(pkg) {
      for import_id in pkg.imports {
        if import_filter(import_id) {
          count += 1
        }
      }
    }
  }
  count
}

///|
fn deterministic_forbidden_prefixes() -> Array[String] {
  let prefixes = Array::new()
  append_all(prefixes, real_only_lockwire_prefixes())
  append_all(prefixes, provider_prefixes())
  prefixes
}

///|
fn fieldbus_protocol_forbidden_prefixes() -> Array[String] {
  let prefixes = Array::new()
  append_all(prefixes, real_only_lockwire_prefixes())
  prefixes
}

///|
fn provider_harness_forbidden_prefixes() -> Array[String] {
  let prefixes = Array::new()
  append_all(prefixes, real_only_lockwire_prefixes())
  append_all(prefixes, provider_prefixes())
  prefixes
}

///|
fn provider_evidence_allowed_imports() -> Array[String] {
  [
    "mokomoking2501/fieldbus_core/moonecat_master_harness", "mokomoking2501/fieldbus_core/profinet_master_harness",
    "mokomoking2501/fieldbus_core/provider_harness_contract", "moonbitlang/core/encoding/utf8",
    "moonbitlang/core/json",
  ]
}

///|
fn count_provider_evidence_disallowed_imports(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let allowed = provider_evidence_allowed_imports()
  count_matching_imports(
    packages,
    fn(pkg) { is_fieldbus_provider_evidence_package(pkg.path) },
    fn(import_id) { !allowed.any(fn(allowed_id) { allowed_id == import_id }) },
  )
}

///|
fn real_only_lockwire_prefixes() -> Array[String] {
  [
    "mokomoking2501/lockwire/driver/native", "mokomoking2501/lockwire/driver/embedded",
  ]
}

///|
fn is_retired_lockwire_import(import_id : String) -> Bool {
  import_id == "mokomoking2501/lockwire/driver" ||
  starts_with_any(import_id, [
    "mokomoking2501/lockwire/observe", "mokomoking2501/lockwire/live_transport",
    "mokomoking2501/lockwire/os", "mokomoking2501/lockwire/hal", "mokomoking2501/lockwire/reactor",
    "mokomoking2501/lockwire/plugin",
  ])
}

///|
fn provider_prefixes() -> Array[String] {
  [
    "mokomoking2501/fieldbus_core", "mokomoking2501/profinet_master", "mokomoking2501/MoonECAT",
    "mokomoking2501/concord", "mokomoking2501/isocontract",
  ]
}

///|
fn is_deterministic_lockwire_package(path : String) -> Bool {
  path == "lockwire/backends/moon.pkg" ||
  path == "lockwire/clock/moon.pkg" ||
  path == "lockwire/core/moon.pkg" ||
  path == "lockwire/fault/moon.pkg" ||
  path == "lockwire/resource/moon.pkg" ||
  path == "lockwire/runtime/moon.pkg" ||
  path == "lockwire/scenario/moon.pkg" ||
  path == "lockwire/sim/moon.pkg" ||
  path == "lockwire/trace/moon.pkg" ||
  path == "lockwire/wasm/moon.pkg"
}

///|
fn is_fieldbus_harness_package(path : String) -> Bool {
  starts_with(path, "fieldbus_core/") && contains(path, "_harness/moon.pkg")
}

///|
fn is_fieldbus_provider_evidence_package(path : String) -> Bool {
  path == "fieldbus_core/provider_handoff_evidence/moon.pkg"
}

///|
fn is_fieldbus_runtime_adapter_package(path : String) -> Bool {
  path == "fieldbus_core/moonecat_live_adapter/moon.pkg" ||
  path == "fieldbus_core/profinet_live_adapter/moon.pkg"
}

///|
fn starts_with_any(value : String, prefixes : Array[String]) -> Bool {
  for prefix in prefixes {
    if starts_with(value, prefix) {
      return true
    }
  }
  false
}

///|
fn starts_with(value : String, prefix : String) -> Bool {
  value.length() >= prefix.length() && value[:prefix.length()] == prefix
}

///|
fn contains(value : String, needle : String) -> Bool {
  value.contains(needle)
}

///|
fn contains_ascii_case_insensitive(value : String, needle : String) -> Bool {
  value.to_lower().contains(needle.to_lower())
}

///|
fn append_all(items : Array[String], additions : Array[String]) -> Unit {
  for item in additions {
    items.push(item)
  }
}
