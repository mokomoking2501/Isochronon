///|
pub(all) enum EtherCatSurfaceState {
  EtherCatConfigured
  EtherCatNotObserved
  EtherCatBlocked
  EtherCatActive
  EtherCatTerminal
  EtherCatFailed
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) enum EtherCatActionKind {
  EtherCatInspectBus
  EtherCatPreviewCommissioning
  EtherCatActivateCommissioning
  EtherCatStartRun
  EtherCatVerifyRun
  EtherCatStopRun
  EtherCatObservePdo
  EtherCatSubmitPdoOutput
  EtherCatReadSdo
  EtherCatWriteSdo
  EtherCatBrowseOd
  EtherCatRefreshDiagnostics
  EtherCatObserveDcTiming
  EtherCatStartCapture
  EtherCatStopCapture
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) enum EtherCatActionDisposition {
  EtherCatActionBlocked
  EtherCatActionAccepted
  EtherCatActionCompleted
  EtherCatActionFailed
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatTopologyDeviceView {
  device_node_id : String
  physical_position : Int
  configured_station_address : UInt
  profile_digest : String
  mapping_digest : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatBusTopologyView {
  state : EtherCatSurfaceState
  bus_id : String
  expected_topology_digest : String
  observed_topology_digest : String?
  devices : Array[EtherCatTopologyDeviceView]
} derive(Eq, Debug, ToJson, FromJson)

///|
/// Process-image offsets are absolute in the provider plan's combined image:
/// the output region starts at zero and the input region follows all outputs.
pub(all) struct EtherCatDeviceMappingView {
  device_node_id : String
  profile_digest : String
  mapping_digest : String
  input_byte_offset : Int
  input_byte_length : Int
  output_byte_offset : Int
  output_byte_length : Int
  pdo_mapping_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatProfileMappingView {
  state : EtherCatSurfaceState
  devices : Array[EtherCatDeviceMappingView]
  application_input_octets : Int
  application_output_octets : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatCommissioningView {
  state : EtherCatSurfaceState
  eni_digest : String
  project_revision_digest : String
  network_plan_digest : String
  pdo_download_mode : String
  change_requires_new_revision : Bool
  online_configuration_supported : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatRunControlView {
  state : EtherCatSurfaceState
  operation_id : String
  operation_revision : Int
  operation_digest : String
  result_schema_id : String
  effects : Array[String]
  selected_mode : String
  runnable_digest : String
  session_id : String?
  permit_digest : String?
  grant_digest : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatPdoProcessImageView {
  state : EtherCatSurfaceState
  input_octets : Int
  output_octets : Int
  datagram_count : Int
  expected_wkc : Int
  input_snapshot_digest : String?
  output_snapshot_digest : String?
  output_generation : Int?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatSdoOdView {
  state : EtherCatSurfaceState
  device_count : Int
  coe_device_count : Int
  complete_access_device_count : Int
  sdo_info_device_count : Int
  pending_request_count : Int
  retained_result_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatDiagnosticsView {
  state : EtherCatSurfaceState
  expected_wkc : Int
  observed_wkc : Int?
  wkc_mismatch_count : Int
  al_error_count : Int
  last_failure : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatDcTimingView {
  state : EtherCatSurfaceState
  mode : String
  cycle_time_ns : Int64
  cycle_deadline_ns : Int64
  reference_position : Int?
  lock_threshold_ns : UInt
  register_lock_observed : Bool
  wire_timing_verified : Bool
  clock_conversion_verified : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatCaptureEvidenceView {
  state : EtherCatSurfaceState
  trace_digest : String?
  capture_digest : String?
  evidence_bundle_digest : String?
  loss_count : Int
  verified_scopes : Array[String]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatActionView {
  action : EtherCatActionKind
  enabled : Bool
  required_effects : Array[String]
  blocked_reason : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatWorkbenchReadModel {
  schema : String
  provider_id : String
  project_revision_digest : String
  runnable_digest : String
  composition_digest : String
  network_plan_digest : String
  target_identity : String
  active_project_selected : Bool
  bus_topology : EtherCatBusTopologyView
  profile_mapping : EtherCatProfileMappingView
  commissioning : EtherCatCommissioningView
  run_control : EtherCatRunControlView
  pdo : EtherCatPdoProcessImageView
  sdo_od : EtherCatSdoOdView
  diagnostics : EtherCatDiagnosticsView
  dc_timing : EtherCatDcTimingView
  capture_evidence : EtherCatCaptureEvidenceView
  actions : Array[EtherCatActionView]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatActionRequest {
  schema : String
  request_id : String
  action : EtherCatActionKind
  expected_project_revision_digest : String
  expected_runnable_digest : String
  expected_operation_digest : String
  target_identity : String
  device_node_id : String?
  object_index : UInt?
  object_subindex : Int?
  input_digest : String?
  permit_digest : String?
  grant_digest : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatActionGateView {
  gate : String
  passed : Bool
  detail : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct EtherCatActionResponse {
  schema : String
  request_id : String
  action : EtherCatActionKind
  disposition : EtherCatActionDisposition
  executed : Bool
  session_id : String?
  artifact_digest : String?
  gates : Array[EtherCatActionGateView]
  detail : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn EtherCatWorkbenchReadModel::passes_boundary(
  self : EtherCatWorkbenchReadModel,
) -> Bool {
  self.schema == "isochronon.workbench.ethercat.v1" &&
  !self.provider_id.is_empty() &&
  valid_digest(self.project_revision_digest) &&
  valid_digest(self.runnable_digest) &&
  valid_digest(self.composition_digest) &&
  valid_digest(self.network_plan_digest) &&
  !self.target_identity.is_empty() &&
  !self.bus_topology.bus_id.is_empty() &&
  valid_digest(self.bus_topology.expected_topology_digest) &&
  ethercat_topology_state_pass(self.bus_topology) &&
  !self.bus_topology.devices.is_empty() &&
  ethercat_topology_devices_pass(self.bus_topology.devices) &&
  self.profile_mapping.state == EtherCatConfigured &&
  self.profile_mapping.devices.length() == self.bus_topology.devices.length() &&
  ethercat_mapping_devices_pass(self.profile_mapping.devices) &&
  self.profile_mapping.application_input_octets >= 0 &&
  self.profile_mapping.application_output_octets >= 0 &&
  ethercat_mapping_correlates(self.bus_topology.devices, self.profile_mapping) &&
  self.commissioning.state == EtherCatConfigured &&
  valid_digest(self.commissioning.eni_digest) &&
  self.commissioning.project_revision_digest == self.project_revision_digest &&
  self.commissioning.network_plan_digest == self.network_plan_digest &&
  !self.commissioning.pdo_download_mode.is_empty() &&
  self.commissioning.change_requires_new_revision &&
  !self.commissioning.online_configuration_supported &&
  !self.run_control.operation_id.is_empty() &&
  self.run_control.operation_revision > 0 &&
  valid_digest(self.run_control.operation_digest) &&
  !self.run_control.result_schema_id.is_empty() &&
  !self.run_control.effects.is_empty() &&
  !self.run_control.selected_mode.is_empty() &&
  self.run_control.runnable_digest == self.runnable_digest &&
  ethercat_run_state_pass(self.run_control) &&
  ethercat_observation_sections_pass(self) &&
  ethercat_actions_pass(self.actions) &&
  (
    self.active_project_selected ||
    (
      self.run_control.state != EtherCatActive &&
      self.actions.all(action => !action.enabled)
    )
  )
}

///|
fn ethercat_topology_state_pass(value : EtherCatBusTopologyView) -> Bool {
  match value.state {
    EtherCatConfigured | EtherCatNotObserved | EtherCatBlocked =>
      value.observed_topology_digest is None
    EtherCatActive | EtherCatTerminal =>
      value.observed_topology_digest.map(valid_digest).unwrap_or(false)
    EtherCatFailed =>
      value.observed_topology_digest.map(valid_digest).unwrap_or(true)
  }
}

///|
fn ethercat_run_state_pass(value : EtherCatRunControlView) -> Bool {
  let session_passes = value.session_id
    .map(id => !id.is_empty())
    .unwrap_or(false)
  let permit_passes = value.permit_digest.map(valid_digest).unwrap_or(false)
  let grant_passes = value.grant_digest.map(valid_digest).unwrap_or(false)
  match value.state {
    EtherCatConfigured | EtherCatNotObserved | EtherCatBlocked =>
      value.session_id is None &&
      value.permit_digest is None &&
      value.grant_digest is None
    EtherCatActive => session_passes && permit_passes && grant_passes
    EtherCatTerminal | EtherCatFailed =>
      session_passes &&
      (
        (value.permit_digest is None && value.grant_digest is None) ||
        (permit_passes && grant_passes)
      )
  }
}

///|
fn ethercat_topology_devices_pass(
  devices : Array[EtherCatTopologyDeviceView],
) -> Bool {
  for index, device in devices {
    if device.device_node_id.is_empty() ||
      device.physical_position != index ||
      device.configured_station_address == 0U ||
      !valid_digest(device.profile_digest) ||
      !valid_digest(device.mapping_digest) {
      return false
    }
  }
  devices.map(device => device.device_node_id).deduplicate().length() ==
  devices.length() &&
  devices
  .map(device => device.configured_station_address)
  .deduplicate()
  .length() ==
  devices.length()
}

///|
fn ethercat_mapping_devices_pass(
  devices : Array[EtherCatDeviceMappingView],
) -> Bool {
  devices.all(device => {
    !device.device_node_id.is_empty() &&
    valid_digest(device.profile_digest) &&
    valid_digest(device.mapping_digest) &&
    device.input_byte_offset >= 0 &&
    device.input_byte_length >= 0 &&
    device.output_byte_offset >= 0 &&
    device.output_byte_length >= 0 &&
    device.pdo_mapping_count >= 0
  })
}

///|
fn ethercat_mapping_correlates(
  topology : Array[EtherCatTopologyDeviceView],
  mapping : EtherCatProfileMappingView,
) -> Bool {
  for index, device in mapping.devices {
    let expected = topology[index]
    if device.device_node_id != expected.device_node_id ||
      device.profile_digest != expected.profile_digest ||
      device.mapping_digest != expected.mapping_digest ||
      !ethercat_slice_within_region(
        device.input_byte_offset,
        device.input_byte_length,
        mapping.application_output_octets,
        mapping.application_input_octets,
      ) ||
      !ethercat_slice_within_region(
        device.output_byte_offset,
        device.output_byte_length,
        0,
        mapping.application_output_octets,
      ) {
      return false
    }
  }
  for index, device in mapping.devices {
    for other_index = index + 1
        other_index < mapping.devices.length()
        other_index = other_index + 1 {
      let other = mapping.devices[other_index]
      if ethercat_slices_overlap(
          device.input_byte_offset,
          device.input_byte_length,
          other.input_byte_offset,
          other.input_byte_length,
        ) ||
        ethercat_slices_overlap(
          device.output_byte_offset,
          device.output_byte_length,
          other.output_byte_offset,
          other.output_byte_length,
        ) {
        return false
      }
    }
  }
  true
}

///|
fn ethercat_slice_within_region(
  offset : Int,
  length : Int,
  region_offset : Int,
  region_length : Int,
) -> Bool {
  offset >= region_offset &&
  length >= 0 &&
  offset - region_offset <= region_length &&
  length <= region_length - (offset - region_offset)
}

///|
fn ethercat_slices_overlap(
  left_offset : Int,
  left_length : Int,
  right_offset : Int,
  right_length : Int,
) -> Bool {
  left_length > 0 &&
  right_length > 0 &&
  left_offset < right_offset + right_length &&
  right_offset < left_offset + left_length
}

///|
fn ethercat_observation_sections_pass(
  value : EtherCatWorkbenchReadModel,
) -> Bool {
  value.pdo.input_octets >= 0 &&
  value.pdo.output_octets >= 0 &&
  value.pdo.datagram_count > 0 &&
  value.pdo.expected_wkc > 0 &&
  value.pdo.input_octets == value.profile_mapping.application_input_octets &&
  value.pdo.output_octets == value.profile_mapping.application_output_octets &&
  ethercat_pdo_state_pass(value.pdo) &&
  value.sdo_od.device_count == value.bus_topology.devices.length() &&
  value.sdo_od.coe_device_count >= 0 &&
  value.sdo_od.coe_device_count <= value.sdo_od.device_count &&
  value.sdo_od.complete_access_device_count >= 0 &&
  value.sdo_od.complete_access_device_count <= value.sdo_od.coe_device_count &&
  value.sdo_od.sdo_info_device_count >= 0 &&
  value.sdo_od.sdo_info_device_count <= value.sdo_od.coe_device_count &&
  value.sdo_od.pending_request_count >= 0 &&
  value.sdo_od.retained_result_count >= 0 &&
  ethercat_sdo_state_pass(value.sdo_od) &&
  value.diagnostics.expected_wkc == value.pdo.expected_wkc &&
  ethercat_diagnostics_state_pass(value.diagnostics) &&
  !value.dc_timing.mode.is_empty() &&
  value.dc_timing.cycle_time_ns > 0L &&
  value.dc_timing.cycle_deadline_ns > 0L &&
  value.dc_timing.reference_position
  .map(position => position >= 0)
  .unwrap_or(true) &&
  ethercat_dc_state_pass(value.dc_timing) &&
  value.capture_evidence.loss_count >= 0 &&
  ethercat_capture_state_pass(value.capture_evidence)
}

///|
fn ethercat_is_inactive_state(state : EtherCatSurfaceState) -> Bool {
  match state {
    EtherCatConfigured | EtherCatNotObserved | EtherCatBlocked => true
    EtherCatActive | EtherCatTerminal | EtherCatFailed => false
  }
}

///|
fn ethercat_pdo_state_pass(value : EtherCatPdoProcessImageView) -> Bool {
  let input_passes = value.input_snapshot_digest
    .map(valid_digest)
    .unwrap_or(false)
  let output_passes = value.output_snapshot_digest
    .map(valid_digest)
    .unwrap_or(false)
  let generation_passes = value.output_generation
    .map(value => value >= 0)
    .unwrap_or(false)
  if ethercat_is_inactive_state(value.state) {
    value.input_snapshot_digest is None &&
    value.output_snapshot_digest is None &&
    value.output_generation is None
  } else {
    match value.state {
      EtherCatActive | EtherCatTerminal =>
        input_passes && output_passes && generation_passes
      EtherCatFailed =>
        value.input_snapshot_digest.map(valid_digest).unwrap_or(true) &&
        value.output_snapshot_digest.map(valid_digest).unwrap_or(true) &&
        value.output_generation.map(value => value >= 0).unwrap_or(true)
      EtherCatConfigured | EtherCatNotObserved | EtherCatBlocked => false
    }
  }
}

///|
fn ethercat_sdo_state_pass(value : EtherCatSdoOdView) -> Bool {
  if ethercat_is_inactive_state(value.state) {
    value.pending_request_count == 0 && value.retained_result_count == 0
  } else {
    true
  }
}

///|
fn ethercat_diagnostics_state_pass(value : EtherCatDiagnosticsView) -> Bool {
  if ethercat_is_inactive_state(value.state) {
    value.observed_wkc is None &&
    value.wkc_mismatch_count == 0 &&
    value.al_error_count == 0 &&
    value.last_failure is None
  } else {
    value.observed_wkc.map(wkc => wkc >= 0).unwrap_or(true) &&
    value.wkc_mismatch_count >= 0 &&
    value.al_error_count >= 0 &&
    (match value.state {
      EtherCatFailed =>
        value.last_failure.map(failure => !failure.is_empty()).unwrap_or(false)
      _ =>
        value.last_failure.map(failure => !failure.is_empty()).unwrap_or(true)
    })
  }
}

///|
fn ethercat_dc_state_pass(value : EtherCatDcTimingView) -> Bool {
  if ethercat_is_inactive_state(value.state) {
    !value.register_lock_observed &&
    !value.wire_timing_verified &&
    !value.clock_conversion_verified
  } else {
    !value.clock_conversion_verified || value.wire_timing_verified
  }
}

///|
fn ethercat_capture_state_pass(value : EtherCatCaptureEvidenceView) -> Bool {
  let digests_pass = value.trace_digest.map(valid_digest).unwrap_or(true) &&
    value.capture_digest.map(valid_digest).unwrap_or(true) &&
    value.evidence_bundle_digest.map(valid_digest).unwrap_or(true)
  let scopes_pass = value.verified_scopes.all(scope => !scope.is_empty()) &&
    value.verified_scopes.copy().deduplicate().length() ==
    value.verified_scopes.length()
  if ethercat_is_inactive_state(value.state) {
    value.trace_digest is None &&
    value.capture_digest is None &&
    value.evidence_bundle_digest is None &&
    value.loss_count == 0 &&
    value.verified_scopes.is_empty()
  } else {
    digests_pass && scopes_pass
  }
}

///|
fn ethercat_actions_pass(actions : Array[EtherCatActionView]) -> Bool {
  let expected = ethercat_action_kinds()
  actions.length() == expected.length() &&
  expected.all(kind => actions.filter(item => item.action == kind).length() == 1) &&
  actions.all(item => {
    (
      (item.enabled && item.blocked_reason is None) ||
      (
        !item.enabled &&
        item.blocked_reason.map(reason => !reason.is_empty()).unwrap_or(false)
      )
    ) &&
    item.required_effects.copy().deduplicate().length() ==
    item.required_effects.length() &&
    item.required_effects.all(effect => !effect.is_empty())
  })
}

///|
pub fn EtherCatActionRequest::passes_boundary(
  self : EtherCatActionRequest,
) -> Bool {
  self.schema == "isochronon.workbench.ethercat-action.v1" &&
  ethercat_bounded_text(self.request_id, 256) &&
  valid_digest(self.expected_project_revision_digest) &&
  valid_digest(self.expected_runnable_digest) &&
  valid_digest(self.expected_operation_digest) &&
  ethercat_bounded_text(self.target_identity, 256) &&
  (
    (self.permit_digest is None && self.grant_digest is None) ||
    (
      self.permit_digest.map(valid_digest).unwrap_or(false) &&
      self.grant_digest.map(valid_digest).unwrap_or(false)
    )
  ) &&
  (
    self.action != EtherCatVerifyRun ||
    (self.permit_digest is None && self.grant_digest is None)
  ) &&
  ethercat_action_target_passes(self)
}

///|
fn ethercat_action_target_passes(request : EtherCatActionRequest) -> Bool {
  let no_device = request.device_node_id is None
  let no_object = request.object_index is None &&
    request.object_subindex is None
  let no_input = request.input_digest is None
  match request.action {
    EtherCatSubmitPdoOutput =>
      no_device &&
      no_object &&
      request.input_digest.map(valid_digest).unwrap_or(false)
    EtherCatReadSdo => ethercat_sdo_target_passes(request) && no_input
    EtherCatWriteSdo =>
      ethercat_sdo_target_passes(request) &&
      request.input_digest.map(valid_digest).unwrap_or(false)
    EtherCatBrowseOd =>
      request.device_node_id
      .map(id => ethercat_bounded_text(id, 256))
      .unwrap_or(false) &&
      no_object &&
      no_input
    _ => no_device && no_object && no_input
  }
}

///|
fn ethercat_sdo_target_passes(request : EtherCatActionRequest) -> Bool {
  request.device_node_id
  .map(id => ethercat_bounded_text(id, 256))
  .unwrap_or(false) &&
  request.object_index.map(index => index <= 0xffffU).unwrap_or(false) &&
  request.object_subindex
  .map(index => index >= 0 && index <= 0xff)
  .unwrap_or(false)
}

///|
pub fn EtherCatActionResponse::passes_boundary(
  self : EtherCatActionResponse,
) -> Bool {
  self.schema == "isochronon.workbench.ethercat-action-response.v1" &&
  ethercat_bounded_text(self.request_id, 256) &&
  ethercat_bounded_text(self.detail, 4_096) &&
  !self.gates.is_empty() &&
  self.gates.length() <= 32 &&
  self.gates.all(gate => {
    ethercat_bounded_text(gate.gate, 128) &&
    ethercat_bounded_text(gate.detail, 1_024)
  }) &&
  self.gates.map(gate => gate.gate).deduplicate().length() ==
  self.gates.length() &&
  (match self.disposition {
    EtherCatActionBlocked =>
      !self.executed &&
      self.session_id is None &&
      self.artifact_digest is None &&
      self.gates.any(gate => !gate.passed)
    EtherCatActionAccepted =>
      !self.executed &&
      self.session_id.map(id => ethercat_bounded_text(id, 256)).unwrap_or(false) &&
      self.artifact_digest is None &&
      self.gates.all(gate => gate.passed)
    EtherCatActionCompleted =>
      self.executed &&
      self.session_id.map(id => ethercat_bounded_text(id, 256)).unwrap_or(false) &&
      self.artifact_digest.map(valid_digest).unwrap_or(false) &&
      self.gates.all(gate => gate.passed)
    EtherCatActionFailed =>
      self.gates.any(gate => !gate.passed) &&
      (if self.executed {
        self.session_id
        .map(id => ethercat_bounded_text(id, 256))
        .unwrap_or(false) &&
        self.artifact_digest.map(valid_digest).unwrap_or(false)
      } else {
        self.session_id
        .map(id => ethercat_bounded_text(id, 256))
        .unwrap_or(true) &&
        self.artifact_digest is None
      })
  })
}

///|
fn ethercat_bounded_text(value : String, max_octets : Int) -> Bool {
  let octets = @utf8.encode(value).length()
  octets > 0 && octets <= max_octets
}

///|
pub fn encode_ethercat_response(value : EtherCatWorkbenchReadModel) -> String {
  ToJson::to_json(value).stringify()
}

///|
pub fn decode_ethercat_response(
  text : String,
) -> EtherCatWorkbenchReadModel raise WorkbenchApiError {
  let value : EtherCatWorkbenchReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("ethercat")
  }
  value
}

///|
pub fn encode_ethercat_action_request(value : EtherCatActionRequest) -> String {
  ToJson::to_json(value).stringify()
}

///|
pub fn decode_ethercat_action_request(
  text : String,
) -> EtherCatActionRequest raise WorkbenchApiError {
  let value : EtherCatActionRequest = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("ethercat-action")
  }
  value
}

///|
pub fn encode_ethercat_action_response(
  value : EtherCatActionResponse,
) -> String {
  ToJson::to_json(value).stringify()
}

///|
pub fn decode_ethercat_action_response(
  text : String,
) -> EtherCatActionResponse raise WorkbenchApiError {
  let value : EtherCatActionResponse = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("ethercat-action-response")
  }
  value
}

///|
fn ethercat_action_kinds() -> Array[EtherCatActionKind] {
  [
    EtherCatInspectBus,
    EtherCatPreviewCommissioning,
    EtherCatActivateCommissioning,
    EtherCatStartRun,
    EtherCatVerifyRun,
    EtherCatStopRun,
    EtherCatObservePdo,
    EtherCatSubmitPdoOutput,
    EtherCatReadSdo,
    EtherCatWriteSdo,
    EtherCatBrowseOd,
    EtherCatRefreshDiagnostics,
    EtherCatObserveDcTiming,
    EtherCatStartCapture,
    EtherCatStopCapture,
  ]
}
