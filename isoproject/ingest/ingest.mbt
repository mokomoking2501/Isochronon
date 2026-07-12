///|
/// Text ingest for local IsoProject fixtures.

///|
pub(all) suberror ProjectIngestError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub fn parse_iso_project_text(
  text : String,
) -> @project.IsoProject raise ProjectIngestError {
  let trimmed = text[:].trim()
  if trimmed.has_prefix("{") {
    parse_iso_project_json(text)
  } else {
    parse_iso_project_yaml(text)
  }
}

///|
pub fn parse_iso_project_json(
  text : String,
) -> @project.IsoProject raise ProjectIngestError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ProjectIngestError::ParseFailed(err.to_string())
  }
  @project.IsoProject::make(
    id=json_required_string(parsed, "id"),
    name=json_required_string(parsed, "name"),
    device_tree=parse_device_tree_json(
      json_required_value(parsed, "device_tree"),
    ),
    applications=parse_applications_json(parsed),
    tasks=parse_tasks_json(parsed),
    libraries=parse_library_registry_json(
      json_required_value(parsed, "libraries"),
    ),
    runtime_profiles=parse_runtime_profiles_json(parsed),
  )
}

///|
pub fn parse_iso_project_yaml(
  text : String,
) -> @project.IsoProject raise ProjectIngestError {
  let fields = parse_key_value_lines(text)
  @project.IsoProject::make(
    id=required_field(fields, "project"),
    name=required_field(fields, "name"),
    device_tree=@project.DeviceTree::make(
      root_id=required_field(fields, "root_id"),
      devices=parse_devices_fields(fields),
    ),
    applications=parse_applications_fields(fields),
    tasks=parse_tasks_fields(fields),
    libraries=@project.LibraryRegistry::make(
      assets=parse_assets_fields(fields),
      provider_slots=parse_provider_slots_fields(fields),
      protocol_adapter_bindings=parse_protocol_adapter_bindings_fields(fields),
    ),
    runtime_profiles=parse_runtime_profiles_fields(fields),
  )
}

///|
pub fn lint_ingested_project(
  project : @project.IsoProject,
) -> @project.ProjectLintReport {
  let base = project.lint()
  let issues : Array[@project.ProjectLintIssue] = []
  for issue in base.issues {
    issues.push(issue)
  }
  let duplicate_count = append_duplicate_issues(project, issues)
  let object_contracts = @object_binding.assess_object_contract_capabilities(
    project,
  )
  for issue in object_contracts.issues {
    issues.push({
      code: issue.code,
      target: issue.target_id,
      message: issue.message,
    })
  }
  let protocol_sessions = @protocol_binding.assess_protocol_session_capabilities(
    project,
  )
  for issue in protocol_sessions.issues {
    issues.push({
      code: issue.code,
      target: issue.target_id,
      message: issue.message,
    })
  }
  {
    project_id: base.project_id,
    issue_count: issues.length(),
    missing_device_count: base.missing_device_count,
    missing_application_count: base.missing_application_count,
    missing_task_count: base.missing_task_count,
    missing_library_count: base.missing_library_count,
    missing_capability_count: base.missing_capability_count,
    invalid_binding_count: base.invalid_binding_count +
    duplicate_count +
    object_contracts.issue_count +
    protocol_sessions.issue_count,
    incompatible_capability_binding_count: base.incompatible_capability_binding_count,
    unresolved_object_contract_registry_count: object_contracts.unresolved_registry_count,
    incompatible_object_contract_binding_count: object_contracts.incompatible_requirement_count,
    unresolved_protocol_session_count: protocol_sessions.unresolved_session_count,
    incompatible_protocol_edge_count: protocol_sessions.incompatible_edge_count,
    live_profile_count: base.live_profile_count,
    issues,
  }
}

///|
fn parse_device_tree_json(
  json : Json,
) -> @project.DeviceTree raise ProjectIngestError {
  let root_id = json_required_string(json, "root_id")
  match json {
    { "devices": Array(devices_json), .. } => {
      let devices : Array[@project.DeviceNode] = []
      for device_json in devices_json {
        devices.push(parse_device_json(device_json))
      }
      @project.DeviceTree::make(root_id~, devices~)
    }
    _ => raise ProjectIngestError::MissingField("devices")
  }
}

