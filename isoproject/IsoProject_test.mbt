///|
test "isoproject fixture declares engineering project shape" {
  let project = iso_project_fixture()
  assert_eq(project.id, "iso.demo.axis")
  assert_eq(project.device_tree.devices.length(), 2)
  assert_eq(project.applications.length(), 1)
  assert_eq(project.tasks.length(), 1)
  assert_eq(project.runtime_profiles.length(), 2)
  assert_true(project.libraries.contains_asset("fieldbus-core-cia402"))
  assert_true(project.libraries.contains_provider_slot("moonecat-provider"))
}

///|
test "isoproject fixture lint passes" {
  let report = iso_project_fixture().lint()
  assert_true(report.passes())
  assert_eq(report.issue_count, 0)
  assert_eq(report.live_profile_count, 0)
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
