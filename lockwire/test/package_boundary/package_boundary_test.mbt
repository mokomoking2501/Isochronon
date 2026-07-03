///|
test "package boundary policy accepts architecture fixture" {
  let report = package_boundary_policy_report(valid_packages())
  assert_true(report.passes())
  assert_eq(report.package_count, 10)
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
      imports: ["afate/lockwire/driver/native"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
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
      imports: ["afate/lockwire/reactor"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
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
      imports: ["afate/fieldbus_core/Zenoh_Mirror"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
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
      imports: ["afate/lockwire/driver"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.fieldbus_protocol_runtime_dependency_count, 1)
}

///|
test "package boundary policy rejects provider harness concrete provider import" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "fieldbus_core/moonecat_master_harness/moon.pkg",
      imports: ["mokomoking2501/MoonECAT/runtime"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_harness_descriptor_dependency_count, 1)
}

///|
test "package boundary policy rejects lockwire core imports" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/core/moon.pkg",
      imports: ["afate/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.lockwire_core_dependency_count, 1)
}

///|
test "package boundary policy rejects native stub outside native package" {
  let report = package_boundary_policy_report(
    valid_packages_with({
      path: "lockwire/driver/moon.pkg",
      imports: [],
      declares_native_stub: true,
      declares_native_ffi_target: false,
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
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.native_ffi_target_placement_count, 1)
}

///|
fn valid_packages() -> Array[PackageBoundaryDescriptor] {
  [
    {
      path: "lockwire/core/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "lockwire/trace/moon.pkg",
      imports: ["moonbitlang/core/array"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "lockwire/sim/moon.pkg",
      imports: ["afate/lockwire/core", "afate/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "lockwire/driver/native/moon.pkg",
      imports: [],
      declares_native_stub: true,
      declares_native_ffi_target: true,
    },
    {
      path: "lockwire/wasm/moon.pkg",
      imports: ["afate/lockwire/sim"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "fieldbus_core/modbus/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "fieldbus_core/moonecat_master_harness/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "fieldbus_core/profinet_master_harness/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "isocontract/moon.pkg",
      imports: [],
      declares_native_stub: false,
      declares_native_ffi_target: false,
    },
    {
      path: "isoproject/moon.pkg",
      imports: ["afate/lockwire/trace"],
      declares_native_stub: false,
      declares_native_ffi_target: false,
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
