///|
fn project_document_store_fixture() -> WorkbenchProjectDocumentStore {
  WorkbenchProjectDocumentStore::new(@project.iso_project_fixture())
}

///|
fn alternate_project_yaml(project_id? : String = "iso.imported.axis") -> String {
  "project: " +
  project_id +
  "\n" +
  (
    #|name: Imported axis project
    #|root_id: cell-0
    #|provider: sim-provider, lockwire-sim
    #|provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop
    #|protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, 1916893670832332974:4829
    #|asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
    #|device: axis-1, Imported axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, true, true, false, physical
    #|task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
    #|application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
    #|protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
    #|protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
  )
}

///|
test "initial project document is canonical lint-clean and defensive" {
  let store = project_document_store_fixture()
  let current = store.current()
  assert_eq(current.project_revision, 1)
  assert_eq(current.lint_status, "pass")
  assert_eq(current.summary.capability_vector_count, 2)
  assert_eq(current.summary.missing_capability_count, 0)
  assert_eq(current.summary.protocol_adapter_binding_count, 1)
  assert_eq(current.summary.valid_protocol_adapter_binding_count, 1)
  assert_eq(current.summary.protocol_adapter_binding_issue_count, 0)
  assert_true(current.summary.protocol_adapter_binding_digest.length() > 0)
  assert_true(current.passes_no_live_boundary())
  let project = store.project()
  project.tasks.clear()
  assert_eq(store.project().tasks.length(), 1)
  let reparsed = store.preview(current.document_text)
  assert_eq(reparsed.status, "preview-ready")
  assert_eq(reparsed.document_digest, current.document_digest)
  assert_true(reparsed.summary is Some(_))
}

///|
test "project preview and activation pin one composition generation and resolution" {
  let catalog = @protocol_monitor.default_workbench_protocol_adapter_manifest_bundle_catalog(
    workbench_composition_generation=7,
  )
  let store = WorkbenchProjectDocumentStore::new(
    @project.iso_project_fixture(),
    manifest_bundle_catalog=catalog,
  )
  let current = store.current()
  assert_eq(current.workbench_composition_generation, 7)
  let preview = store.preview(current.document_text)
  assert_eq(preview.status, "preview-ready")
  assert_eq(preview.workbench_composition_generation, 7)
  assert_eq(
    preview.manifest_bundle_catalog_digest,
    current.manifest_bundle_catalog_digest,
  )
  assert_eq(
    preview.manifest_bundle_resolution_digest,
    current.manifest_bundle_resolution_digest,
  )
  let activated = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=preview.preview_sequence,
      preview_digest=preview.document_digest,
    ),
  )
  assert_true(activated.response.activated)
  assert_eq(activated.response.current.workbench_composition_generation, 7)
  assert_eq(
    activated.response.current.manifest_bundle_catalog_digest,
    preview.manifest_bundle_catalog_digest,
  )
}

///|
test "preview rejects legacy missing binding and stale manifest digest" {
  let store = project_document_store_fixture()
  let current = store.current()
  let legacy_json = current.document_text.replace(
    old="\"protocol_adapter_bindings\"",
    new="\"legacy_protocol_adapter_bindings\"",
  )
  let legacy_json_result = store.preview(legacy_json)
  assert_eq(legacy_json_result.status, "parse-error")
  assert_eq(legacy_json_result.http_status, 400)
  let binding_line = "protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, 1916893670832332974:4829"
  let missing = store.preview(
    alternate_project_yaml().replace(old=binding_line, new=""),
  )
  assert_eq(missing.status, "lint-invalid")
  assert_true(
    missing.issues.any(issue => issue.code == "missing-protocol-adapter-binding"),
  )
  let stale = store.preview(
    alternate_project_yaml().replace(
      old="1916893670832332974:4829",
      new="stale-manifest-digest",
    ),
  )
  assert_eq(stale.status, "lint-invalid")
  assert_false(stale.activation_ready)
  assert_true(
    stale.issues.any(issue => {
      issue.code ==
      "protocol-adapter-manifest-bundle-registry-stale-project-adapter-manifest-digest"
    }),
  )
  let outcome = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=stale.preview_sequence,
      preview_digest=stale.document_digest,
    ),
  )
  assert_eq(outcome.response.status, "preview-invalid")
  assert_true(store.current() == current)
}

