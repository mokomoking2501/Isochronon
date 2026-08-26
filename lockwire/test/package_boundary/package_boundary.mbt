///|
/// Structured workspace package facts collected by the thin PowerShell
/// wrapper. Policy lives here; discovery and `moon.pkg` parsing do not.
pub(all) struct PackageBoundaryDescriptor {
  path : String
  imports : Array[String]
  declares_native_stub : Bool
  declares_native_ffi_target : Bool
  test_imports : Array[String]
} derive(Eq, Debug)

///|
/// Architecture-reset package DAG report. Every count is a production-import violation count;
/// test-only imports are observed but do not define production architecture.
pub(all) struct PackageBoundaryPolicyReport {
  package_count : Int
  fieldbus_reference_count : Int
  lockwire_upward_dependency_count : Int
  deterministic_runtime_dependency_count : Int
  wasm_live_runtime_dependency_count : Int
  wasm_zenoh_runtime_dependency_count : Int
  profile_dependency_violation_count : Int
  provider_contracts_dependency_violation_count : Int
  provider_cross_dependency_count : Int
  isoproject_provider_dependency_count : Int
  retired_lockwire_dependency_count : Int
  lockwire_core_dependency_count : Int
  moonecat_core_lockwire_dependency_count : Int
  isocontract_dependency_count : Int
  concord_runtime_dependency_count : Int
  isoconformance_dependency_shape_count : Int
  isoassurance_dependency_shape_count : Int
  isoproject_dependency_shape_count : Int
  retired_isoproject_dependency_count : Int
  workbench_api_dependency_violation_count : Int
  workbench_frontend_dependency_violation_count : Int
  workbench_application_concrete_dependency_count : Int
  ar7v_verifier_dependency_shape_count : Int
  native_stub_placement_count : Int
  native_ffi_target_placement_count : Int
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
    fieldbus_reference_count: count_fieldbus_references(packages),
    lockwire_upward_dependency_count: count_lockwire_upward_dependencies(
      packages,
    ),
    deterministic_runtime_dependency_count: count_deterministic_runtime_deps(
      packages,
    ),
    wasm_live_runtime_dependency_count: count_wasm_live_runtime_deps(packages),
    wasm_zenoh_runtime_dependency_count: count_wasm_zenoh_runtime_deps(packages),
    profile_dependency_violation_count: count_profile_dependency_violations(
      packages,
    ),
    provider_contracts_dependency_violation_count: count_provider_contracts_dependency_violations(
      packages,
    ),
    provider_cross_dependency_count: count_provider_cross_dependencies(packages),
    isoproject_provider_dependency_count: count_isoproject_provider_dependencies(
      packages,
    ),
    retired_lockwire_dependency_count: count_retired_lockwire_dependencies(
      packages,
    ),
    lockwire_core_dependency_count: count_lockwire_core_deps(packages),
    moonecat_core_lockwire_dependency_count: count_moonecat_core_lockwire_dependencies(
      packages,
    ),
    isocontract_dependency_count: count_isocontract_dependencies(packages),
    concord_runtime_dependency_count: count_concord_runtime_dependencies(
      packages,
    ),
    isoconformance_dependency_shape_count: count_isoconformance_dependency_shape(
      packages,
    ),
    isoassurance_dependency_shape_count: count_isoassurance_dependency_shape(
      packages,
    ),
    isoproject_dependency_shape_count: count_isoproject_dependency_shape(
      packages,
    ),
    retired_isoproject_dependency_count: count_retired_isoproject_dependencies(
      packages,
    ),
    workbench_api_dependency_violation_count: count_workbench_api_dependency_violations(
      packages,
    ),
    workbench_frontend_dependency_violation_count: count_workbench_frontend_dependency_violations(
      packages,
    ),
    workbench_application_concrete_dependency_count: count_workbench_application_concrete_dependencies(
      packages,
    ),
    ar7v_verifier_dependency_shape_count: count_ar7v_verifier_dependency_shape(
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
pub fn PackageBoundaryPolicyReport::passes(
  self : PackageBoundaryPolicyReport,
) -> Bool {
  self.package_count > 0 &&
  self.fieldbus_reference_count == 0 &&
  self.lockwire_upward_dependency_count == 0 &&
  self.deterministic_runtime_dependency_count == 0 &&
  self.wasm_live_runtime_dependency_count == 0 &&
  self.wasm_zenoh_runtime_dependency_count == 0 &&
  self.profile_dependency_violation_count == 0 &&
  self.provider_contracts_dependency_violation_count == 0 &&
  self.provider_cross_dependency_count == 0 &&
  self.isoproject_provider_dependency_count == 0 &&
  self.retired_lockwire_dependency_count == 0 &&
  self.lockwire_core_dependency_count == 0 &&
  self.moonecat_core_lockwire_dependency_count == 0 &&
  self.isocontract_dependency_count == 0 &&
  self.concord_runtime_dependency_count == 0 &&
  self.isoconformance_dependency_shape_count == 0 &&
  self.isoassurance_dependency_shape_count == 0 &&
  self.isoproject_dependency_shape_count == 0 &&
  self.retired_isoproject_dependency_count == 0 &&
  self.workbench_api_dependency_violation_count == 0 &&
  self.workbench_frontend_dependency_violation_count == 0 &&
  self.workbench_application_concrete_dependency_count == 0 &&
  self.ar7v_verifier_dependency_shape_count == 0 &&
  self.native_stub_placement_count == 0 &&
  self.native_ffi_target_placement_count == 0 &&
  !self.replaces_git_discovery &&
  !self.replaces_moon_pkg_parsing &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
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
fn count_fieldbus_references(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let mut count = 0
  for pkg in packages {
    if starts_with(pkg.path, "fieldbus_core/") ||
      pkg.path == "fieldbus_core/moon.pkg" {
      count += 1
    }
    for import_id in pkg.imports {
      if starts_with(import_id, "mokomoking2501/fieldbus_core") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_lockwire_upward_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "lockwire/") },
    fn(import_id) { starts_with_any(import_id, lockwire_upward_prefixes()) },
  )
}

///|
fn count_deterministic_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) { is_deterministic_lockwire_package(pkg.path) },
    real_only_lockwire_prefixes(),
  )
}

