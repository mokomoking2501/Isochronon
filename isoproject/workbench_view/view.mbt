///|
/// Read-only resource models for the IsoProject engineering workbench.
///
/// These snapshots project the typed engineering model into stable JSON. They
/// never inspect a NIC or infer runtime state from project configuration.

///|
pub(all) struct WorkbenchProjectNode {
  id : String
  label : String
  family : String
  provider_slot : String
  runtime_target : String
  parent_id : String?
  application_ids : Array[String]
  task_ids : Array[String]
  source_status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectTreeResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_name : String
  root_id : String
  node_count : Int
  application_count : Int
  live_observed : Bool
  nodes : Array[WorkbenchProjectNode]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectTreeResource::to_json_text(
  self : WorkbenchProjectTreeResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProjectTreeResource::passes_no_live_boundary(
  self : WorkbenchProjectTreeResource,
) -> Bool {
  self.schema == @shared.ProjectTree.response_schema() &&
  self.status == "ok" &&
  self.source == "isoproject.typed-model" &&
  self.project_id.length() > 0 &&
  self.root_id.length() > 0 &&
  self.node_count == self.nodes.length() &&
  self.application_count >= 0 &&
  !self.live_observed &&
  self.nodes.all(node => node.source_status == "configured")
}

///|
pub(all) struct WorkbenchTaskItem {
  id : String
  runtime_profile_id : String
  runtime_kind : String
  lockwire_backend : String
  period_ns : String?
  priority : Int
  deadline_ns : String?
  clock_domain : String
  device_ids : Array[String]
  configuration_status : String
  runtime_status : String
  live_io_required : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchTaskResource {
  schema : String
  status : String
  source : String
  project_id : String
  lint_status : String
  lint_issue_count : Int
  task_count : Int
  configured_count : Int
  invalid_count : Int
  running_count : Int
  failed_count : Int
  not_observed_count : Int
  live_observed : Bool
  tasks : Array[WorkbenchTaskItem]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchTaskResource::to_json_text(
  self : WorkbenchTaskResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchTaskResource::passes_no_live_boundary(
  self : WorkbenchTaskResource,
) -> Bool {
  self.schema == @shared.Tasks.response_schema() &&
  self.status == "ok" &&
  self.source == "isoproject.typed-model" &&
  self.project_id.length() > 0 &&
  (self.lint_status == "pass" || self.lint_status == "fail") &&
  self.lint_issue_count >= 0 &&
  self.task_count == self.tasks.length() &&
  self.task_count == self.configured_count + self.invalid_count &&
  self.running_count == 0 &&
  self.failed_count == 0 &&
  self.not_observed_count == self.task_count &&
  !self.live_observed &&
  self.tasks.all(task => task.runtime_status == "not-observed")
}

///|
pub fn workbench_project_tree_resource(
  project : @project.IsoProject,
) -> WorkbenchProjectTreeResource {
  let nodes = project.device_tree.devices.map(device => {
    let application_ids = application_ids_for_device(project, device.id)
    {
      id: device.id,
      label: device.label,
      family: device.family,
      provider_slot: device.provider_slot,
      runtime_target: device.runtime_target,
      parent_id: device.parent_id,
      application_ids,
      task_ids: task_ids_for_applications(project, application_ids),
      source_status: "configured",
    }
  })
  {
    schema: @shared.ProjectTree.response_schema(),
    status: "ok",
    source: "isoproject.typed-model",
    project_id: project.id,
    project_name: project.name,
    root_id: project.device_tree.root_id,
    node_count: nodes.length(),
    application_count: project.applications.length(),
    live_observed: false,
    nodes,
  }
}

///|
pub fn workbench_task_resource(
  project : @project.IsoProject,
) -> WorkbenchTaskResource {
  let tasks = project.tasks.map(task => task_item(project, task))
  let lint = project.lint()
  let configured_count = tasks
    .filter(fn(item) { item.configuration_status == "configured" })
    .length()
  {
    schema: @shared.Tasks.response_schema(),
    status: "ok",
    source: "isoproject.typed-model",
    project_id: project.id,
    lint_status: if lint.passes() {
      "pass"
    } else {
      "fail"
    },
    lint_issue_count: lint.issue_count,
    task_count: tasks.length(),
    configured_count,
    invalid_count: tasks.length() - configured_count,
    running_count: 0,
    failed_count: 0,
    not_observed_count: tasks.length(),
    live_observed: false,
    tasks,
  }
}

///|
fn task_item(
  project : @project.IsoProject,
  task : @project.TaskConfig,
) -> WorkbenchTaskItem {
  match runtime_profile(project, task.runtime_profile_id) {
    Some(profile) =>
      {
        id: task.id,
        runtime_profile_id: task.runtime_profile_id,
        runtime_kind: profile.kind.label(),
        lockwire_backend: profile.lockwire_backend,
        period_ns: optional_int64_text(task.period_ns),
        priority: task.priority,
        deadline_ns: optional_int64_text(task.deadline_ns),
        clock_domain: task.clock_domain,
        device_ids: device_ids_for_task(project, task.id),
        configuration_status: "configured",
        runtime_status: "not-observed",
        live_io_required: profile.live_io_required,
      }
    None =>
      {
        id: task.id,
        runtime_profile_id: task.runtime_profile_id,
        runtime_kind: "unknown",
        lockwire_backend: "",
        period_ns: optional_int64_text(task.period_ns),
        priority: task.priority,
        deadline_ns: optional_int64_text(task.deadline_ns),
        clock_domain: task.clock_domain,
        device_ids: device_ids_for_task(project, task.id),
        configuration_status: "invalid-profile",
        runtime_status: "not-observed",
        live_io_required: false,
      }
  }
}

///|
fn optional_int64_text(value : Int64?) -> String? {
  match value {
    Some(value) => Some(value.to_string())
    None => None
  }
}

///|
fn runtime_profile(
  project : @project.IsoProject,
  profile_id : String,
) -> @project.RuntimeProfile? {
  for profile in project.runtime_profiles {
    if profile.id == profile_id {
      return Some(profile)
    }
  }
  None
}

///|
fn application_ids_for_device(
  project : @project.IsoProject,
  device_id : String,
) -> Array[String] {
  let application_ids : Array[String] = []
  for app in project.applications {
    if app.device_id == device_id {
      application_ids.push(app.id)
    }
  }
  application_ids
}

///|
fn task_ids_for_applications(
  project : @project.IsoProject,
  application_ids : ArrayView[String],
) -> Array[String] {
  let task_ids : Array[String] = []
  for app in project.applications {
    if application_ids.contains(app.id) {
      for task_id in app.task_ids {
        if !task_ids.contains(task_id) {
          task_ids.push(task_id)
        }
      }
    }
  }
  task_ids
}

///|
fn device_ids_for_task(
  project : @project.IsoProject,
  task_id : String,
) -> Array[String] {
  let device_ids : Array[String] = []
  for app in project.applications {
    if app.task_ids.contains(task_id) && !device_ids.contains(app.device_id) {
      device_ids.push(app.device_id)
    }
  }
  device_ids
}
