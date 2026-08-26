///|
test "architecture reset package boundary accepts provider and Workbench DAG" {
  let report = package_boundary_policy_report(valid_packages())
  assert_eq(report.ar7v_verifier_dependency_shape_count, 0)
  assert_eq(report.lockwire_upward_dependency_count, 0)
  assert_eq(report.deterministic_runtime_dependency_count, 0)
  assert_eq(report.wasm_live_runtime_dependency_count, 0)
  assert_eq(report.wasm_zenoh_runtime_dependency_count, 0)
  assert_eq(report.profile_dependency_violation_count, 0)
  assert_eq(report.provider_contracts_dependency_violation_count, 0)
  assert_eq(report.provider_cross_dependency_count, 0)
  assert_eq(report.isoproject_provider_dependency_count, 0)
  assert_eq(report.retired_lockwire_dependency_count, 0)
  assert_eq(report.lockwire_core_dependency_count, 0)
  assert_eq(report.moonecat_core_lockwire_dependency_count, 0)
  assert_eq(report.isocontract_dependency_count, 0)
  assert_eq(report.concord_runtime_dependency_count, 0)
  assert_eq(report.isoconformance_dependency_shape_count, 0)
  assert_eq(report.isoassurance_dependency_shape_count, 0)
  assert_eq(report.isoproject_dependency_shape_count, 0)
  assert_eq(report.retired_isoproject_dependency_count, 0)
  assert_eq(report.workbench_api_dependency_violation_count, 0)
  assert_eq(report.workbench_frontend_dependency_violation_count, 0)
  assert_eq(report.workbench_application_concrete_dependency_count, 0)
  assert_eq(report.native_stub_placement_count, 0)
  assert_eq(report.native_ffi_target_placement_count, 0)
  assert_true(report.passes())
  assert_eq(report.package_count, 35)
  assert_eq(report.fieldbus_reference_count, 0)
  assert_eq(report.test_import_count, 1)
  assert_false(report.live_io_evidence)
}

///|
test "Workbench API frontend and application keep their dependency directions" {
  let packages = valid_packages()
  packages.push(
    descriptor("workbench_api/illegal.moon.pkg", [
      "mokomoking2501/isoproject/model",
    ]),
  )
  packages.push(
    descriptor("isoproject_workbench_frontend/illegal.moon.pkg", [
      "mokomoking2501/MoonECAT/isochronon_provider",
    ]),
  )
  packages.push(
    descriptor("workbench_server/application/illegal.moon.pkg", [
      "mokomoking2501/provider_profinet",
    ]),
  )
  let report = package_boundary_policy_report(packages)
  assert_false(report.passes())
  assert_eq(report.workbench_api_dependency_violation_count, 1)
  assert_eq(report.workbench_frontend_dependency_violation_count, 1)
  assert_eq(report.workbench_application_concrete_dependency_count, 1)
}

///|
test "AR5 package boundary rejects every fieldbus core path and import" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moon.pkg",
      imports: ["mokomoking2501/fieldbus_core/provider_harness_contract"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.fieldbus_reference_count, 2)
}

///|
test "Lockwire cannot depend on project profile provider or protocol owners" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/runtime/illegal.moon.pkg",
      imports: [
        "mokomoking2501/provider_contracts", "mokomoking2501/profile_cia402", "mokomoking2501/isoproject/activation",
        "mokomoking2501/MoonECAT",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.lockwire_upward_dependency_count, 4)
}

///|
test "MoonECAT MainDevice core cannot import Lockwire" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "MoonECAT/main_device/link_port/moon.pkg",
      imports: ["mokomoking2501/lockwire/runtime"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.moonecat_core_lockwire_dependency_count, 1)
}

///|
test "profile stays independent from execution and concrete protocol owners" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "profile_cia402/illegal.moon.pkg",
      imports: [
        "mokomoking2501/lockwire/runtime", "mokomoking2501/provider_contracts", "mokomoking2501/MoonECAT/isochronon_provider",
        "mokomoking2501/MoonECAT",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.profile_dependency_violation_count, 4)
}

