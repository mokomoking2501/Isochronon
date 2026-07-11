///|
/// Revision-bound inspection of declared link capability vectors.
///
/// The matrix derives obligations from project declarations only. It never
/// probes a provider, opens a NIC or promotes declarations to live evidence.

///|
pub(all) struct WorkbenchCapabilityIssue {
  severity : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchDeviceCapabilityResource {
  device_id : String
  label : String
  family : String
  provider_slot : String
  runtime_target : String
  capability_declared : Bool
  single_initiator : Bool
  bounded_delay : Bool
  total_order_delivery : Bool
  partition_possible : Bool
  clock_sync : String
  e2_strength : String
  envelope_kind : String
  partition_faults_required : Bool
  absolute_time_allowed : Bool
  application_ids : Array[String]
  task_ids : Array[String]
  hard_deadline_task_count : Int
  physical_clock_task_count : Int
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchCapabilityMatrixResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_revision : Int
  declaration_checked : Bool
  device_count : Int
  declared_capability_count : Int
  missing_capability_count : Int
  strong_e2_count : Int
  logical_quantile_count : Int
  bounded_delay_count : Int
  unbounded_delay_count : Int
  partition_possible_count : Int
  physical_sync_count : Int
  hard_deadline_binding_count : Int
  physical_clock_binding_count : Int
  incompatible_binding_count : Int
  issue_count : Int
  capability_observed : Bool
  capability_verified : Bool
  source_files_verified : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  devices : Array[WorkbenchDeviceCapabilityResource]
  issues : Array[WorkbenchCapabilityIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCapabilityMatrixResource::to_json_text(
  self : WorkbenchCapabilityMatrixResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchCapabilityMatrixResource::passes_no_live_boundary(
  self : WorkbenchCapabilityMatrixResource,
) -> Bool {
  let expected_status = if self.issue_count == 0 { "valid" } else { "invalid" }
  self.schema == @shared.ProjectCapabilities.response_schema() &&
  self.source == "isoproject.link-capability-declaration" &&
  self.project_revision > 0 &&
  self.declaration_checked &&
  self.device_count == self.devices.length() &&
  self.declared_capability_count ==
  self.devices.filter(device => device.capability_declared).length() &&
  self.missing_capability_count ==
  self.devices.filter(device => !device.capability_declared).length() &&
  self.device_count ==
  self.declared_capability_count + self.missing_capability_count &&
  self.strong_e2_count ==
  self.devices.filter(device => device.e2_strength == "strong-delta").length() &&
  self.logical_quantile_count ==
  self.devices
  .filter(device => device.e2_strength == "logical-quantile")
  .length() &&
  self.bounded_delay_count ==
  self.devices
  .filter(device => device.capability_declared && device.bounded_delay)
  .length() &&
  self.unbounded_delay_count ==
  self.devices
  .filter(device => device.capability_declared && !device.bounded_delay)
  .length() &&
  self.partition_possible_count ==
  self.devices.filter(device => device.partition_possible).length() &&
  self.physical_sync_count ==
  self.devices.filter(device => device.clock_sync == "physical").length() &&
  self.hard_deadline_binding_count ==
  self.devices.fold(init=0, fn(count, device) {
    count + device.hard_deadline_task_count
  }) &&
  self.physical_clock_binding_count ==
  self.devices.fold(init=0, fn(count, device) {
    count + device.physical_clock_task_count
  }) &&
  self.incompatible_binding_count ==
  self.issues
  .filter(issue => issue.code != "missing-capability-vector")
  .length() &&
  self.issue_count == self.issues.length() &&
  self.status == expected_status &&
  self.devices.all(device => device_resource_valid(self, device)) &&
  self.issues.all(issue => {
    let expected_target_kind = if issue.code == "missing-capability-vector" {
      "device"
    } else {
      "application"
    }
    issue.severity == "error" &&
    capability_issue_code(issue.code) &&
    issue.target_kind == expected_target_kind &&
    issue.target_id.length() > 0 &&
    issue.message.length() > 0
  }) &&
  arrays_are_sorted(self) &&
  !self.capability_observed &&
  !self.capability_verified &&
  !self.source_files_verified &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn workbench_capability_matrix_resource(
  project : @project.IsoProject,
  project_revision : Int,
) -> WorkbenchCapabilityMatrixResource {
  let lint = project.lint()
  let issues = lint.issues
    .filter(issue => capability_issue_code(issue.code))
    .map(issue => {
      severity: "error",
      code: issue.code,
      target_kind: if issue.code == "missing-capability-vector" {
        "device"
      } else {
        "application"
      },
      target_id: display_id(issue.target),
      message: issue.message,
    })
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let devices = project.device_tree.devices.map(device => {
    device_resource(project, issues, device)
  })
  devices.sort_by((left, right) => device_key(left).compare(device_key(right)))
  {
    schema: @shared.ProjectCapabilities.response_schema(),
    status: if issues.is_empty() {
      "valid"
    } else {
      "invalid"
    },
    source: "isoproject.link-capability-declaration",
    project_id: project.id,
    project_revision,
    declaration_checked: true,
    device_count: devices.length(),
    declared_capability_count: devices
    .filter(device => device.capability_declared)
    .length(),
    missing_capability_count: devices
    .filter(device => !device.capability_declared)
    .length(),
    strong_e2_count: devices
    .filter(device => device.e2_strength == "strong-delta")
    .length(),
    logical_quantile_count: devices
    .filter(device => device.e2_strength == "logical-quantile")
    .length(),
    bounded_delay_count: devices
    .filter(device => device.capability_declared && device.bounded_delay)
    .length(),
    unbounded_delay_count: devices
    .filter(device => device.capability_declared && !device.bounded_delay)
    .length(),
    partition_possible_count: devices
    .filter(device => device.partition_possible)
    .length(),
    physical_sync_count: devices
    .filter(device => device.clock_sync == "physical")
    .length(),
    hard_deadline_binding_count: devices.fold(init=0, fn(count, device) {
      count + device.hard_deadline_task_count
    }),
    physical_clock_binding_count: devices.fold(init=0, fn(count, device) {
      count + device.physical_clock_task_count
    }),
    incompatible_binding_count: lint.incompatible_capability_binding_count,
    issue_count: issues.length(),
    capability_observed: false,
    capability_verified: false,
    source_files_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    devices,
    issues,
  }
}

///|
pub fn workbench_capability_matrix_fixture_resource(
  project_revision : Int,
) -> WorkbenchCapabilityMatrixResource {
  workbench_capability_matrix_resource(
    @project.iso_project_fixture(),
    project_revision,
  )
}

///|
fn device_resource(
  project : @project.IsoProject,
  issues : ArrayView[WorkbenchCapabilityIssue],
  device : @project.DeviceNode,
) -> WorkbenchDeviceCapabilityResource {
  let application_ids = application_ids_for_device(project, device.id)
  let task_ids = task_ids_for_applications(project, application_ids)
  let hard_deadline_task_count = task_ids
    .filter(task_id => task_has_deadline(project, task_id))
    .length()
  let physical_clock_task_count = task_ids
    .filter(task_id => task_uses_physical_clock(project, task_id))
    .length()
  let issue_count = device_issue_count(issues, device.id, application_ids)
  match device.capabilities {
    Some(capabilities) =>
      {
        device_id: device.id,
        label: device.label,
        family: device.family,
        provider_slot: device.provider_slot,
        runtime_target: device.runtime_target,
        capability_declared: true,
        single_initiator: capabilities.single_initiator,
        bounded_delay: capabilities.bounded_delay,
        total_order_delivery: capabilities.total_order_delivery,
        partition_possible: capabilities.partition_possible,
        clock_sync: capabilities.clock_sync.label(),
        e2_strength: capabilities.e2_strength(),
        envelope_kind: capabilities.envelope_kind(),
        partition_faults_required: capabilities.partition_faults_required(),
        absolute_time_allowed: capabilities.absolute_time_allowed(),
        application_ids,
        task_ids,
        hard_deadline_task_count,
        physical_clock_task_count,
        status: if issue_count == 0 {
          "valid"
        } else {
          "incompatible"
        },
        issue_count,
      }
    None =>
      {
        device_id: device.id,
        label: device.label,
        family: device.family,
        provider_slot: device.provider_slot,
        runtime_target: device.runtime_target,
        capability_declared: false,
        single_initiator: false,
        bounded_delay: false,
        total_order_delivery: false,
        partition_possible: false,
        clock_sync: "missing",
        e2_strength: "unavailable",
        envelope_kind: "unavailable",
        partition_faults_required: false,
        absolute_time_allowed: false,
        application_ids,
        task_ids,
        hard_deadline_task_count,
        physical_clock_task_count,
        status: "missing",
        issue_count,
      }
  }
}

///|
fn device_resource_valid(
  resource : WorkbenchCapabilityMatrixResource,
  device : WorkbenchDeviceCapabilityResource,
) -> Bool {
  let expected_issue_count = device_issue_count(
    resource.issues,
    device.device_id,
    device.application_ids,
  )
  let capability_shape_valid = if device.capability_declared {
    let expected_e2_strength = if device.bounded_delay &&
      device.total_order_delivery {
      "strong-delta"
    } else {
      "logical-quantile"
    }
    let expected_envelope_kind = if device.bounded_delay {
      "worst-case"
    } else {
      "statistical"
    }
    let expected_status = if expected_issue_count == 0 {
      "valid"
    } else {
      "incompatible"
    }
    valid_clock_sync(device.clock_sync) &&
    device.e2_strength == expected_e2_strength &&
    device.envelope_kind == expected_envelope_kind &&
    device.partition_faults_required == device.partition_possible &&
    device.absolute_time_allowed == (device.clock_sync == "physical") &&
    device.status == expected_status
  } else {
    !device.single_initiator &&
    !device.bounded_delay &&
    !device.total_order_delivery &&
    !device.partition_possible &&
    device.clock_sync == "missing" &&
    device.e2_strength == "unavailable" &&
    device.envelope_kind == "unavailable" &&
    !device.partition_faults_required &&
    !device.absolute_time_allowed &&
    device.status == "missing" &&
    expected_issue_count > 0
  }
  device.issue_count == expected_issue_count &&
  strings_sorted_unique(device.application_ids) &&
  strings_sorted_unique(device.task_ids) &&
  device.hard_deadline_task_count >= 0 &&
  device.hard_deadline_task_count <= device.task_ids.length() &&
  device.physical_clock_task_count >= 0 &&
  device.physical_clock_task_count <= device.task_ids.length() &&
  capability_shape_valid
}

///|
fn application_ids_for_device(
  project : @project.IsoProject,
  device_id : String,
) -> Array[String] {
  let ids = project.applications
    .filter(app => app.device_id == device_id)
    .map(app => app.id)
  ids.sort_by((left, right) => left.compare(right))
  unique_strings(ids)
}

///|
fn task_ids_for_applications(
  project : @project.IsoProject,
  application_ids : ArrayView[String],
) -> Array[String] {
  let ids : Array[String] = []
  for app in project.applications {
    if application_ids.contains(app.id) {
      for task_id in app.task_ids {
        ids.push(task_id)
      }
    }
  }
  ids.sort_by((left, right) => left.compare(right))
  unique_strings(ids)
}

///|
fn task_has_deadline(project : @project.IsoProject, task_id : String) -> Bool {
  project.tasks.any(task => {
    task.id == task_id &&
    (match task.deadline_ns {
      Some(value) => value > 0L
      None => false
    })
  })
}

///|
fn task_uses_physical_clock(
  project : @project.IsoProject,
  task_id : String,
) -> Bool {
  project.tasks.any(task => {
    task.id == task_id && task.clock_domain == "physical"
  })
}

///|
fn device_issue_count(
  issues : ArrayView[WorkbenchCapabilityIssue],
  device_id : String,
  application_ids : ArrayView[String],
) -> Int {
  issues
  .filter(issue => {
    (issue.target_kind == "device" && issue.target_id == display_id(device_id)) ||
    (
      issue.target_kind == "application" &&
      application_ids.contains(issue.target_id)
    )
  })
  .length()
}

///|
fn capability_issue_code(code : String) -> Bool {
  code == "missing-capability-vector" ||
  code == "hard-deadline-on-unbounded-link" ||
  code == "physical-clock-without-physical-sync"
}

///|
fn valid_clock_sync(value : String) -> Bool {
  value == "none" ||
  value == "causal" ||
  value == "windowed" ||
  value == "physical"
}

///|
fn arrays_are_sorted(resource : WorkbenchCapabilityMatrixResource) -> Bool {
  sorted_by(resource.devices, device_key) &&
  sorted_by(resource.issues, issue_key)
}

///|
fn[T] sorted_by(values : ArrayView[T], key : (T) -> String) -> Bool {
  for index = 1; index < values.length(); index = index + 1 {
    if key(values[index - 1]).compare(key(values[index])) > 0 {
      return false
    }
  }
  true
}

///|
fn strings_sorted_unique(values : ArrayView[String]) -> Bool {
  for index = 1; index < values.length(); index = index + 1 {
    if values[index - 1].compare(values[index]) >= 0 {
      return false
    }
  }
  true
}

///|
fn unique_strings(values : ArrayView[String]) -> Array[String] {
  let out : Array[String] = []
  for value in values {
    if out.is_empty() || out[out.length() - 1] != value {
      out.push(value)
    }
  }
  out
}

///|
fn device_key(device : WorkbenchDeviceCapabilityResource) -> String {
  device.to_json().stringify()
}

///|
fn issue_key(issue : WorkbenchCapabilityIssue) -> String {
  issue.code +
  "|" +
  issue.target_kind +
  "|" +
  issue.target_id +
  "|" +
  issue.message
}

///|
fn display_id(value : String) -> String {
  if value.length() == 0 {
    "<empty>"
  } else {
    value
  }
}