///|
fn parse_device_json(
  json : Json,
) -> @project.DeviceNode raise ProjectIngestError {
  make_device_node(
    id=json_required_string(json, "id"),
    label=json_required_string(json, "label"),
    family=json_required_string(json, "family"),
    provider_slot=json_optional_string(json, "provider_slot").unwrap_or(""),
    runtime_target=json_required_string(json, "runtime_target"),
    capabilities=parse_capabilities_json(json),
    parent_id=json_optional_string(json, "parent_id"),
  )
}

///|
fn parse_applications_json(
  json : Json,
) -> Array[@project.Application] raise ProjectIngestError {
  match json {
    { "applications": Array(apps_json), .. } => {
      let apps : Array[@project.Application] = []
      for app_json in apps_json {
        apps.push(parse_application_json(app_json))
      }
      apps
    }
    _ => raise ProjectIngestError::MissingField("applications")
  }
}

///|
fn parse_application_json(
  json : Json,
) -> @project.Application raise ProjectIngestError {
  @project.Application::make(
    id=json_required_string(json, "id"),
    label=json_required_string(json, "label"),
    device_id=json_required_string(json, "device_id"),
    task_ids=json_required_string_array(json, "task_ids"),
    object_set_assets=json_required_string_array(json, "object_set_assets"),
    protocol_session_assets=json_required_string_array(
      json, "protocol_session_assets",
    ),
    protocol_role_bindings=parse_protocol_role_bindings_json(json),
    library_assets=json_required_string_array(json, "library_assets"),
  )
}

///|
fn parse_protocol_role_bindings_json(
  json : Json,
) -> Array[@project.ProtocolRoleBinding] raise ProjectIngestError {
  match json {
    { "protocol_role_bindings": Array(values), .. } => {
      let bindings : Array[@project.ProtocolRoleBinding] = []
      for value in values {
        bindings.push(
          @project.ProtocolRoleBinding::make(
            protocol_asset_id=json_required_string(value, "protocol_asset_id"),
            role=json_required_string(value, "role"),
            device_id=json_required_string(value, "device_id"),
          ),
        )
      }
      bindings
    }
    _ => []
  }
}

///|
fn parse_tasks_json(
  json : Json,
) -> Array[@project.TaskConfig] raise ProjectIngestError {
  match json {
    { "tasks": Array(tasks_json), .. } => {
      let tasks : Array[@project.TaskConfig] = []
      for task_json in tasks_json {
        tasks.push(parse_task_json(task_json))
      }
      tasks
    }
    _ => raise ProjectIngestError::MissingField("tasks")
  }
}

///|
fn parse_task_json(json : Json) -> @project.TaskConfig raise ProjectIngestError {
  make_task_config(
    id=json_required_string(json, "id"),
    runtime_profile_id=json_required_string(json, "runtime_profile_id"),
    period_ns=json_optional_int64(json, "period_ns"),
    priority=json_optional_int(json, "priority").unwrap_or(10),
    deadline_ns=json_optional_int64(json, "deadline_ns"),
    clock_domain=json_optional_string(json, "clock_domain").unwrap_or("sim"),
  )
}

///|
fn parse_library_registry_json(
  json : Json,
) -> @project.LibraryRegistry raise ProjectIngestError {
  @project.LibraryRegistry::make(
    assets=parse_assets_json(json),
    provider_slots=parse_provider_slots_json(json),
    protocol_adapter_bindings=parse_protocol_adapter_bindings_json(json),
  )
}

///|
fn parse_assets_json(
  json : Json,
) -> Array[@project.ProjectAssetRef] raise ProjectIngestError {
  match json {
    { "assets": Array(assets_json), .. } => {
      let assets : Array[@project.ProjectAssetRef] = []
      for asset_json in assets_json {
        assets.push(parse_asset_json(asset_json))
      }
      assets
    }
    _ => raise ProjectIngestError::MissingField("assets")
  }
}

///|
fn parse_asset_json(
  json : Json,
) -> @project.ProjectAssetRef raise ProjectIngestError {
  make_project_asset_ref(
    id=json_required_string(json, "id"),
    kind=parse_asset_kind(json_required_string(json, "kind"), "kind"),
    package_id=json_required_string(json, "package_id"),
    symbol=json_required_string(json, "symbol"),
    source_path=json_required_string(json, "source_path"),
    provider_slot=json_optional_string(json, "provider_slot"),
  )
}

///|
fn parse_provider_slots_json(
  json : Json,
) -> Array[@project.ProviderSlot] raise ProjectIngestError {
  match json {
    { "provider_slots": Array(slots_json), .. } => {
      let slots : Array[@project.ProviderSlot] = []
      for slot_json in slots_json {
        slots.push(parse_provider_slot_json(slot_json))
      }
      slots
    }
    _ => raise ProjectIngestError::MissingField("provider_slots")
  }
}

