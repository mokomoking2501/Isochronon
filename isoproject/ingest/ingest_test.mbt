///|
fn axis_project_json_fixture() -> String {
  let text =
    #|{
    #|  "id": "iso.demo.axis",
    #|  "name": "Isochronon demo axis project",
    #|  "device_tree": {
    #|    "root_id": "cell-0",
    #|    "devices": [
    #|      {
    #|        "id": "cell-0",
    #|        "label": "Demo cell",
    #|        "family": "workcell",
    #|        "provider_slot": "sim-provider",
    #|        "runtime_target": "sim-wasm",
    #|        "capabilities": {
    #|          "single_initiator": true,
    #|          "bounded_delay": true,
    #|          "total_order_delivery": true,
    #|          "partition_possible": false,
    #|          "clock_sync": "physical"
    #|        }
    #|      },
    #|      {
    #|        "id": "axis-1",
    #|        "label": "Axis 1",
    #|        "family": "cia402-axis",
    #|        "provider_slot": "moonecat-provider",
    #|        "runtime_target": "sim-wasm",
    #|        "capabilities": {
    #|          "single_initiator": true,
    #|          "bounded_delay": true,
    #|          "total_order_delivery": true,
    #|          "partition_possible": false,
    #|          "clock_sync": "physical"
    #|        },
    #|        "parent_id": "cell-0"
    #|      }
    #|    ]
    #|  },
    #|  "applications": [
    #|    {
    #|      "id": "axis-control",
    #|      "label": "Axis control",
    #|      "device_id": "axis-1",
    #|      "task_ids": ["fast-cycle"],
    #|      "object_set_assets": ["axis-object-contracts"],
    #|      "protocol_session_assets": ["cia402-enable-fault-reset"],
    #|      "protocol_role_bindings": [
    #|        {
    #|          "protocol_asset_id": "cia402-enable-fault-reset",
    #|          "role": "controller",
    #|          "device_id": "cell-0"
    #|        },
    #|        {
    #|          "protocol_asset_id": "cia402-enable-fault-reset",
    #|          "role": "drive",
    #|          "device_id": "axis-1"
    #|        }
    #|      ],
    #|      "library_assets": [
    #|        "fieldbus-core-cia402",
    #|        "lockwire-runtime-substrate"
    #|      ]
    #|    }
    #|  ],
    #|  "tasks": [
    #|    {
    #|      "id": "fast-cycle",
    #|      "runtime_profile_id": "sim-wasm",
    #|      "period_ns": 1000000,
    #|      "priority": 5,
    #|      "deadline_ns": 1000000,
    #|      "clock_domain": "sim"
    #|    }
    #|  ],
    #|  "libraries": {
    #|    "assets": [
    #|      {
    #|        "id": "lockwire-runtime-substrate",
    #|        "kind": "lockwire-backend",
    #|        "package_id": "mokomoking2501/lockwire",
    #|        "symbol": "BackendProfile",
    #|        "source_path": "lockwire/Lockwire.mbt"
    #|      },
    #|      {
    #|        "id": "axis-object-contracts",
    #|        "kind": "object-contract-set",
    #|        "package_id": "mokomoking2501/isocontract",
    #|        "symbol": "axis_authority_contracts",
    #|        "source_path": "isocontract/contract.mbt"
    #|      },
    #|      {
    #|        "id": "cia402-enable-fault-reset",
    #|        "kind": "protocol-contract",
    #|        "package_id": "mokomoking2501/concord",
    #|        "symbol": "axis_authority_protocol",
    #|        "source_path": "concord/Concord.mbt"
    #|      },
    #|      {
    #|        "id": "fieldbus-core-cia402",
    #|        "kind": "fieldbus-profile",
    #|        "package_id": "mokomoking2501/fieldbus_core",
    #|        "symbol": "cia402_object_contracts",
    #|        "source_path": "fieldbus_core/FieldbusCore.mbt"
    #|      },
    #|      {
    #|        "id": "moonecat-master-harness",
    #|        "kind": "provider-harness",
    #|        "package_id": "mokomoking2501/fieldbus_core",
    #|        "symbol": "moonecat_minimal_master_harness",
    #|        "source_path": "fieldbus_core/moonecat_master_harness/harness.mbt",
    #|        "provider_slot": "moonecat-provider"
    #|      }
    #|    ],
    #|    "provider_slots": [
    #|      {
    #|        "id": "sim-provider",
    #|        "provider_id": "lockwire-sim",
    #|        "package_id": "mokomoking2501/lockwire",
    #|        "descriptor_path": "lockwire/sim",
    #|        "live_default_allowed": false
    #|      },
    #|      {
    #|        "id": "moonecat-provider",
    #|        "provider_id": "moonecat",
    #|        "package_id": "mokomoking2501/fieldbus_core",
    #|        "descriptor_path": "fieldbus_core/moonecat_master_harness",
    #|        "live_default_allowed": false
    #|      },
    #|      {
    #|        "id": "cia402-scenario-provider",
    #|        "provider_id": "mokomoking2501/fieldbus_core/cia402_scenario_loop",
    #|        "package_id": "mokomoking2501/fieldbus_core",
    #|        "descriptor_path": "fieldbus_core/cia402_scenario_loop",
    #|        "live_default_allowed": false
    #|      }
    #|    ],
    #|    "protocol_adapter_bindings": [
    #|      {
    #|        "id": "axis-control-cia402-runtime-adapter",
    #|        "application_id": "axis-control",
    #|        "protocol_asset_id": "cia402-enable-fault-reset",
    #|        "provider_slot_id": "cia402-scenario-provider",
    #|        "manifest_id": "cia402-deterministic-runtime-adapter",
    #|        "provider_id": "mokomoking2501/fieldbus_core/cia402_scenario_loop",
    #|        "source_adapter_id": "cia402-deterministic-runner",
    #|        "manifest_digest": "7748763689788634456:4831"
    #|      }
    #|    ]
    #|  },
    #|  "runtime_profiles": [
    #|    {
    #|      "id": "sim-wasm",
    #|      "kind": "sim-wasm",
    #|      "lockwire_backend": "wasm-sim",
    #|      "trace_route": "trace.timeline",
    #|      "evidence_policy": "offline-only",
    #|      "live_io_required": false
    #|    },
    #|    {
    #|      "id": "sim-native",
    #|      "kind": "sim-native",
    #|      "lockwire_backend": "native-sim",
    #|      "trace_route": "trace.digest",
    #|      "evidence_policy": "offline-only",
    #|      "live_io_required": false
    #|    }
    #|  ]
    #|}
  text
}

