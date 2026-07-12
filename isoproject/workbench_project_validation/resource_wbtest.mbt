///|
test "project validation fixture resolves the active binding graph" {
  let resource = workbench_project_validation_resource(
    @project.iso_project_fixture(),
    7,
  )
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.model_lint_issue_count, 0)
  assert_eq(resource.inspection_issue_count, 0)
  assert_eq(resource.declaration_count, 15)
  assert_eq(resource.device_count, 2)
  assert_eq(resource.application_count, 1)
  assert_eq(resource.task_count, 1)
  assert_eq(resource.asset_count, 5)
  assert_eq(resource.provider_slot_count, 3)
  assert_eq(resource.runtime_profile_count, 2)
  assert_eq(resource.binding_count, 13)
  assert_eq(resource.resolved_binding_count, 13)
  assert_eq(resource.unresolved_binding_count, 0)
  assert_true(resource.declaration_valid)
  assert_true(resource.binding_valid)
  assert_false(resource.provider_runtime_verified)
  assert_false(resource.runtime_observation_verified)
}

///|
test "project validation preserves model lint issues and missing bindings" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id="missing-root", devices=[
      @project.DeviceNode::make(
        id="axis",
        label="Axis",
        family="axis",
        provider_slot="missing-provider",
        runtime_target="sim",
        capabilities=@project.LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=@project.Physical,
        ),
        parent_id="missing-parent",
      ),
    ]),
    applications: [
      @project.Application::make(
        id="bad-app",
        label="Bad app",
        device_id="missing-device",
        task_ids=["missing-task"],
        object_set_assets=["missing-object"],
        protocol_session_assets=[],
        library_assets=[],
      ),
    ],
    tasks: [
      @project.TaskConfig::make(
        id="bad-task",
        runtime_profile_id="missing-profile",
        period_ns=0L,
        priority=-1,
        deadline_ns=0L,
      ),
    ],
  }
  let resource = workbench_project_validation_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_eq(resource.lint_status, "fail")
  assert_true(resource.model_lint_issue_count >= 8)
  assert_true(resource.unresolved_binding_count >= 7)
  assert_true(has_issue(resource, "unknown-provider-slot"))
  assert_true(has_issue(resource, "unknown-application-device"))
  assert_true(has_issue(resource, "unknown-runtime-profile"))
  assert_true(has_issue(resource, "binding-missing-target"))
  assert_false(resource.binding_valid)
}

///|
test "project validation marks duplicate declarations as ambiguous" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(
      root_id="cell-0",
      devices=base.device_tree.devices + [base.device_tree.devices[0]],
    ),
    runtime_profiles: base.runtime_profiles + [base.runtime_profiles[0]],
  }
  let resource = workbench_project_validation_resource(project, 3)
  assert_true(resource.passes_no_live_boundary())
  assert_false(resource.declaration_valid)
  assert_false(resource.binding_valid)
  assert_true(has_issue(resource, "duplicate-declaration-id"))
  assert_true(has_issue(resource, "binding-ambiguous-target"))
  assert_true(
    resource.bindings.any(binding => {
      binding.kind == "project-root" && binding.status == "ambiguous-target"
    }),
  )
  assert_true(
    resource.bindings.any(binding => {
      binding.kind == "task-profile" && binding.status == "ambiguous-target"
    }),
  )
}

///|
test "project validation keeps an empty project id inspectable" {
  let base = @project.iso_project_fixture()
  let resource = workbench_project_validation_resource({ ..base, id: "" }, 4)
  assert_true(resource.passes_no_live_boundary())
  assert_false(resource.declaration_valid)
  assert_true(has_issue(resource, "empty-declaration-id"))
}

///|
test "project validation output is independent of declaration order" {
  let base = @project.iso_project_fixture()
  let reversed = {
    ..base,
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    applications: base.applications.rev(),
    tasks: base.tasks.rev(),
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
      protocol_adapter_bindings=base.libraries.protocol_adapter_bindings.rev(),
    ),
    runtime_profiles: base.runtime_profiles.rev(),
  }
  assert_eq(
    workbench_project_validation_resource(base, 1).to_json_text(),
    workbench_project_validation_resource(reversed, 1).to_json_text(),
  )
}

///|
test "project validation preserves protocol session role and edge ownership" {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let missing_role = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: [application.protocol_role_bindings[0]],
      },
    ],
  }
  let role_resource = workbench_project_validation_resource(missing_role, 1)
  assert_true(
    role_resource.issues.any(issue => {
      issue.code == "missing-protocol-role-binding" &&
      issue.target_kind == "protocol-role"
    }),
  )
  let assets = base.libraries.assets.map(asset => {
    if asset.id == "cia402-enable-fault-reset" {
      { ..asset, symbol: "missing_protocol_symbol" }
    } else {
      asset
    }
  })
  let missing_session = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets~,
      provider_slots=base.libraries.provider_slots,
      protocol_adapter_bindings=base.libraries.protocol_adapter_bindings,
    ),
  }
  let session_resource = workbench_project_validation_resource(
    missing_session, 1,
  )
  assert_true(
    session_resource.issues.any(issue => {
      issue.code == "unresolved-protocol-contract" &&
      issue.target_kind == "protocol-session"
    }),
  )
  let weak = @project.DeviceNode::make(
    id="edge-weak",
    label="Weak edge",
    family="edge",
    provider_slot="sim-provider",
    runtime_target="sim-wasm",
    parent_id="cell-0",
    capabilities=@project.LinkCapabilityVector::make(
      single_initiator=false,
      bounded_delay=false,
      total_order_delivery=false,
      partition_possible=true,
      clock_sync=@project.Causal,
    ),
  )
  let edge_project = {
    ..base,
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices + [weak],
    ),
    applications: [
      {
        ..application,
        protocol_role_bindings: application.protocol_role_bindings.map(binding => {
          if binding.role == "controller" {
            { ..binding, device_id: weak.id }
          } else {
            binding
          }
        }),
      },
    ],
  }
  let edge_resource = workbench_project_validation_resource(edge_project, 1)
  assert_true(
    edge_resource.issues.any(issue => {
      issue.code == "protocol-bounded-message-on-unbounded-sender" &&
      issue.target_kind == "protocol-edge"
    }),
  )
  assert_true(edge_resource.passes_no_live_boundary())
}

///|
test "project validation JSON round trips and rejects typed tampering" {
  let resource = workbench_project_validation_resource(
    @project.iso_project_fixture(),
    1,
  )
  let decoded : WorkbenchProjectValidationResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
  assert_false({ ..resource, binding_count: 99 }.passes_no_live_boundary())
  assert_false(
    { ..resource, provider_runtime_verified: true }.passes_no_live_boundary(),
  )
  let bindings = resource.bindings.copy()
  bindings[0] = { ..bindings[0], status: "missing-target" }
  assert_false({ ..resource, bindings, }.passes_no_live_boundary())
  let declarations = resource.declarations.copy()
  declarations[0] = { ..declarations[0], status: "duplicate-declaration-id" }
  assert_false({ ..resource, declarations, }.passes_no_live_boundary())
}

///|
fn has_issue(
  resource : WorkbenchProjectValidationResource,
  code : String,
) -> Bool {
  resource.issues.any(issue => issue.code == code)
}