///|
fn parse_provider_slot_json(
  json : Json,
) -> @project.ProviderSlot raise ProjectIngestError {
  @project.ProviderSlot::make(
    id=json_required_string(json, "id"),
    provider_id=json_required_string(json, "provider_id"),
    package_id=json_required_string(json, "package_id"),
    descriptor_path=json_required_string(json, "descriptor_path"),
    live_default_allowed=json_optional_bool(json, "live_default_allowed").unwrap_or(
      false,
    ),
  )
}

///|
fn parse_protocol_adapter_bindings_json(
  json : Json,
) -> Array[@project.ProtocolAdapterBinding] raise ProjectIngestError {
  match json {
    { "protocol_adapter_bindings": Array(bindings_json), .. } => {
      let bindings : Array[@project.ProtocolAdapterBinding] = []
      for binding_json in bindings_json {
        bindings.push(parse_protocol_adapter_binding_json(binding_json))
      }
      bindings
    }
    _ => raise ProjectIngestError::MissingField("protocol_adapter_bindings")
  }
}

///|
fn parse_protocol_adapter_binding_json(
  json : Json,
) -> @project.ProtocolAdapterBinding raise ProjectIngestError {
  @project.ProtocolAdapterBinding::make(
    id=json_required_string(json, "id"),
    application_id=json_required_string(json, "application_id"),
    protocol_asset_id=json_required_string(json, "protocol_asset_id"),
    provider_slot_id=json_required_string(json, "provider_slot_id"),
    manifest_id=json_required_string(json, "manifest_id"),
    provider_id=json_required_string(json, "provider_id"),
    source_adapter_id=json_required_string(json, "source_adapter_id"),
    manifest_digest=json_required_string(json, "manifest_digest"),
  )
}

///|
fn parse_runtime_profiles_json(
  json : Json,
) -> Array[@project.RuntimeProfile] raise ProjectIngestError {
  match json {
    { "runtime_profiles": Array(profiles_json), .. } => {
      let profiles : Array[@project.RuntimeProfile] = []
      for profile_json in profiles_json {
        profiles.push(parse_runtime_profile_json(profile_json))
      }
      profiles
    }
    _ => raise ProjectIngestError::MissingField("runtime_profiles")
  }
}

///|
fn parse_runtime_profile_json(
  json : Json,
) -> @project.RuntimeProfile raise ProjectIngestError {
  @project.RuntimeProfile::make(
    id=json_required_string(json, "id"),
    kind=parse_runtime_kind(json_required_string(json, "kind"), "kind"),
    lockwire_backend=json_required_string(json, "lockwire_backend"),
    trace_route=json_optional_string(json, "trace_route").unwrap_or(
      "trace.digest",
    ),
    evidence_policy=json_optional_string(json, "evidence_policy").unwrap_or(
      "offline",
    ),
    live_io_required=json_optional_bool(json, "live_io_required").unwrap_or(
      false,
    ),
  )
}

///|
fn parse_devices_fields(
  fields : Array[(String, String)],
) -> Array[@project.DeviceNode] raise ProjectIngestError {
  let devices : Array[@project.DeviceNode] = []
  for field in fields {
    let (key, value) = field
    if key == "device" {
      devices.push(parse_device_row(value))
    }
  }
  devices
}

///|
fn parse_device_row(
  value : String,
) -> @project.DeviceNode raise ProjectIngestError {
  let parts = split_row(value, "device", 5)
  make_device_node(
    id=clean_value(parts[0].trim().to_owned()),
    label=clean_value(parts[1].trim().to_owned()),
    family=clean_value(parts[2].trim().to_owned()),
    provider_slot=clean_value(parts[3].trim().to_owned()),
    runtime_target=clean_value(parts[4].trim().to_owned()),
    capabilities=parse_capabilities_row(parts),
    parent_id=optional_row_value(parts, 5),
  )
}

