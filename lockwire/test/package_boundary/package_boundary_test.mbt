///|
test "package boundary policy accepts architecture fixture" {
  let report = package_boundary_policy_report(valid_packages())
  assert_true(report.passes())
  assert_eq(report.package_count, 16)
  assert_true(!report.replaces_git_discovery)
  assert_true(!report.replaces_moon_pkg_parsing)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "package boundary policy rejects lockwire importing protocol provider" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/driver/moon.pkg",
      imports: ["mokomoking2501/MoonECAT"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.lockwire_reverse_dependency_count, 1)
}

///|
test "package boundary policy rejects deterministic package importing runtime" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/sim/moon.pkg",
      imports: ["mokomoking2501/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.deterministic_runtime_dependency_count, 1)
}

///|
test "package boundary policy rejects wasm profile importing live runtime" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/wasm/moon.pkg",
      imports: ["mokomoking2501/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.wasm_live_runtime_dependency_count, 1)
}

///|
test "package boundary policy rejects wasm zenoh runtime" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/wasm/moon.pkg",
      imports: ["mokomoking2501/fieldbus_core/Zenoh_Mirror"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.wasm_zenoh_runtime_dependency_count, 1)
}

///|
test "package boundary policy rejects fieldbus protocol importing lockwire driver" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/modbus/moon.pkg",
      imports: ["mokomoking2501/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.fieldbus_protocol_runtime_dependency_count, 1)
}

///|
test "package boundary policy allows exact provider runtime adapters to compose native registrations" {
  let moonecat = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moonecat_live_adapter/moon.pkg",
      imports: ["mokomoking2501/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(moonecat.passes())
  let profinet = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/profinet_live_adapter/moon.pkg",
      imports: ["mokomoking2501/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(profinet.passes())
}

///|
test "package boundary policy rejects imports of retired Lockwire packages" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isoproject/moon.pkg",
      imports: ["mokomoking2501/lockwire/observe"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.retired_lockwire_dependency_count, 1)
}

///|
test "package boundary policy rejects provider harness concrete provider import" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moonecat_master_harness/moon.pkg",
      imports: ["mokomoking2501/MoonECAT/runtime"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_harness_descriptor_dependency_count, 1)
}

///|
test "provider harness may depend on the provider-neutral descriptor contract" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moonecat_master_harness/moon.pkg",
      imports: ["mokomoking2501/fieldbus_core/provider_harness_contract"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(report.passes())
}

///|
test "package boundary policy rejects lockwire core imports" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/core/moon.pkg",
      imports: ["mokomoking2501/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.lockwire_core_dependency_count, 1)
}

///|
test "package boundary policy rejects isocontract runtime dependencies" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isocontract/moon.pkg",
      imports: [
        "mokomoking2501/isocontent", "mokomoking2501/lockwire/trace", "moonbitlang/core/encoding/utf8",
        "moonbitlang/core/json", "moonbitlang/core/string",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.isocontract_dependency_count, 1)
}

///|
test "package boundary policy rejects Concord runtime dependencies" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "concord/protocol_ast/moon.pkg",
      imports: ["mokomoking2501/isocontract", "mokomoking2501/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.concord_runtime_dependency_count, 1)
}

///|
test "package boundary policy requires pure isoconformance dependency shape" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isoconformance/moon.pkg",
      imports: [
        "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.isoconformance_dependency_shape_count, 1)
}

///|
test "package boundary policy rejects extra isoconformance dependency" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isoconformance/moon.pkg",
      imports: [
        "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
        "mokomoking2501/lockwire/trace", "moonbitlang/core/json",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.isoconformance_dependency_shape_count, 1)
}

///|
test "package boundary policy fixes IsoProject core dependency shape" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isoproject/activation/moon.pkg",
      imports: [
        "mokomoking2501/concord", "mokomoking2501/isocontent", "mokomoking2501/isocontract",
        "mokomoking2501/isoproject/document", "mokomoking2501/isoproject/model",
        "mokomoking2501/fieldbus_core", "moonbitlang/core/encoding/utf8",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.isoproject_dependency_shape_count, 1)
}

///|
test "package boundary policy rejects retired IsoProject compiler imports" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "consumer/moon.pkg",
      imports: ["mokomoking2501/isoproject/plan"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.retired_isoproject_dependency_count, 1)
}

