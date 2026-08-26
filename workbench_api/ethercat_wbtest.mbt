///|
fn ethercat_api_digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn ethercat_api_actions() -> Array[EtherCatActionView] {
  ethercat_action_kinds().map(action => {
    action,
    enabled: false,
    required_effects: match action {
      EtherCatSubmitPdoOutput | EtherCatStartRun | EtherCatVerifyRun =>
        ["drive-physical-output"]
      EtherCatActivateCommissioning | EtherCatWriteSdo =>
        ["mutate-volatile-external-state"]
      _ => ["transmit-external-data"]
    },
    blocked_reason: Some("missing active final MainDevice application session"),
  })
}

///|
fn ethercat_api_fixture() -> EtherCatWorkbenchReadModel {
  {
    schema: "isochronon.workbench.ethercat.v1",
    provider_id: "moonecat",
    project_revision_digest: ethercat_api_digest('a'),
    runnable_digest: ethercat_api_digest('b'),
    composition_digest: ethercat_api_digest('c'),
    network_plan_digest: ethercat_api_digest('d'),
    target_identity: "windows-npcap.i226v-2",
    active_project_selected: false,
    bus_topology: {
      state: EtherCatConfigured,
      bus_id: "ethercat-main",
      expected_topology_digest: ethercat_api_digest('e'),
      observed_topology_digest: None,
      devices: [
        {
          device_node_id: "drive/1",
          physical_position: 0,
          configured_station_address: 0x1001U,
          profile_digest: ethercat_api_digest('f'),
          mapping_digest: ethercat_api_digest('1'),
        },
      ],
    },
    profile_mapping: {
      state: EtherCatConfigured,
      devices: [
        {
          device_node_id: "drive/1",
          profile_digest: ethercat_api_digest('f'),
          mapping_digest: ethercat_api_digest('1'),
          input_byte_offset: 25,
          input_byte_length: 21,
          output_byte_offset: 0,
          output_byte_length: 25,
          pdo_mapping_count: 2,
        },
      ],
      application_input_octets: 21,
      application_output_octets: 25,
    },
    commissioning: {
      state: EtherCatConfigured,
      eni_digest: ethercat_api_digest('2'),
      project_revision_digest: ethercat_api_digest('a'),
      network_plan_digest: ethercat_api_digest('d'),
      pdo_download_mode: "assignment-and-configuration",
      change_requires_new_revision: true,
      online_configuration_supported: false,
    },
    run_control: {
      state: EtherCatBlocked,
      operation_id: "moonecat.run-cyclic",
      operation_revision: 4,
      operation_digest: ethercat_api_digest('3'),
      result_schema_id: "moonecat.run-cyclic-result.v4",
      effects: ["drive-physical-output", "transmit-external-data"],
      selected_mode: "native",
      runnable_digest: ethercat_api_digest('b'),
      session_id: None,
      permit_digest: None,
      grant_digest: None,
    },
    pdo: {
      state: EtherCatNotObserved,
      input_octets: 21,
      output_octets: 25,
      datagram_count: 2,
      expected_wkc: 2,
      input_snapshot_digest: None,
      output_snapshot_digest: None,
      output_generation: None,
    },
    sdo_od: {
      state: EtherCatNotObserved,
      device_count: 1,
      coe_device_count: 1,
      complete_access_device_count: 1,
      sdo_info_device_count: 1,
      pending_request_count: 0,
      retained_result_count: 0,
    },
    diagnostics: {
      state: EtherCatNotObserved,
      expected_wkc: 2,
      observed_wkc: None,
      wkc_mismatch_count: 0,
      al_error_count: 0,
      last_failure: None,
    },
    dc_timing: {
      state: EtherCatNotObserved,
      mode: "free-run",
      cycle_time_ns: 4_000_000L,
      cycle_deadline_ns: 2_000_000L,
      reference_position: None,
      lock_threshold_ns: 0U,
      register_lock_observed: false,
      wire_timing_verified: false,
      clock_conversion_verified: false,
    },
    capture_evidence: {
      state: EtherCatNotObserved,
      trace_digest: None,
      capture_digest: None,
      evidence_bundle_digest: None,
      loss_count: 0,
      verified_scopes: [],
    },
    actions: ethercat_api_actions(),
  }
}

///|
test "EtherCAT read model is strict canonical and keeps configured separate from observed" {
  let value = ethercat_api_fixture()
  assert_true(value.passes_boundary())
  let text = encode_ethercat_response(value)
  assert_eq(try! decode_ethercat_response(text), value)
  assert_false(value.pdo.state == EtherCatConfigured)
  let duplicate = ethercat_api_fixture()
  duplicate.actions[1] = duplicate.actions[0]
  assert_false(duplicate.passes_boundary())
  let mismatched_mapping = ethercat_api_fixture()
  mismatched_mapping.profile_mapping.devices[0] = {
    ..mismatched_mapping.profile_mapping.devices[0],
    mapping_digest: ethercat_api_digest('2'),
  }
  assert_false(mismatched_mapping.passes_boundary())
  let out_of_bounds_mapping = ethercat_api_fixture()
  out_of_bounds_mapping.profile_mapping.devices[0] = {
    ..out_of_bounds_mapping.profile_mapping.devices[0],
    input_byte_offset: 1,
  }
  assert_false(out_of_bounds_mapping.passes_boundary())
  let impossible_sdo_base = ethercat_api_fixture()
  let sdo_od = impossible_sdo_base.sdo_od
  let impossible_sdo_counts = {
    ..impossible_sdo_base,
    sdo_od: { ..sdo_od, complete_access_device_count: 2 },
  }
  assert_false(impossible_sdo_counts.passes_boundary())
  try ignore(decode_ethercat_response(text + " ")) catch {
    NonCanonicalJson => ()
    error => fail("unexpected non-canonical error: \{Repr(error)}")
  } noraise {
    _ => fail("expected non-canonical EtherCAT response rejection")
  }
}