///|
fn parse_applications_fields(
  fields : Array[(String, String)],
) -> Array[@project.Application] raise ProjectIngestError {
  let apps : Array[@project.Application] = []
  for field in fields {
    let (key, value) = field
    if key == "application" {
      apps.push(parse_application_row(value))
    }
  }
  for field in fields {
    let (key, value) = field
    if key == "protocol_role" {
      let (application_id, binding) = parse_protocol_role_row(value)
      let matches = apps
        .filter(application => application.id == application_id)
        .length()
      guard matches == 1 else {
        raise ProjectIngestError::InvalidField(
          "protocol_role.application_id", application_id,
        )
      }
      for index, application in apps {
        if application.id == application_id {
          apps[index] = {
            ..application,
            protocol_role_bindings: application.protocol_role_bindings +
            [binding],
          }
        }
      }
    }
  }
  apps
}

///|
fn parse_application_row(
  value : String,
) -> @project.Application raise ProjectIngestError {
  let parts = split_row(value, "application", 7)
  @project.Application::make(
    id=clean_value(parts[0].trim().to_owned()),
    label=clean_value(parts[1].trim().to_owned()),
    device_id=clean_value(parts[2].trim().to_owned()),
    task_ids=parse_list(parts[3].trim().to_owned()),
    object_set_assets=parse_list(parts[4].trim().to_owned()),
    protocol_session_assets=parse_list(parts[5].trim().to_owned()),
    library_assets=parse_list(parts[6].trim().to_owned()),
  )
}

///|
fn parse_protocol_role_row(
  value : String,
) -> (String, @project.ProtocolRoleBinding) raise ProjectIngestError {
  let parts = split_row(value, "protocol_role", 4)
  let application_id = clean_value(parts[0].trim().to_owned())
  (
    application_id,
    @project.ProtocolRoleBinding::make(
      protocol_asset_id=clean_value(parts[1].trim().to_owned()),
      role=clean_value(parts[2].trim().to_owned()),
      device_id=clean_value(parts[3].trim().to_owned()),
    ),
  )
}

///|
fn parse_tasks_fields(
  fields : Array[(String, String)],
) -> Array[@project.TaskConfig] raise ProjectIngestError {
  let tasks : Array[@project.TaskConfig] = []
  for field in fields {
    let (key, value) = field
    if key == "task" {
      tasks.push(parse_task_row(value))
    }
  }
  tasks
}

///|
fn parse_task_row(
  value : String,
) -> @project.TaskConfig raise ProjectIngestError {
  let parts = split_row(value, "task", 6)
  make_task_config(
    id=clean_value(parts[0].trim().to_owned()),
    runtime_profile_id=clean_value(parts[1].trim().to_owned()),
    period_ns=parse_optional_int64(
      clean_value(parts[2].trim().to_owned()),
      "period_ns",
    ),
    priority=parse_text_int(clean_value(parts[3].trim().to_owned()), "priority"),
    deadline_ns=parse_optional_int64(
      clean_value(parts[4].trim().to_owned()),
      "deadline_ns",
    ),
    clock_domain=clean_value(parts[5].trim().to_owned()),
  )
}

///|
fn parse_assets_fields(
  fields : Array[(String, String)],
) -> Array[@project.ProjectAssetRef] raise ProjectIngestError {
  let assets : Array[@project.ProjectAssetRef] = []
  for field in fields {
    let (key, value) = field
    if key == "asset" {
      assets.push(parse_asset_row(value))
    }
  }
  assets
}

///|
fn parse_asset_row(
  value : String,
) -> @project.ProjectAssetRef raise ProjectIngestError {
  let parts = split_row(value, "asset", 5)
  make_project_asset_ref(
    id=clean_value(parts[0].trim().to_owned()),
    kind=parse_asset_kind(clean_value(parts[1].trim().to_owned()), "kind"),
    package_id=clean_value(parts[2].trim().to_owned()),
    symbol=clean_value(parts[3].trim().to_owned()),
    source_path=clean_value(parts[4].trim().to_owned()),
    provider_slot=optional_row_value(parts, 5),
  )
}

///|
fn parse_provider_slots_fields(
  fields : Array[(String, String)],
) -> Array[@project.ProviderSlot] raise ProjectIngestError {
  let slots : Array[@project.ProviderSlot] = []
  for field in fields {
    let (key, value) = field
    if key == "provider" {
      slots.push(parse_provider_slot_row(value))
    }
  }
  slots
}

///|
fn parse_provider_slot_row(
  value : String,
) -> @project.ProviderSlot raise ProjectIngestError {
  let parts = split_row(value, "provider", 4)
  @project.ProviderSlot::make(
    id=clean_value(parts[0].trim().to_owned()),
    provider_id=clean_value(parts[1].trim().to_owned()),
    package_id=clean_value(parts[2].trim().to_owned()),
    descriptor_path=clean_value(parts[3].trim().to_owned()),
    live_default_allowed=optional_bool_row_value(parts, 4),
  )
}