///|
fn axis_project_yaml_fixture() -> String {
  let text =
    #|project: iso.demo.axis
    #|name: Isochronon demo axis project
    #|root_id: cell-0
    #|provider: sim-provider, lockwire-sim, mokomoking2501/lockwire, lockwire/sim, false
    #|provider: moonecat-provider, moonecat, mokomoking2501/fieldbus_core, fieldbus_core/moonecat_master_harness, false
    #|provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop, mokomoking2501/fieldbus_core, fieldbus_core/cia402_scenario_loop, false
    #|protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, mokomoking2501/fieldbus_core/cia402_scenario_loop, cia402-deterministic-runner, 7748763689788634456:4831
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|asset: fieldbus-core-cia402, fieldbus-profile, mokomoking2501/fieldbus_core, cia402_object_contracts, fieldbus_core/FieldbusCore.mbt
    #|asset: moonecat-master-harness, provider-harness, mokomoking2501/fieldbus_core, moonecat_minimal_master_harness, fieldbus_core/moonecat_master_harness/harness.mbt, moonecat-provider
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|runtime: sim-native, sim-native, native-sim, trace.digest, offline-only, false
    #|device: cell-0, Demo cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
    #|device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, physical
    #|task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
    #|application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, fieldbus-core-cia402|lockwire-runtime-substrate
    #|protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
    #|protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
  text
}

///|
test "isoproject YAML rejects protocol role for unknown application" {
  let text = axis_project_yaml_fixture() +
    "\nprotocol_role: missing-app, cia402-enable-fault-reset, controller, cell-0\n"
  assert_eq(parse_error(text), "protocol_role.application_id:missing-app")
}

///|
fn lint_has_code(report : @project.ProjectLintReport, code : String) -> Bool {
  report.issues.any(fn(issue) { issue.code == code })
}

///|
test "isoproject ingest loads JSON fixture equivalent to typed builder" {
  let loaded = parse_iso_project_json(axis_project_json_fixture()) catch {
    ProjectIngestError::MissingField(field) => fail("missing field: " + field)
    error => fail(to_repr(error).to_string())
  }
  assert_true(loaded == @project.iso_project_fixture())
  assert_true(lint_ingested_project(loaded).passes())
}

///|
test "isoproject ingest loads YAML fixture equivalent to typed builder" {
  let loaded = parse_iso_project_yaml(axis_project_yaml_fixture())
  assert_true(loaded == @project.iso_project_fixture())
  assert_true(lint_ingested_project(loaded).passes())
}

///|
test "isoproject ingest text auto-detects JSON and YAML fixtures" {
  assert_true(
    parse_iso_project_text(axis_project_json_fixture()) ==
    @project.iso_project_fixture(),
  )
  assert_true(
    parse_iso_project_text(axis_project_yaml_fixture()) ==
    @project.iso_project_fixture(),
  )
}

///|
test "isoproject ingest keeps missing capability declaration for lint" {
  let text = axis_project_yaml_fixture().replace(
    old="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, physical",
    new="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0",
  )
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_eq(report.missing_capability_count, 1)
  assert_true(lint_has_code(report, "missing-capability-vector"))
}

///|
test "isoproject ingest rejects partial or invalid capability declaration" {
  let partial = axis_project_yaml_fixture().replace(
    old="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, physical",
    new="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, false",
  )
  assert_true(parse_error(partial).has_prefix("device.capabilities:"))
  let invalid_clock = axis_project_yaml_fixture().replace(
    old="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, physical",
    new="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, guessed",
  )
  assert_eq(parse_error(invalid_clock), "clock_sync:guessed")
}