///|
test "provider contracts cannot depend on a concrete provider" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "provider_contracts/illegal.moon.pkg",
      imports: ["mokomoking2501/MoonECAT/isochronon_provider"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.provider_contracts_dependency_violation_count, 1)
}

///|
test "concrete providers cannot couple to another provider family" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "MoonECAT/isochronon_provider/illegal.moon.pkg",
      imports: [
        "mokomoking2501/provider_contracts", "mokomoking2501/provider_profinet/trace_bridge",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.provider_cross_dependency_count, 1)
}

///|
test "IsoProject cannot acquire provider or profile ownership" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "isoproject/illegal.moon.pkg",
      imports: [
        "mokomoking2501/MoonECAT/isochronon_provider", "mokomoking2501/profile_cia402",
      ],
      declares_native_stub: false,
      declares_native_ffi_target: false,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.isoproject_provider_dependency_count, 2)
}

///|
test "isoassurance stays pure and exposes only verification dependencies" {
  let packages = valid_packages()
  let mut index = -1
  for candidate_index, candidate in packages {
    if candidate.path == "isoassurance/moon.pkg" {
      index = candidate_index
    }
  }
  if index < 0 {
    abort("missing isoassurance fixture")
  }
  packages[index] = descriptor("isoassurance/moon.pkg", [
    "hustcer/ed25519", "mokomoking2501/isocontent", "mokomoking2501/isoproject/model",
    "moonbitlang/core/encoding/utf8", "moonbitlang/core/string",
  ])
  let report = package_boundary_policy_report(packages)
  assert_false(report.passes())
  assert_eq(report.isoassurance_dependency_shape_count, 1)
}

///|
test "test imports are visible but do not become production dependencies" {
  let report = package_boundary_policy_report_from_json(
    "[{\"path\":\"lockwire/runtime/tested.moon.pkg\",\"imports\":[],\"test_imports\":[\"mokomoking2501/MoonECAT/isochronon_provider\"],\"declares_native_stub\":false,\"declares_native_ffi_target\":false}]",
  )
  assert_true(report.passes())
  assert_eq(report.test_import_count, 1)
  assert_eq(report.lockwire_upward_dependency_count, 0)
}

///|
test "AR7V verifier cannot import live runtime or replace the deployment trust root" {
  let packages = valid_packages()
  let mut index = -1
  for candidate_index, candidate in packages {
    if candidate.path == "workbench_server/cmd/ar7v_verifier/moon.pkg" {
      index = candidate_index
    }
  }
  if index < 0 {
    abort("missing AR7V verifier fixture")
  }
  packages[index] = descriptor("workbench_server/cmd/ar7v_verifier/moon.pkg", [
    "mokomoking2501/workbench_server/ar7v",
  ])
  let report = package_boundary_policy_report(packages)
  assert_false(report.passes())
  assert_true(report.ar7v_verifier_dependency_shape_count > 0)
}

///|
test "retired AR7M7 SafeOp executable package cannot re-enter the workspace" {
  let packages = valid_packages()
  packages.push(descriptor("workbench_server/cmd/ar7m7/moon.pkg", []))
  let report = package_boundary_policy_report(packages)
  assert_false(report.passes())
  assert_true(report.ar7v_verifier_dependency_shape_count > 0)
}

///|
test "malformed descriptor JSON fails closed" {
  let report = package_boundary_policy_report_from_json("{")
  assert_false(report.passes())
  assert_eq(report.package_count, 0)
}

///|
test "native stubs remain in explicit driver capture-process or storage owners" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "MoonECAT/isochronon_provider/moon.pkg",
      imports: [],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: [],
    }),
  )
  assert_false(report.passes())
  assert_eq(report.native_stub_placement_count, 1)
  assert_eq(report.native_ffi_target_placement_count, 1)
}

///|
fn valid_packages_with(
  extra : PackageBoundaryDescriptor,
) -> Array[PackageBoundaryDescriptor] {
  let packages = valid_packages()
  packages.push(extra)
  packages
}