///|
test "preview accepts equivalent JSON and YAML with stable canonical digest" {
  let store = project_document_store_fixture()
  let yaml = store.preview(alternate_project_yaml())
  assert_eq(yaml.status, "preview-ready")
  assert_eq(yaml.preview_sequence, 1)
  assert_true(yaml.activation_ready)
  assert_true(yaml.passes_no_live_boundary())
  let json = store.preview(yaml.document_text)
  assert_eq(json.status, "preview-ready")
  assert_eq(json.preview_sequence, 2)
  assert_eq(json.source_format, "json")
  assert_eq(json.document_digest, yaml.document_digest)
  assert_eq(json.document_text, yaml.document_text)
}

///|
test "preview errors and lint failures never mutate current" {
  let store = project_document_store_fixture()
  let initial = store.current()
  let parse_error = store.preview("{")
  assert_eq(parse_error.status, "parse-error")
  assert_eq(parse_error.http_status, 400)
  assert_true(parse_error.passes_no_live_boundary())
  assert_true(store.current() == initial)
  let invalid = store.preview(
    alternate_project_yaml() +
    "\ndevice: cell-0, Duplicate, workcell, sim-provider, sim-wasm\n",
  )
  assert_eq(invalid.status, "lint-invalid")
  assert_eq(invalid.http_status, 422)
  assert_true(!invalid.activation_ready)
  assert_true(invalid.lint_issue_count > 0)
  assert_true(store.current() == initial)
  let request = @shared.WorkbenchProjectActivateRequest::make(
    preview_sequence=invalid.preview_sequence,
    preview_digest=invalid.document_digest,
  )
  let outcome = store.activate(request)
  assert_eq(outcome.response.status, "preview-invalid")
  assert_true(outcome.project is None)
  assert_true(store.current() == initial)
}

///|
test "object contract capability mismatch blocks preview activation" {
  let store = project_document_store_fixture()
  let initial = store.current()
  let text = alternate_project_yaml()
    .replace(
      old="device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical",
      new="device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, false, false, true, causal",
    )
    .replace(
      old="device: axis-1, Imported axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, true, true, false, physical",
      new="device: axis-1, Imported axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, false, false, true, causal",
    )
    .replace(
      old="task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim",
      new="task: fast-cycle, sim-wasm, 1000000, 5, , sim",
    )
  let candidate = store.preview(text)
  assert_eq(candidate.status, "lint-invalid")
  assert_eq(candidate.http_status, 422)
  assert_false(candidate.activation_ready)
  guard candidate.summary is Some(summary) else { abort("summary missing") }
  assert_eq(summary.unresolved_object_contract_registry_count, 0)
  assert_eq(summary.incompatible_object_contract_binding_count, 4)
  assert_true(
    candidate.issues.any(fn(issue) {
      issue.code == "object-bounded-timing-on-unbounded-link"
    }),
  )
  let outcome = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=candidate.preview_sequence,
      preview_digest=candidate.document_digest,
    ),
  )
  assert_eq(outcome.response.status, "preview-invalid")
  assert_eq(outcome.response.http_status, 422)
  assert_true(outcome.project is None)
  assert_true(store.current() == initial)
}