///|
test "package boundary policy rejects native stub outside native package" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/driver/moon.pkg",
      imports: [],
      declares_native_stub: true,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.native_stub_placement_count, 1)
}

///|
test "package boundary policy rejects native ffi target outside native package" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/profinet_master_harness/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: true,
      test_imports: [],
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.native_ffi_target_placement_count, 1)
}

///|
test "package boundary policy ignores for-test imports" {
  // A fieldbus protocol package with a forbidden import under `for "test"`:
  // test dependencies are not production architecture, so the report must pass
  // even though test_imports contains a runtime prefix that prod imports forbid.
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moonecat_live_adapter/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: ["mokomoking2501/lockwire/driver/native"],
    }),
  )
  assert_true(report.passes())
  assert_eq(report.fieldbus_protocol_runtime_dependency_count, 0)
  assert_eq(report.test_import_count, 1)
}

///|
test "package boundary policy report from json ignores for-test imports" {
  let report = package_boundary_policy_report_from_json(
    "[{\"path\":\"fieldbus_core/moonecat_live_adapter/moon.pkg\",\"imports\":[],\"declares_native_stub\":false,\"declares_native_ffi_target\":false,\"test_imports\":[\"mokomoking2501/lockwire/driver/native\"]}]",
  )
  assert_eq(report.package_count, 1)
  assert_eq(report.test_import_count, 1)
  assert_eq(report.fieldbus_protocol_runtime_dependency_count, 0)
  assert_true(report.passes())
}

///|
test "package boundary policy report from json decodes clean descriptors" {
  let report = package_boundary_policy_report_from_json(
    "[{\"path\":\"lockwire/core/moon.pkg\",\"imports\":[],\"declares_native_stub\":false,\"declares_native_ffi_target\":false}]",
  )
  assert_eq(report.package_count, 1)
  assert_true(report.passes())
}

///|
test "package boundary policy report from json detects violations" {
  let report = package_boundary_policy_report_from_json(
    "[{\"path\":\"lockwire/wasm/moon.pkg\",\"imports\":[\"mokomoking2501/lockwire/driver/native\"],\"declares_native_stub\":false,\"declares_native_ffi_target\":false}]",
  )
  assert_eq(report.package_count, 1)
  assert_true(!report.passes())
  assert_eq(report.wasm_live_runtime_dependency_count, 1)
}

///|
test "package boundary policy report from json tolerates malformed json" {
  let report = package_boundary_policy_report_from_json("not json")
  assert_eq(report.package_count, 0)
  assert_true(!report.passes())
}

///|
test "package boundary policy report from json round trips architecture fixture" {
  let json = descriptors_to_json(valid_packages())
  let report = package_boundary_policy_report_from_json(json)
  let direct = package_boundary_policy_report(valid_packages())
  assert_eq(report.package_count, direct.package_count)
  assert_eq(
    report.lockwire_reverse_dependency_count,
    direct.lockwire_reverse_dependency_count,
  )
  assert_eq(
    report.deterministic_runtime_dependency_count,
    direct.deterministic_runtime_dependency_count,
  )
  assert_eq(
    report.wasm_live_runtime_dependency_count,
    direct.wasm_live_runtime_dependency_count,
  )
  assert_eq(
    report.lockwire_core_dependency_count,
    direct.lockwire_core_dependency_count,
  )
  assert_eq(
    report.native_stub_placement_count,
    direct.native_stub_placement_count,
  )
  assert_eq(
    report.native_ffi_target_placement_count,
    direct.native_ffi_target_placement_count,
  )
  assert_eq(report.passes(), direct.passes())
}

///|
fn descriptors_to_json(
  descriptors : Array[PackageBoundaryDescriptor],
) -> String {
  let items : Array[String] = []
  for d in descriptors {
    items.push(descriptor_to_json(d))
  }
  "[" + items.join(",") + "]"
}

///|
fn descriptor_to_json(d : PackageBoundaryDescriptor) -> String {
  "{\"path\":" +
  pb_json_string(d.path) +
  "," +
  "\"imports\":" +
  pb_json_string_array(d.imports) +
  "," +
  "\"declares_native_stub\":" +
  pb_bool_text(d.declares_native_stub) +
  "," +
  "\"declares_native_ffi_target\":" +
  pb_bool_text(d.declares_native_ffi_target) +
  "," +
  "\"test_imports\":" +
  pb_json_string_array(d.test_imports) +
  "}"
}