///|
fn valid_packages() -> Array[PackageBoundaryDescriptor] {
  [
    descriptor("lockwire/core/moon.pkg", []),
    descriptor("lockwire/runtime/moon.pkg", [
      "mokomoking2501/lockwire/clock", "mokomoking2501/lockwire/core",
    ]),
    {
      path: "lockwire/driver/native/moon.pkg",
      imports: ["mokomoking2501/lockwire/core"],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: ["mokomoking2501/MoonECAT/isochronon_provider"],
    },
    {
      path: "lockwire/capture/native_process/moon.pkg",
      imports: [
        "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/clock",
      ],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: [],
    },
    descriptor("profile_cia402/moon.pkg", ["mokomoking2501/isocontent"]),
    descriptor("provider_contracts/moon.pkg", [
      "mokomoking2501/isoproject/activation", "mokomoking2501/lockwire/runtime",
    ]),
    descriptor("MoonECAT/isochronon_provider/moon.pkg", [
      "mokomoking2501/MoonECAT/device_profile", "mokomoking2501/lockwire/runtime",
    ]),
    descriptor("provider_profinet/moon.pkg", [
      "mokomoking2501/provider_contracts", "mokomoking2501/lockwire/runtime", "mokomoking2501/profinet_master",
    ]),
    descriptor("isocontract/moon.pkg", [
      "mokomoking2501/isocontent", "moonbitlang/core/encoding/utf8", "moonbitlang/core/json",
      "moonbitlang/core/string",
    ]),
    descriptor("concord/protocol_ast/moon.pkg", ["mokomoking2501/isocontract"]),
    descriptor("isoconformance/moon.pkg", [
      "mokomoking2501/concord/protocol_ast", "mokomoking2501/isocontract", "mokomoking2501/lockwire/clock",
      "mokomoking2501/lockwire/trace",
    ]),
    descriptor("isoassurance/moon.pkg", [
      "hustcer/ed25519", "mokomoking2501/isocontent", "moonbitlang/core/encoding/utf8",
      "moonbitlang/core/string",
    ]),
    descriptor("isoproject/model/moon.pkg", [
      "mokomoking2501/isoassurance", "mokomoking2501/isocontent",
    ]),
    descriptor("isoproject/document/moon.pkg", [
      "mokomoking2501/isoassurance", "mokomoking2501/isocontent", "mokomoking2501/isoproject/model",
      "moonbitlang/core/encoding/utf8", "moonbitlang/core/json", "moonbitlang/core/string",
    ]),
    descriptor("isoproject/activation/moon.pkg", [
      "mokomoking2501/concord", "mokomoking2501/isoassurance", "mokomoking2501/isocontent",
      "mokomoking2501/isocontract", "mokomoking2501/isoproject/document", "mokomoking2501/isoproject/model",
      "moonbitlang/core/encoding/utf8",
    ]),
    descriptor("isoproject/storage/moon.pkg", [
      "mokomoking2501/isocontent", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
      "mokomoking2501/isoproject/model", "moonbitlang/core/encoding/utf8", "moonbitlang/core/json",
    ]),
    {
      path: "isoproject/storage/native/moon.pkg",
      imports: [
        "mokomoking2501/isoproject/storage", "moonbitlang/core/encoding/utf8",
      ],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: [],
    },
    descriptor("isoproject/production_admission/moon.pkg", [
      "mokomoking2501/isocontent", "mokomoking2501/isoassurance", "mokomoking2501/isoproject/activation",
      "mokomoking2501/isoproject/model", "mokomoking2501/isoproject/storage", "moonbitlang/core/encoding/utf8",
    ]),
    descriptor("isoproject/moon.pkg", [
      "mokomoking2501/isoassurance", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/document",
      "mokomoking2501/isoproject/model", "mokomoking2501/isoproject/production_admission",
    ]),
    descriptor("provider_canopen/moon.pkg", [
      "mokomoking2501/provider_contracts",
    ]),
    descriptor("provider_modbus/moon.pkg", ["mokomoking2501/provider_contracts"]),
    descriptor("workbench_api/moon.pkg", []),
    descriptor("workbench_server/application/moon.pkg", [
      "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/storage",
      "mokomoking2501/provider_contracts", "mokomoking2501/workbench_api",
    ]),
    descriptor("workbench_server/composition/moon.pkg", [
      "mokomoking2501/workbench_server/application", "mokomoking2501/MoonECAT/isochronon_provider",
      "mokomoking2501/provider_profinet",
    ]),
    descriptor("workbench_server/ar7v_contract/moon.pkg", [
      "mokomoking2501/isoassurance", "mokomoking2501/isoproject/verification_run",
      "moonbitlang/core/encoding/utf8", "moonbitlang/core/string", "moonbitlang/x/crypto",
    ]),
    descriptor("workbench_server/ar7v_deployment/moon.pkg", [
      "mokomoking2501/isoassurance", "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/workbench_server/ar7v_contract",
      "mokomoking2501/workbench_server/ar7v_policy",
    ]),
    descriptor("workbench_server/ar7v_policy/moon.pkg", [
      "mokomoking2501/MoonECAT/isochronon_provider", "mokomoking2501/isoassurance",
      "mokomoking2501/workbench_server/ar7v_contract",
    ]),
    {
      path: "workbench_server/ar7v_host/moon.pkg",
      imports: ["moonbitlang/core/encoding/utf8"],
      declares_native_stub: true,
      declares_native_ffi_target: true,
      test_imports: [],
    },
    descriptor("workbench_server/cmd/ar7v_verifier/moon.pkg", [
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
    ]),
    descriptor("workbench_server/moonecat_full_run_native_artifact/moon.pkg", [
      "mokomoking2501/isocontent", "mokomoking2501/isoproject/verification_run",
      "mokomoking2501/lockwire/runtime", "mokomoking2501/workbench_server/composition",
      "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/encoding/utf8",
      "moonbitlang/core/string",
    ]),
    descriptor("workbench_server/ar7v/moon.pkg", [
      "mokomoking2501/MoonECAT/isochronon_provider", "mokomoking2501/isocontent",
      "mokomoking2501/isoassurance", "mokomoking2501/isoproject/activation", "mokomoking2501/isoproject/model",
      "mokomoking2501/isoproject/verification_run", "mokomoking2501/lockwire/capture/pcapng",
      "mokomoking2501/lockwire/capture/native_process", "mokomoking2501/lockwire/clock",
      "mokomoking2501/lockwire/driver/native", "mokomoking2501/lockwire/runtime",
      "mokomoking2501/lockwire/trace", "mokomoking2501/workbench_server/ar7v_host",
      "mokomoking2501/workbench_server/composition", "mokomoking2501/workbench_server/ar7v_contract",
      "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/encoding/utf8",
    ]),
    descriptor("workbench_server/fixed_npcap_target/moon.pkg", [
      "mokomoking2501/isocontent", "mokomoking2501/lockwire/capture/native_process",
      "mokomoking2501/lockwire/capture/pcapng", "mokomoking2501/lockwire/driver/native",
      "mokomoking2501/lockwire/fault", "mokomoking2501/lockwire/runtime", "moonbitlang/core/encoding/utf8",
    ]),
    descriptor("workbench_server/cmd/fixed_npcap_preflight/moon.pkg", [
      "mokomoking2501/workbench_server/fixed_npcap_target", "moonbitlang/core/env",
      "moonbitlang/x/sys",
    ]),
    descriptor("workbench_server/cmd/main/moon.pkg", [
      "mokomoking2501/workbench_api", "mokomoking2501/workbench_server/application",
      "mokomoking2501/workbench_server/composition",
    ]),
    descriptor("isoproject_workbench_frontend/app/moon.pkg", [
      "mokomoking2501/workbench_api",
    ]),
  ]
}

///|
fn descriptor(
  path : String,
  imports : Array[String],
) -> PackageBoundaryDescriptor {
  {
    path,
    imports,
    declares_native_stub: false,
    declares_native_ffi_target: false,
    test_imports: [],
  }
}