///|
fn parse_protocol_adapter_bindings_fields(
  fields : Array[(String, String)],
) -> Array[@project.ProtocolAdapterBinding] raise ProjectIngestError {
  let bindings : Array[@project.ProtocolAdapterBinding] = []
  for field in fields {
    let (key, value) = field
    if key == "protocol_adapter_binding" {
      bindings.push(parse_protocol_adapter_binding_row(value))
    }
  }
  bindings
}

///|
fn parse_protocol_adapter_binding_row(
  value : String,
) -> @project.ProtocolAdapterBinding raise ProjectIngestError {
  let parts = split_row(value, "protocol_adapter_binding", 8)
  @project.ProtocolAdapterBinding::make(
    id=clean_value(parts[0].trim().to_owned()),
    application_id=clean_value(parts[1].trim().to_owned()),
    protocol_asset_id=clean_value(parts[2].trim().to_owned()),
    provider_slot_id=clean_value(parts[3].trim().to_owned()),
    manifest_id=clean_value(parts[4].trim().to_owned()),
    provider_id=clean_value(parts[5].trim().to_owned()),
    source_adapter_id=clean_value(parts[6].trim().to_owned()),
    manifest_digest=clean_value(parts[7].trim().to_owned()),
  )
}

///|
fn parse_runtime_profiles_fields(
  fields : Array[(String, String)],
) -> Array[@project.RuntimeProfile] raise ProjectIngestError {
  let profiles : Array[@project.RuntimeProfile] = []
  for field in fields {
    let (key, value) = field
    if key == "runtime" {
      profiles.push(parse_runtime_profile_row(value))
    }
  }
  profiles
}

///|
fn parse_runtime_profile_row(
  value : String,
) -> @project.RuntimeProfile raise ProjectIngestError {
  let parts = split_row(value, "runtime", 4)
  @project.RuntimeProfile::make(
    id=clean_value(parts[0].trim().to_owned()),
    kind=parse_runtime_kind(clean_value(parts[1].trim().to_owned()), "kind"),
    lockwire_backend=clean_value(parts[2].trim().to_owned()),
    trace_route=clean_value(parts[3].trim().to_owned()),
    evidence_policy=optional_row_value(parts, 4).unwrap_or("offline"),
    live_io_required=optional_bool_row_value(parts, 5),
  )
}

///|
fn make_device_node(
  id~ : String,
  label~ : String,
  family~ : String,
  provider_slot~ : String,
  runtime_target~ : String,
  capabilities~ : @project.LinkCapabilityVector?,
  parent_id~ : String?,
) -> @project.DeviceNode {
  { id, label, family, provider_slot, runtime_target, capabilities, parent_id }
}

///|
fn parse_capabilities_json(
  json : Json,
) -> @project.LinkCapabilityVector? raise ProjectIngestError {
  match json {
    { "capabilities": capabilities, .. } =>
      Some(
        @project.LinkCapabilityVector::make(
          single_initiator=json_required_bool(capabilities, "single_initiator"),
          bounded_delay=json_required_bool(capabilities, "bounded_delay"),
          total_order_delivery=json_required_bool(
            capabilities, "total_order_delivery",
          ),
          partition_possible=json_required_bool(
            capabilities, "partition_possible",
          ),
          clock_sync=parse_clock_sync(
            json_required_string(capabilities, "clock_sync"),
            "clock_sync",
          ),
        ),
      )
    _ => None
  }
}

///|
fn parse_capabilities_row(
  parts : Array[StringView],
) -> @project.LinkCapabilityVector? raise ProjectIngestError {
  if parts.length() <= 6 {
    return None
  }
  if parts.length() < 11 {
    raise ProjectIngestError::InvalidField(
      "device.capabilities", "expected single_initiator,bounded_delay,total_order_delivery,partition_possible,clock_sync",
    )
  }
  Some(
    @project.LinkCapabilityVector::make(
      single_initiator=parse_strict_bool(parts[6], "single_initiator"),
      bounded_delay=parse_strict_bool(parts[7], "bounded_delay"),
      total_order_delivery=parse_strict_bool(parts[8], "total_order_delivery"),
      partition_possible=parse_strict_bool(parts[9], "partition_possible"),
      clock_sync=parse_clock_sync(
        clean_value(parts[10].trim().to_owned()),
        "clock_sync",
      ),
    ),
  )
}