///|
test "isoproject full lint rejects bounded object contracts on unbounded link" {
  let text = axis_project_yaml_fixture()
    .replace(
      old="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, true, true, false, physical",
      new="device: axis-1, Axis 1, cia402-axis, moonecat-provider, sim-wasm, cell-0, true, false, false, true, causal",
    )
    .replace(
      old="task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim",
      new="task: fast-cycle, sim-wasm, 1000000, 5, , sim",
    )
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_eq(report.unresolved_object_contract_registry_count, 0)
  assert_eq(report.incompatible_object_contract_binding_count, 4)
  assert_true(lint_has_code(report, "object-bounded-timing-on-unbounded-link"))
  assert_false(lint_has_code(report, "hard-deadline-on-unbounded-link"))
}

///|
test "isoproject full lint rejects bounded protocol edges on weak role path" {
  let text = axis_project_yaml_fixture()
    .replace(
      old="device: cell-0, Demo cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical",
      new="device: cell-0, Demo cell, workcell, sim-provider, sim-wasm, , true, false, false, true, causal",
    )
    .replace(
      old="task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim",
      new="task: fast-cycle, sim-wasm, 1000000, 5, , sim",
    )
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_eq(report.unresolved_protocol_session_count, 0)
  assert_eq(report.incompatible_protocol_edge_count, 4)
  assert_eq(report.incompatible_object_contract_binding_count, 0)
  assert_true(
    lint_has_code(report, "protocol-bounded-message-on-unbounded-sender"),
  )
  assert_true(
    lint_has_code(report, "protocol-bounded-message-on-unbounded-receiver"),
  )
}

///|
fn parse_error(text : String) -> String {
  let _ = parse_iso_project_yaml(text) catch {
    ProjectIngestError::InvalidField(field, value) => return field + ":" + value
    ProjectIngestError::MissingField(field) => return "missing:" + field
    ProjectIngestError::ParseFailed(message) => return "parse:" + message
  }
  "none"
}

///|
test "isoproject ingest lint reports duplicate id" {
  let text = axis_project_yaml_fixture() +
    "\ndevice: axis-1, Duplicate axis, cia402-axis, moonecat-provider, sim-wasm, cell-0\n"
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_true(lint_has_code(report, "duplicate-device-id"))
}

///|
test "isoproject ingest lint reports missing task" {
  let text =
    #|project: bad.missing.task
    #|name: Bad missing task
    #|root_id: cell
    #|provider: sim-provider, lockwire-sim, mokomoking2501/lockwire, lockwire/sim, false
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|device: cell, Cell, workcell, sim-provider, sim-wasm
    #|application: app, App, cell, missing-task, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_true(lint_has_code(report, "missing-task"))
  assert_true(lint_has_code(report, "unknown-task-binding"))
}

///|
test "isoproject ingest lint reports missing runtime profile" {
  let text =
    #|project: bad.missing.runtime
    #|name: Bad missing runtime
    #|root_id: cell
    #|provider: sim-provider, lockwire-sim, mokomoking2501/lockwire, lockwire/sim, false
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|device: cell, Cell, workcell, sim-provider, sim-wasm
    #|task: fast-cycle, missing-runtime, 1000000, 5, 1000000, sim
    #|application: app, App, cell, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_true(lint_has_code(report, "missing-runtime-profile"))
  assert_true(lint_has_code(report, "unknown-runtime-profile"))
}

///|
test "isoproject ingest lint reports unknown library and provider" {
  let text =
    #|project: bad.unknown.refs
    #|name: Bad unknown refs
    #|root_id: cell
    #|provider: sim-provider, lockwire-sim, mokomoking2501/lockwire, lockwire/sim, false
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|device: cell, Cell, workcell, missing-provider, sim-wasm
    #|task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
    #|application: app, App, cell, fast-cycle, missing-object, cia402-enable-fault-reset, missing-library
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_true(lint_has_code(report, "unknown-provider-slot"))
  assert_true(lint_has_code(report, "unknown-object-set-asset"))
  assert_true(lint_has_code(report, "unknown-library-asset"))
}

///|
test "isoproject ingest lint reports illegal binding fields" {
  let text =
    #|project: bad.binding
    #|name: Bad binding
    #|root_id: cell
    #|provider: sim-provider, lockwire-sim, mokomoking2501/lockwire, lockwire/sim, false
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|device: cell, Cell, workcell, sim-provider, sim-wasm
    #|task: fast-cycle, sim-wasm, -1, -1, 0, sim
    #|application: app, App, cell, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
  let report = lint_ingested_project(parse_iso_project_yaml(text))
  assert_false(report.passes())
  assert_true(lint_has_code(report, "invalid-task-period"))
  assert_true(lint_has_code(report, "invalid-task-priority"))
  assert_true(lint_has_code(report, "invalid-task-deadline"))
}