///|
fn count_wasm_live_runtime_deps(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_import_violations(
    packages,
    fn(pkg) { pkg.path == "lockwire/wasm/moon.pkg" },
    real_only_lockwire_prefixes(),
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
fn count_profile_dependency_violations(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "profile_") },
    fn(import_id) {
      starts_with_any(import_id, [
        "mokomoking2501/lockwire", "mokomoking2501/provider_", "mokomoking2501/isoproject",
        "mokomoking2501/isoconformance", "mokomoking2501/MoonECAT", "mokomoking2501/profinet_master",
      ])
    },
  )
}

///|
fn count_provider_contracts_dependency_violations(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "provider_contracts/") },
    fn(import_id) {
      let owner = provider_owner_from_import(import_id)
      owner != "" && owner != "provider_contracts"
    },
  )
}

///|
fn count_provider_cross_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let mut count = 0
  for pkg in packages {
    let owner = provider_owner_from_path(pkg.path)
    if owner != "" && owner != "provider_contracts" {
      for import_id in pkg.imports {
        let dependency = provider_owner_from_import(import_id)
        if dependency != "" &&
          dependency != "provider_contracts" &&
          dependency != owner {
          count += 1
        }
      }
    }
  }
  count
}

///|
fn count_isoproject_provider_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "isoproject/") },
    fn(import_id) {
      starts_with(import_id, "mokomoking2501/provider_") ||
      starts_with(import_id, "mokomoking2501/profile_") ||
      starts_with(import_id, "mokomoking2501/MoonECAT") ||
      starts_with(import_id, "mokomoking2501/profinet_master")
    },
  )
}

///|
fn count_workbench_api_dependency_violations(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "workbench_api/") },
    fn(import_id) { starts_with(import_id, "mokomoking2501/") },
  )
}

///|
fn count_workbench_frontend_dependency_violations(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "isoproject_workbench_frontend/") },
    fn(import_id) {
      starts_with(import_id, "mokomoking2501/") &&
      !starts_with(import_id, "mokomoking2501/workbench_api")
    },
  )
}