///|
test "EtherCAT read model admits a future active provider projection without changing schema" {
  let base = ethercat_api_fixture()
  let actions = base.actions.map(item => {
    if item.action == EtherCatStopRun {
      { ..item, enabled: true, blocked_reason: None }
    } else {
      item
    }
  })
  let active = {
    ..base,
    provider_id: "alternate-ethercat-provider",
    active_project_selected: true,
    bus_topology: {
      ..base.bus_topology,
      state: EtherCatActive,
      observed_topology_digest: Some(ethercat_api_digest('5')),
    },
    run_control: {
      ..base.run_control,
      state: EtherCatActive,
      session_id: Some("ethercat-session-1"),
      permit_digest: Some(ethercat_api_digest('6')),
      grant_digest: Some(ethercat_api_digest('7')),
    },
    pdo: {
      ..base.pdo,
      state: EtherCatActive,
      input_snapshot_digest: Some(ethercat_api_digest('8')),
      output_snapshot_digest: Some(ethercat_api_digest('9')),
      output_generation: Some(1),
    },
    sdo_od: { ..base.sdo_od, state: EtherCatActive },
    diagnostics: {
      ..base.diagnostics,
      state: EtherCatActive,
      observed_wkc: Some(2),
    },
    dc_timing: { ..base.dc_timing, state: EtherCatActive },
    capture_evidence: { ..base.capture_evidence, state: EtherCatActive },
    actions,
  }
  assert_true(active.passes_boundary())
}

///|
test "EtherCAT action request owns action-specific target shape without raw bytes" {
  let read : EtherCatActionRequest = {
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id: "sdo-read-1",
    action: EtherCatReadSdo,
    expected_project_revision_digest: ethercat_api_digest('a'),
    expected_runnable_digest: ethercat_api_digest('b'),
    expected_operation_digest: ethercat_api_digest('3'),
    target_identity: "windows-npcap.i226v-2",
    device_node_id: Some("drive/1"),
    object_index: Some(0x6041U),
    object_subindex: Some(0),
    input_digest: None,
    permit_digest: None,
    grant_digest: None,
  }
  assert_true(read.passes_boundary())
  assert_eq(
    try! decode_ethercat_action_request(encode_ethercat_action_request(read)),
    read,
  )
  let invalid_write = { ..read, action: EtherCatWriteSdo }
  assert_false(invalid_write.passes_boundary())
  let torn_authority = { ..read, permit_digest: Some(ethercat_api_digest('5')) }
  assert_false(torn_authority.passes_boundary())
  let pdo = {
    ..read,
    request_id: "pdo-output-1",
    action: EtherCatSubmitPdoOutput,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    input_digest: Some(ethercat_api_digest('4')),
  }
  assert_true(pdo.passes_boundary())
  let verify = {
    ..read,
    request_id: "verify-run-1",
    action: EtherCatVerifyRun,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
  }
  assert_true(verify.passes_boundary())
  let forged_verification_authority = {
    ..verify,
    permit_digest: Some(ethercat_api_digest('6')),
    grant_digest: Some(ethercat_api_digest('7')),
  }
  assert_false(forged_verification_authority.passes_boundary())
  assert_false({ ..verify, request_id: "x".repeat(257) }.passes_boundary())
  assert_false(
    { ..verify, target_identity: "界".repeat(86) }.passes_boundary(),
  )
}

///|
test "EtherCAT blocked action response proves zero execution" {
  let response : EtherCatActionResponse = {
    schema: "isochronon.workbench.ethercat-action-response.v1",
    request_id: "run-1",
    action: EtherCatStartRun,
    disposition: EtherCatActionBlocked,
    executed: false,
    session_id: None,
    artifact_digest: None,
    gates: [
      { gate: "revision", passed: true, detail: "exact" },
      { gate: "permit", passed: false, detail: "not supplied" },
    ],
    detail: "full-run execution is not active",
  }
  assert_true(response.passes_boundary())
  assert_false({ ..response, detail: "x".repeat(4_097) }.passes_boundary())
  assert_false(
    { ..response, gates: Array::make(33, response.gates[0]) }.passes_boundary(),
  )
  assert_eq(
    try! decode_ethercat_action_response(
      encode_ethercat_action_response(response),
    ),
    response,
  )
}

///|
test "EtherCAT failed action preserves terminal evidence only after execution" {
  let failed_with_evidence : EtherCatActionResponse = {
    schema: "isochronon.workbench.ethercat-action-response.v1",
    request_id: "verification-result-mismatch",
    action: EtherCatVerifyRun,
    disposition: EtherCatActionFailed,
    executed: true,
    session_id: Some("terminal-verification-session"),
    artifact_digest: Some(ethercat_api_digest('8')),
    gates: [{ gate: "launch-result", passed: false, detail: "pin mismatch" }],
    detail: "terminal evidence was retained",
  }
  assert_true(failed_with_evidence.passes_boundary())
  assert_false(
    { ..failed_with_evidence, artifact_digest: None }.passes_boundary(),
  )
  assert_false(
    {
      ..failed_with_evidence,
      gates: [{ gate: "launch-result", passed: true, detail: "wrong" }],
    }.passes_boundary(),
  )
  let failed_before_execution = {
    ..failed_with_evidence,
    executed: false,
    session_id: None,
    artifact_digest: None,
  }
  assert_true(failed_before_execution.passes_boundary())
}