///|
fn parse_clock_sync(
  value : String,
  field : String,
) -> @project.ClockSyncGuarantee raise ProjectIngestError {
  match normalized(value) {
    "none" | "no-sync" | "no_sync" => @project.NoSync
    "causal" | "hlc" => @project.Causal
    "windowed" | "sync-window" | "sync_window" => @project.Windowed
    "physical" | "physical-clock" | "physical_clock" => @project.Physical
    other => raise ProjectIngestError::InvalidField(field, other)
  }
}

///|
fn parse_strict_bool(
  value : StringView,
  field : String,
) -> Bool raise ProjectIngestError {
  match normalized(clean_value(value.trim().to_owned())) {
    "true" | "yes" | "1" => true
    "false" | "no" | "0" => false
    other => raise ProjectIngestError::InvalidField(field, other)
  }
}

///|
fn make_task_config(
  id~ : String,
  runtime_profile_id~ : String,
  period_ns~ : Int64?,
  priority~ : Int,
  deadline_ns~ : Int64?,
  clock_domain~ : String,
) -> @project.TaskConfig {
  match (period_ns, deadline_ns) {
    (Some(period), Some(deadline)) =>
      @project.TaskConfig::make(
        id~,
        runtime_profile_id~,
        period_ns=period,
        priority~,
        deadline_ns=deadline,
        clock_domain~,
      )
    (Some(period), None) =>
      @project.TaskConfig::make(
        id~,
        runtime_profile_id~,
        period_ns=period,
        priority~,
        clock_domain~,
      )
    (None, Some(deadline)) =>
      @project.TaskConfig::make(
        id~,
        runtime_profile_id~,
        priority~,
        deadline_ns=deadline,
        clock_domain~,
      )
    (None, None) =>
      @project.TaskConfig::make(
        id~,
        runtime_profile_id~,
        priority~,
        clock_domain~,
      )
  }
}

///|
fn make_project_asset_ref(
  id~ : String,
  kind~ : @project.ProjectAssetKind,
  package_id~ : String,
  symbol~ : String,
  source_path~ : String,
  provider_slot~ : String?,
) -> @project.ProjectAssetRef {
  match provider_slot {
    Some(value) =>
      @project.ProjectAssetRef::make(
        id~,
        kind~,
        package_id~,
        symbol~,
        source_path~,
        provider_slot=value,
      )
    None =>
      @project.ProjectAssetRef::make(
        id~,
        kind~,
        package_id~,
        symbol~,
        source_path~,
      )
  }
}

///|
fn append_duplicate_issues(
  project : @project.IsoProject,
  issues : Array[@project.ProjectLintIssue],
) -> Int {
  let mut count = 0
  count += append_duplicate_strings(
    project.device_tree.devices.map(fn(device) { device.id }),
    "duplicate-device-id",
    "device",
    issues,
  )
  count += append_duplicate_strings(
    project.applications.map(fn(app) { app.id }),
    "duplicate-application-id",
    "application",
    issues,
  )
  count += append_duplicate_strings(
    project.tasks.map(fn(task) { task.id }),
    "duplicate-task-id",
    "task",
    issues,
  )
  count += append_duplicate_strings(
    project.runtime_profiles.map(fn(profile) { profile.id }),
    "duplicate-runtime-profile-id",
    "runtime-profile",
    issues,
  )
  count += append_duplicate_strings(
    project.libraries.assets.map(fn(asset) { asset.id }),
    "duplicate-library-asset-id",
    "asset",
    issues,
  )
  count += append_duplicate_strings(
    project.libraries.provider_slots.map(fn(slot) { slot.id }),
    "duplicate-provider-slot-id",
    "provider-slot",
    issues,
  )
  count
}

///|
fn append_duplicate_strings(
  ids : Array[String],
  code : String,
  label : String,
  issues : Array[@project.ProjectLintIssue],
) -> Int {
  let mut count = 0
  for i in 0..<ids.length() {
    let id = ids[i]
    if id != "" {
      let mut seen = false
      for j in 0..<i {
        if ids[j] == id {
          seen = true
        }
      }
      if seen {
        count += 1
        issues.push({
          code,
          target: id,
          message: label + " id is duplicated: " + id,
        })
      }
    }
  }
  count
}