///|
fn count_workbench_application_concrete_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "workbench_server/application/") },
    fn(import_id) {
      (
        starts_with(import_id, "mokomoking2501/provider_") &&
        !starts_with(import_id, "mokomoking2501/provider_contracts")
      ) ||
      starts_with(import_id, "mokomoking2501/profile_") ||
      starts_with(import_id, "mokomoking2501/MoonECAT") ||
      starts_with(import_id, "mokomoking2501/profinet_master")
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
fn count_moonecat_core_lockwire_dependencies(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  count_matching_imports(
    packages,
    fn(pkg) { starts_with(pkg.path, "MoonECAT/main_device/") },
    fn(import_id) { starts_with(import_id, "mokomoking2501/lockwire") },
  )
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
        "mokomoking2501/provider_", "mokomoking2501/profile_", "mokomoking2501/isoconformance",
        "mokomoking2501/isoproject", "mokomoking2501/lockwire", "mokomoking2501/MoonECAT",
        "mokomoking2501/profinet_master",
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
  count_import_shape(matches[0].imports, [
    "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
    "mokomoking2501/lockwire/trace",
  ])
}

///|
fn count_isoproject_dependency_shape(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  if !packages.any(pkg => starts_with(pkg.path, "isoproject/")) {
    return 0
  }
  count_exact_package_import_shape(packages, "isoproject/model/moon.pkg", [
    "mokomoking2501/isoassurance", "mokomoking2501/isocontent",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/document/moon.pkg", [
    "mokomoking2501/isoassurance", "mokomoking2501/isocontent", "mokomoking2501/isoproject/model",
    "moonbitlang/core/encoding/utf8", "moonbitlang/core/json", "moonbitlang/core/string",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/activation/moon.pkg", [
    "mokomoking2501/concord", "mokomoking2501/isoassurance", "mokomoking2501/isocontent",
    "mokomoking2501/isocontract", "mokomoking2501/isoproject/document", "mokomoking2501/isoproject/model",
    "moonbitlang/core/encoding/utf8",
  ]) +
  count_exact_package_import_shape(packages, "isoproject/storage/moon.pkg", [
    "mokomoking2501/isocontent", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
    "mokomoking2501/isoproject/model", "moonbitlang/core/encoding/utf8", "moonbitlang/core/json",
  ]) +
  count_exact_package_import_shape(
    packages,
    "isoproject/storage/native/moon.pkg",
    ["mokomoking2501/isoproject/storage", "moonbitlang/core/encoding/utf8"],
  ) +
  count_exact_package_import_shape(
    packages,
    "isoproject/production_admission/moon.pkg",
    [
      "mokomoking2501/isocontent", "mokomoking2501/isoassurance", "mokomoking2501/isoproject/activation",
      "mokomoking2501/isoproject/model", "mokomoking2501/isoproject/storage", "moonbitlang/core/encoding/utf8",
    ],
  ) +
  count_exact_package_import_shape(packages, "isoproject/moon.pkg", [
    "mokomoking2501/isoassurance", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
    "mokomoking2501/isoproject/model", "mokomoking2501/isoproject/production_admission",
  ])
}

///|
fn count_isoassurance_dependency_shape(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  if !packages.any(pkg => starts_with(pkg.path, "isoassurance/")) {
    return 0
  }
  count_exact_package_import_shape(packages, "isoassurance/moon.pkg", [
    "hustcer/ed25519", "mokomoking2501/isocontent", "moonbitlang/core/encoding/utf8",
    "moonbitlang/core/string",
  ])
}

///|
fn count_ar7v_verifier_dependency_shape(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  if !packages.any(pkg => starts_with(pkg.path, "workbench_server/ar7v_")) &&
    !packages.any(pkg => {
      pkg.path == "workbench_server/cmd/ar7v_verifier/moon.pkg"
    }) {
    return 0
  }
  count_exact_package_import_shape(
    packages,
    "workbench_server/ar7v_contract/moon.pkg",
    [
      "mokomoking2501/isoassurance", "mokomoking2501/isoproject/verification_run",
      "moonbitlang/core/encoding/utf8", "moonbitlang/core/string", "moonbitlang/x/crypto",
    ],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/ar7v_deployment/moon.pkg",
    [
      "mokomoking2501/isoassurance", "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/workbench_server/ar7v_contract",
      "mokomoking2501/workbench_server/ar7v_policy",
    ],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/ar7v_policy/moon.pkg",
    [
      "mokomoking2501/MoonECAT/isochronon_provider", "mokomoking2501/isoassurance",
      "mokomoking2501/workbench_server/ar7v_contract",
    ],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/ar7v_host/moon.pkg",
    ["moonbitlang/core/encoding/utf8"],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/cmd/ar7v_verifier/moon.pkg",
    [
      "hustcer/ed25519", "mokomoking2501/MoonECAT/datalink", "mokomoking2501/MoonECAT/isochronon_provider",
      "mokomoking2501/MoonECAT/isochronon_provider/verification", "mokomoking2501/MoonECAT/network_plan",
      "mokomoking2501/isoassurance", "mokomoking2501/isocontent", "mokomoking2501/isoproject/model",
      "mokomoking2501/isoproject/storage", "mokomoking2501/isoproject/storage/native",
      "mokomoking2501/isoproject/verification_run", "mokomoking2501/lockwire/capture/native_process",
      "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/clock",
      "mokomoking2501/lockwire/trace", "mokomoking2501/profile_cia402", "mokomoking2501/workbench_server/ar7v_contract",
      "mokomoking2501/workbench_server/ar7v_host", "mokomoking2501/workbench_server/composition",
      "mokomoking2501/workbench_server/fixed_npcap_target", "mokomoking2501/workbench_server/moonecat_full_run_native_artifact",
      "moonbitlang/core/encoding/utf8", "moonbitlang/core/env", "moonbitlang/core/string",
    ],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/moonecat_full_run_native_artifact/moon.pkg",
    [
      "mokomoking2501/isocontent", "mokomoking2501/isoproject/verification_run",
      "mokomoking2501/lockwire/runtime", "mokomoking2501/workbench_server/composition",
      "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/encoding/utf8",
      "moonbitlang/core/string",
    ],
  ) +
  count_exact_package_import_shape(packages, "workbench_server/ar7v/moon.pkg", [
    "mokomoking2501/MoonECAT/isochronon_provider", "mokomoking2501/isocontent", "mokomoking2501/isoassurance",
    "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/model", "mokomoking2501/isoproject/verification_run",
    "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/capture/native_process",
    "mokomoking2501/lockwire/clock", "mokomoking2501/lockwire/driver/native", "mokomoking2501/lockwire/runtime",
    "mokomoking2501/lockwire/trace", "mokomoking2501/workbench_server/ar7v_host",
    "mokomoking2501/workbench_server/composition", "mokomoking2501/workbench_server/ar7v_contract",
    "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/encoding/utf8",
  ]) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/fixed_npcap_target/moon.pkg",
    [
      "mokomoking2501/isocontent", "mokomoking2501/lockwire/capture/native_process",
      "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/driver/native",
      "mokomoking2501/lockwire/fault", "mokomoking2501/lockwire/runtime", "moonbitlang/core/encoding/utf8",
    ],
  ) +
  count_exact_package_import_shape(
    packages,
    "workbench_server/cmd/fixed_npcap_preflight/moon.pkg",
    [
      "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/env",
      "moonbitlang/x/sys",
    ],
  ) +
  packages
  .filter(pkg => pkg.path == "workbench_server/cmd/ar7m7/moon.pkg")
  .length()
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
  count_import_shape(matches[0].imports, required)
}

