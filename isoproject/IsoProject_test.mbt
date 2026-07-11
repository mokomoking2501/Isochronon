///|
test "isoproject fixture declares engineering project shape" {
  let project = iso_project_fixture()
  assert_eq(project.id, "iso.demo.axis")
  assert_eq(project.device_tree.devices.length(), 2)
  assert_eq(project.applications.length(), 1)
  assert_eq(project.tasks.length(), 1)
  assert_eq(project.runtime_profiles.length(), 2)
  assert_true(
    project.device_tree.devices.all(device => device.capabilities is Some(_)),
  )
  assert_true(project.libraries.contains_asset("fieldbus-core-cia402"))
  assert_true(project.libraries.contains_provider_slot("moonecat-provider"))
}

///|
test "isoproject fixture lint passes" {
  let report = iso_project_fixture().lint()
  assert_true(report.passes())
  assert_eq(report.issue_count, 0)
  assert_eq(report.live_profile_count, 0)
  assert_eq(report.missing_capability_count, 0)
  assert_eq(report.incompatible_capability_binding_count, 0)
}

///|
test "isoproject lint finds missing top level sections" {
  let project = IsoProject::make(
    id="bad.empty",
    name="Bad empty project",
    device_tree=DeviceTree::empty(),
    applications=[],
    tasks=[],
    libraries=LibraryRegistry::empty(),
    runtime_profiles=[],
  )
  let report = project.lint()
  assert_false(report.passes())
  assert_eq(report.missing_device_count, 1)
  assert_eq(report.missing_application_count, 1)
  assert_eq(report.missing_task_count, 1)
  assert_eq(report.missing_library_count, 1)
  assert_eq(report.missing_capability_count, 0)
  assert_true(
    report.issues.any(fn(issue) { issue.code == "missing-runtime-profile" }),
  )
}

///|
test "isoproject lint finds broken bindings" {
  let project = IsoProject::make(
    id="bad.bindings",
    name="Bad bindings",
    device_tree=DeviceTree::make(root_id="cell", devices=[
      DeviceNode::make(
        id="axis",
        label="Axis",
        family="cia402-axis",
        provider_slot="missing-provider",
        runtime_target="sim-native",
        capabilities=LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=Physical,
        ),
      ),
    ]),
    applications=[
      Application::make(
        id="app",
        label="App",
        device_id="missing-device",
        task_ids=["missing-task"],
        object_set_assets=["missing-object"],
        protocol_session_assets=[],
        library_assets=["missing-library"],
      ),
    ],
    tasks=[
      TaskConfig::make(
        id="bad-task",
        runtime_profile_id="missing-runtime",
        period_ns=-1L,
        priority=-1,
        deadline_ns=0L,
      ),
    ],
    libraries=LibraryRegistry::make(assets=[], provider_slots=[
      ProviderSlot::make(
        id="known-provider",
        provider_id="known",
        package_id="known/package",
        descriptor_path="known/path",
      ),
    ]),
    runtime_profiles=[
      RuntimeProfile::make(
        id="sim-native",
        kind=SimNative,
        lockwire_backend="native-sim",
      ),
    ],
  )
  let report = project.lint()
  assert_false(report.passes())
  assert_true(report.invalid_binding_count >= 7)
  assert_true(
    report.issues.any(fn(issue) { issue.code == "unknown-provider-slot" }),
  )
  assert_true(
    report.issues.any(fn(issue) { issue.code == "unknown-task-binding" }),
  )
  assert_true(
    report.issues.any(fn(issue) {
      issue.code == "missing-protocol-session-binding"
    }),
  )
}

///|
test "runtime profile labels and offline boundary are explicit" {
  assert_eq(RuntimeProfileKind::SimNative.label(), "sim-native")
  assert_eq(RuntimeProfileKind::SimWasm.label(), "sim-wasm")
  assert_eq(RuntimeProfileKind::RealLinux.label(), "real-linux")
  assert_true(RuntimeProfileKind::SimWasm.is_offline())
  assert_true(RuntimeProfileKind::FaultCampaign.is_offline())
  assert_false(RuntimeProfileKind::RealLinux.is_offline())
  assert_false(RuntimeProfileKind::RealEmbedded.is_offline())
}

///|
test "link capability vector derives obligations from components" {
  let strict = LinkCapabilityVector::make(
    single_initiator=true,
    bounded_delay=true,
    total_order_delivery=true,
    partition_possible=false,
    clock_sync=Physical,
  )
  assert_eq(strict.e2_strength(), "strong-delta")
  assert_eq(strict.envelope_kind(), "worst-case")
  assert_true(strict.absolute_time_allowed())
  assert_false(strict.partition_faults_required())
  let distributed = LinkCapabilityVector::make(
    single_initiator=false,
    bounded_delay=false,
    total_order_delivery=false,
    partition_possible=true,
    clock_sync=Causal,
  )
  assert_eq(distributed.e2_strength(), "logical-quantile")
  assert_eq(distributed.envelope_kind(), "statistical")
  assert_false(distributed.absolute_time_allowed())
  assert_true(distributed.partition_faults_required())
}

///|
test "project lint rejects missing and incompatible capability declarations" {
  let base = iso_project_fixture()
  let missing_device = { ..base.device_tree.devices[1], capabilities: None }
  let missing = {
    ..base,
    device_tree: DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      base.device_tree.devices[0],
      missing_device,
    ]),
  }.lint()
  assert_eq(missing.missing_capability_count, 1)
  assert_true(
    missing.issues.any(issue => issue.code == "missing-capability-vector"),
  )
  let unbounded = LinkCapabilityVector::make(
    single_initiator=false,
    bounded_delay=false,
    total_order_delivery=false,
    partition_possible=true,
    clock_sync=Causal,
  )
  let unbounded_device = {
    ..base.device_tree.devices[1],
    capabilities: Some(unbounded),
  }
  let physical_task = { ..base.tasks[0], clock_domain: "physical" }
  let incompatible = {
    ..base,
    device_tree: DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      base.device_tree.devices[0],
      unbounded_device,
    ]),
    tasks: [physical_task],
  }.lint()
  assert_eq(incompatible.incompatible_capability_binding_count, 2)
  assert_true(
    incompatible.issues.any(issue => {
      issue.code == "hard-deadline-on-unbounded-link"
    }),
  )
  assert_true(
    incompatible.issues.any(issue => {
      issue.code == "physical-clock-without-physical-sync"
    }),
  )
}

///|
test "capability lint does not select an arbitrary duplicate binding" {
  let base = iso_project_fixture()
  let duplicate_device = {
    ..base.device_tree.devices[1],
    capabilities: Some(
      LinkCapabilityVector::make(
        single_initiator=false,
        bounded_delay=false,
        total_order_delivery=false,
        partition_possible=true,
        clock_sync=Causal,
      ),
    ),
  }
  let duplicate_task = {
    ..base.tasks[0],
    deadline_ns: None,
    clock_domain: "sim",
  }
  let project = {
    ..base,
    device_tree: DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      duplicate_device,
      base.device_tree.devices[1],
      base.device_tree.devices[0],
    ]),
    tasks: [duplicate_task, base.tasks[0]],
  }
  let reversed = {
    ..project,
    device_tree: DeviceTree::make(
      root_id=project.device_tree.root_id,
      devices=project.device_tree.devices.rev(),
    ),
    tasks: project.tasks.rev(),
  }
  assert_eq(project.lint().incompatible_capability_binding_count, 0)
  assert_eq(
    project.lint().incompatible_capability_binding_count,
    reversed.lint().incompatible_capability_binding_count,
  )
}