///|
fn parse_asset_kind(
  value : String,
  field : String,
) -> @project.ProjectAssetKind raise ProjectIngestError {
  match normalized(value) {
    "object-contract-set" | "object_contract_set" => ObjectContractSet
    "protocol-contract" | "protocol_contract" => ProtocolContract
    "fieldbus-profile" | "fieldbus_profile" => FieldbusProfile
    "provider-harness" | "provider_harness" => ProviderHarness
    "lockwire-backend" | "lockwire_backend" => LockwireBackend
    "reference-repository" | "reference_repository" => ReferenceRepository
    other => raise ProjectIngestError::InvalidField(field, other)
  }
}

///|
fn parse_runtime_kind(
  value : String,
  field : String,
) -> @project.RuntimeProfileKind raise ProjectIngestError {
  match normalized(value) {
    "sim-native" | "sim_native" => SimNative
    "sim-wasm" | "sim_wasm" => SimWasm
    "replay" => Replay
    "fault-campaign" | "fault_campaign" => FaultCampaign
    "real-linux" | "real_linux" => RealLinux
    "real-embedded" | "real_embedded" => RealEmbedded
    other => raise ProjectIngestError::InvalidField(field, other)
  }
}

///|
fn parse_key_value_lines(
  text : String,
) -> Array[(String, String)] raise ProjectIngestError {
  let fields : Array[(String, String)] = []
  for raw_line in text.split("\n") {
    let line = raw_line.trim().to_owned()
    if line == "" || line.has_prefix("#") || line == "---" {
      ()
    } else {
      fields.push(parse_key_value_line(line))
    }
  }
  fields
}

///|
fn parse_key_value_line(
  line : String,
) -> (String, String) raise ProjectIngestError {
  let separator = if line.contains(":") { ':' } else { '=' }
  let mut separator_index = -1
  for index, char in line {
    if separator_index < 0 && char == separator {
      separator_index = index
    }
  }
  guard separator_index > 0 && separator_index + 1 <= line.length() else {
    raise ProjectIngestError::ParseFailed("invalid line: " + line)
  }
  (
    normalized(line[:separator_index].trim().to_owned()),
    clean_value(line[separator_index + 1:].trim().to_owned()),
  )
}

///|
fn required_field(
  fields : Array[(String, String)],
  name : String,
) -> String raise ProjectIngestError {
  match optional_field(fields, name) {
    Some(value) => value
    None => raise ProjectIngestError::MissingField(name)
  }
}

///|
fn optional_field(fields : Array[(String, String)], name : String) -> String? {
  let mut found : String? = None
  for field in fields {
    let (key, value) = field
    if key == name {
      found = Some(value)
    }
  }
  found
}

///|
fn split_row(
  value : String,
  field : String,
  min_parts : Int,
) -> Array[StringView] raise ProjectIngestError {
  let parts = value.split(",").to_array()
  guard parts.length() >= min_parts else {
    raise ProjectIngestError::InvalidField(field, value)
  }
  parts
}

///|
fn parse_list(value : String) -> Array[String] {
  let out : Array[String] = []
  let clean = clean_value(value)
  if clean == "" {
    out
  } else {
    for part in clean.split("|") {
      let item = clean_value(part.trim().to_owned())
      if item != "" {
        out.push(item)
      }
    }
    out
  }
}

///|
fn optional_row_value(parts : Array[StringView], index : Int) -> String? {
  if parts.length() > index {
    let value = clean_value(parts[index].trim().to_owned())
    if value == "" {
      None
    } else {
      Some(value)
    }
  } else {
    None
  }
}

///|
fn optional_bool_row_value(parts : Array[StringView], index : Int) -> Bool {
  match optional_row_value(parts, index) {
    Some(value) => parse_bool(value)
    None => false
  }
}

///|
fn parse_optional_int64(
  value : String,
  field : String,
) -> Int64? raise ProjectIngestError {
  if value == "" || normalized(value) == "none" {
    None
  } else {
    Some(Int64::from_int(parse_text_int(value, field)))
  }
}

///|
fn parse_bool(value : String) -> Bool {
  match normalized(value) {
    "true" | "yes" | "1" => true
    _ => false
  }
}