///|
test "protocol role capability mismatch blocks preview activation" {
  let store = project_document_store_fixture()
  let initial = store.current()
  let text = alternate_project_yaml()
    .replace(
      old="device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical",
      new="device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical\ndevice: edge-weak, Weak edge, protocol-peer, sim-provider, sim-wasm, cell-0, false, false, false, true, causal",
    )
    .replace(
      old="protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0",
      new="protocol_role: axis-control, cia402-enable-fault-reset, controller, edge-weak",
    )
  let candidate = store.preview(text)
  assert_eq(candidate.status, "lint-invalid")
  assert_eq(candidate.http_status, 422)
  assert_false(candidate.activation_ready)
  guard candidate.summary is Some(summary) else { abort("summary missing") }
  assert_eq(summary.incompatible_object_contract_binding_count, 0)
  assert_eq(summary.unresolved_protocol_session_count, 0)
  assert_eq(summary.incompatible_protocol_edge_count, 4)
  assert_true(
    candidate.issues.any(issue => {
      issue.code == "protocol-bounded-message-on-unbounded-sender" ||
      issue.code == "protocol-bounded-message-on-unbounded-receiver"
    }),
  )
  let outcome = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=candidate.preview_sequence,
      preview_digest=candidate.document_digest,
    ),
  )
  assert_eq(outcome.response.status, "preview-invalid")
  assert_eq(outcome.response.http_status, 422)
  assert_true(outcome.project is None)
  assert_true(store.current() == initial)
}

///|
test "preview enforces byte and issue capacities" {
  let store = project_document_store_fixture()
  let buf = StringBuilder::new()
  for _ in 0..<(workbench_project_document_byte_capacity() + 1) {
    buf.write_char('x')
  }
  let too_large = store.preview(buf.to_string())
  assert_eq(too_large.status, "too-large")
  assert_eq(too_large.http_status, 413)
  assert_true(too_large.passes_no_live_boundary())
  let preflight_rejected = store.reject_too_large(
    workbench_project_document_byte_capacity() + 99,
  )
  assert_eq(preflight_rejected.status, "too-large")
  assert_eq(
    preflight_rejected.input_byte_count,
    workbench_project_document_byte_capacity() + 99,
  )
  assert_eq(preflight_rejected.preview_sequence, 2)
  assert_true(store.current().passes_no_live_boundary())
  let mut invalid = alternate_project_yaml()
  for index in 0..<80 {
    invalid += "\ndevice: cell-0, Duplicate " +
      index.to_string() +
      ", workcell, sim-provider, sim-wasm"
  }
  let lint = store.preview(invalid)
  assert_eq(lint.status, "lint-invalid")
  assert_eq(
    lint.retained_issue_count,
    workbench_project_document_issue_capacity(),
  )
  assert_true(lint.dropped_issue_count > 0)
  assert_true(lint.passes_no_live_boundary())
}

///|
test "activation binds latest digest resets candidate and increments revision" {
  let store = project_document_store_fixture()
  let invalid_request = store.activate({
    preview_sequence: 0,
    preview_digest: "",
  })
  assert_eq(invalid_request.response.status, "validation-error")
  assert_eq(invalid_request.response.http_status, 422)
  assert_eq(invalid_request.response.issue_count, 2)
  let first = store.preview(alternate_project_yaml())
  let stale = store.preview(
    alternate_project_yaml(project_id="iso.imported.latest"),
  )
  let stale_outcome = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=first.preview_sequence,
      preview_digest=first.document_digest,
    ),
  )
  assert_eq(stale_outcome.response.status, "stale-preview")
  assert_false(stale_outcome.response.report_store_reset)
  assert_false(stale_outcome.response.artifact_bundle_store_reset)
  assert_eq(store.current().project_revision, 1)
  let blocked = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=stale.preview_sequence,
      preview_digest=stale.document_digest,
    ),
    blocker="runner session is active",
  )
  assert_eq(blocked.response.status, "runner-active")
  assert_eq(store.current().project_revision, 1)
  let activated = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=stale.preview_sequence,
      preview_digest=stale.document_digest,
    ),
  )
  assert_eq(activated.response.status, "activated")
  assert_eq(activated.response.http_status, 202)
  assert_eq(activated.response.current.project_revision, 2)
  assert_true(activated.response.report_store_reset)
  assert_true(activated.response.artifact_bundle_store_reset)
  assert_eq(
    activated.response.current.summary.project_id,
    "iso.imported.latest",
  )
  assert_true(activated.response.passes_no_live_boundary())
  guard activated.project is Some(project) else { abort("project missing") }
  project.tasks.clear()
  assert_eq(store.project().tasks.length(), 1)
  let replay = store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=stale.preview_sequence,
      preview_digest=stale.document_digest,
    ),
  )
  assert_eq(replay.response.status, "no-preview")
}