///|
fn count_import_shape(imports : Array[String], required : Array[String]) -> Int {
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
    "mokomoking2501/isoproject/workbench_project_document",
  ]
}

///|
fn count_native_stub_placement(
  packages : Array[PackageBoundaryDescriptor],
) -> Int {
  let mut count = 0
  for pkg in packages {
    if pkg.declares_native_stub &&
      pkg.path != "lockwire/driver/native/moon.pkg" &&
      pkg.path != "lockwire/capture/native_process/moon.pkg" &&
      pkg.path != "workbench_server/ar7v_host/moon.pkg" &&
      pkg.path != "isoproject/storage/native/moon.pkg" {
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
      pkg.path != "lockwire/driver/native/moon.pkg" &&
      pkg.path != "lockwire/capture/native_process/moon.pkg" &&
      pkg.path != "workbench_server/ar7v_host/moon.pkg" &&
      pkg.path != "isoproject/storage/native/moon.pkg" {
      count += 1
    }
  }
  count
}

///|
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
fn lockwire_upward_prefixes() -> Array[String] {
  [
    "mokomoking2501/provider_", "mokomoking2501/profile_", "mokomoking2501/isoproject",
    "mokomoking2501/isoconformance", "mokomoking2501/isocontract", "mokomoking2501/concord",
    "mokomoking2501/MoonECAT", "mokomoking2501/profinet_master", "mokomoking2501/fieldbus_core",
  ]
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
fn provider_owner_from_path(path : String) -> String {
  for owner in concrete_provider_owners() {
    if path == "\{owner}/moon.pkg" || starts_with(path, "\{owner}/") {
      return owner
    }
  }
  if path == "provider_contracts/moon.pkg" ||
    starts_with(path, "provider_contracts/") {
    return "provider_contracts"
  }
  ""
}

///|
fn provider_owner_from_import(import_id : String) -> String {
  for owner in concrete_provider_owners() {
    let package_id = "mokomoking2501/\{owner}"
    if import_id == package_id || starts_with(import_id, "\{package_id}/") {
      return owner
    }
  }
  let contracts = "mokomoking2501/provider_contracts"
  if import_id == contracts || starts_with(import_id, "\{contracts}/") {
    return "provider_contracts"
  }
  ""
}

///|
fn concrete_provider_owners() -> Array[String] {
  [
    "provider_canopen", "provider_modbus", "provider_zenoh", "MoonECAT/isochronon_provider",
    "provider_profinet",
  ]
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
fn contains_ascii_case_insensitive(value : String, needle : String) -> Bool {
  value.to_lower().contains(needle.to_lower())
}