///|
fn json_required_value(
  json : Json,
  field : String,
) -> Json raise ProjectIngestError {
  match (field, json) {
    ("device_tree", { "device_tree": value, .. }) => value
    ("libraries", { "libraries": value, .. }) => value
    _ => raise ProjectIngestError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise ProjectIngestError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise ProjectIngestError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise ProjectIngestError {
  match (field, json) {
    ("id", { "id": value, .. }) => Some(decode_json_string(value, field))
    ("protocol_asset_id", { "protocol_asset_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("application_id", { "application_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_slot_id", { "provider_slot_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("manifest_id", { "manifest_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_adapter_id", { "source_adapter_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("manifest_digest", { "manifest_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("role", { "role": value, .. }) => Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("root_id", { "root_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    ("family", { "family": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_slot", { "provider_slot": value, .. }) =>
      Some(decode_json_string(value, field))
    ("runtime_target", { "runtime_target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("parent_id", { "parent_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("device_id", { "device_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("runtime_profile_id", { "runtime_profile_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("clock_domain", { "clock_domain": value, .. }) =>
      Some(decode_json_string(value, field))
    ("kind", { "kind": value, .. }) => Some(decode_json_string(value, field))
    ("package_id", { "package_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("symbol", { "symbol": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_path", { "source_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_id", { "provider_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("descriptor_path", { "descriptor_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("lockwire_backend", { "lockwire_backend": value, .. }) =>
      Some(decode_json_string(value, field))
    ("trace_route", { "trace_route": value, .. }) =>
      Some(decode_json_string(value, field))
    ("evidence_policy", { "evidence_policy": value, .. }) =>
      Some(decode_json_string(value, field))
    ("clock_sync", { "clock_sync": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_string_array(
  json : Json,
  field : String,
) -> Array[String] raise ProjectIngestError {
  match (field, json) {
    ("task_ids", { "task_ids": Array(values), .. }) =>
      decode_json_string_array(values, field)
    ("object_set_assets", { "object_set_assets": Array(values), .. }) =>
      decode_json_string_array(values, field)
    ("protocol_session_assets", { "protocol_session_assets": Array(values), .. }
    ) => decode_json_string_array(values, field)
    ("library_assets", { "library_assets": Array(values), .. }) =>
      decode_json_string_array(values, field)
    _ => raise ProjectIngestError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise ProjectIngestError {
  match (field, json) {
    ("priority", { "priority": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_optional_int64(
  json : Json,
  field : String,
) -> Int64? raise ProjectIngestError {
  match (field, json) {
    ("period_ns", { "period_ns": value, .. }) =>
      Some(Int64::from_int(decode_json_int(value, field)))
    ("deadline_ns", { "deadline_ns": value, .. }) =>
      Some(Int64::from_int(decode_json_int(value, field)))
    _ => None
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ProjectIngestError {
  match (field, json) {
    ("live_default_allowed", { "live_default_allowed": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_io_required", { "live_io_required": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise ProjectIngestError {
  match (field, json) {
    ("single_initiator", { "single_initiator": value, .. }) =>
      decode_json_bool(value, field)
    ("bounded_delay", { "bounded_delay": value, .. }) =>
      decode_json_bool(value, field)
    ("total_order_delivery", { "total_order_delivery": value, .. }) =>
      decode_json_bool(value, field)
    ("partition_possible", { "partition_possible": value, .. }) =>
      decode_json_bool(value, field)
    _ => raise ProjectIngestError::MissingField(field)
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise ProjectIngestError {
  let out : Array[String] = []
  for value in values {
    out.push(decode_json_string(value, field))
  }
  out
}

///|
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise ProjectIngestError {
  @json.from_json(json) catch {
    _ => raise ProjectIngestError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(json : Json, field : String) -> Int raise ProjectIngestError {
  @json.from_json(json) catch {
    _ => raise ProjectIngestError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ProjectIngestError {
  @json.from_json(json) catch {
    _ => raise ProjectIngestError::InvalidField(field, json.stringify())
  }
}

///|
fn parse_text_int(
  value : String,
  field : String,
) -> Int raise ProjectIngestError {
  let body = clean_value(value)
  @string.parse_int(body[:]) catch {
    _ => raise ProjectIngestError::InvalidField(field, body)
  }
}

///|
fn clean_value(value : String) -> String {
  let trimmed = value[:].trim().to_owned()
  let without_comma = if trimmed.has_suffix(",") {
    trimmed[:trimmed.length() - 1].to_owned()
  } else {
    trimmed
  }
  if without_comma.length() >= 2 &&
    (
      (without_comma.has_prefix("\"") && without_comma.has_suffix("\"")) ||
      (without_comma.has_prefix("'") && without_comma.has_suffix("'"))
    ) {
    without_comma[1:without_comma.length() - 1].to_owned()
  } else {
    without_comma
  }
}

///|
fn normalized(value : String) -> String {
  clean_value(value).to_lower()
}