///|
fn pb_json_string(value : String) -> String {
  "\"" +
  value.replace(old="\\", new="\\\\").replace(old="\"", new="\\\"") +
  "\""
}

///|
fn pb_json_string_array(values : Array[String]) -> String {
  let encoded : Array[String] = []
  for value in values {
    encoded.push(pb_json_string(value))
  }
  "[" + encoded.join(",") + "]"
}

///|
fn pb_bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn valid_packages() -> Array[PackageBoundaryDescriptor] {
  [
    {
      path: "lockwire/core/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "lockwire/trace/moon.pkg",
      imports: ["moonbitlang/core/array"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "lockwire/sim/moon.pkg",
      imports: ["mokomoking2501/lockwire/core", "mokomoking2501/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "lockwire/driver/native/moon.pkg",
      imports: [],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: [],
    },
    {
      path: "lockwire/wasm/moon.pkg",
      imports: ["mokomoking2501/lockwire/sim"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "fieldbus_core/modbus/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "fieldbus_core/moonecat_master_harness/moon.pkg",
      imports: ["mokomoking2501/fieldbus_core/provider_harness_contract"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "fieldbus_core/profinet_master_harness/moon.pkg",
      imports: ["mokomoking2501/fieldbus_core/provider_harness_contract"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isocontract/moon.pkg",
      imports: [
        "mokomoking2501/isocontent", "moonbitlang/core/encoding/utf8", "moonbitlang/core/json",
        "moonbitlang/core/string",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "concord/protocol_ast/moon.pkg",
      imports: [
        "mokomoking2501/isocontent", "mokomoking2501/isocontract", "moonbitlang/core/encoding/utf8",
        "moonbitlang/core/json", "moonbitlang/core/string",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoconformance/moon.pkg",
      imports: [
        "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
        "mokomoking2501/lockwire/trace",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoproject/moon.pkg",
      imports: [
        "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
        "mokomoking2501/isoproject/model",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoproject/model/moon.pkg",
      imports: ["mokomoking2501/isocontent"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoproject/document/moon.pkg",
      imports: [
        "mokomoking2501/isocontent", "mokomoking2501/isoproject/model", "moonbitlang/core/encoding/utf8",
        "moonbitlang/core/json", "moonbitlang/core/string",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoproject/activation/moon.pkg",
      imports: [
        "mokomoking2501/concord", "mokomoking2501/isocontent", "mokomoking2501/isocontract",
        "mokomoking2501/isoproject/document", "mokomoking2501/isoproject/model",
        "moonbitlang/core/encoding/utf8",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
    {
      path: "isoproject/storage/moon.pkg",
      imports: [
        "mokomoking2501/isocontent", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
        "mokomoking2501/isoproject/model",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    },
  ]
}

///|
fn valid_packages_with(
  replacement : PackageBoundaryDescriptor,
) -> Array[PackageBoundaryDescriptor] {
  let packages = Array::new()
  let mut replaced = false
  for pkg in valid_packages() {
    if pkg.path == replacement.path {
      packages.push(replacement)
      replaced = true
    } else {
      packages.push(pkg)
    }
  }
  if !replaced {
    packages.push(replacement)
  }
  packages
}

///|
test "provider evidence accepts its exact descriptor and core-library imports" {
  let allowed = @package_boundary.package_boundary_policy_report([
    {
      path: "fieldbus_core/provider_handoff_evidence/moon.pkg",
      imports: [
        "mokomoking2501/fieldbus_core/moonecat_master_harness", "mokomoking2501/fieldbus_core/profinet_master_harness",
        "mokomoking2501/fieldbus_core/provider_harness_contract", "moonbitlang/core/encoding/utf8",
        "moonbitlang/core/json",
      ],
      test_imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "lockwire/core/moon.pkg",
      imports: [],
      test_imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
  ])
  assert_true(allowed.passes())
}

///|
test "provider evidence rejects live transport and extra Lockwire imports" {
  let forbidden = @package_boundary.package_boundary_policy_report([
    {
      path: "fieldbus_core/provider_handoff_evidence/moon.pkg",
      imports: [
        "mokomoking2501/lockwire/live_transport", "mokomoking2501/lockwire/trace",
      ],
      test_imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
  ])
  assert_false(forbidden.passes())
  assert_eq(forbidden.provider_harness_descriptor_dependency_count, 2)
  assert_eq(forbidden.retired_lockwire_dependency_count, 1)
}
