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
    #|provider: sim-provider, lockwire-sim, afate/lockwire, lockwire/sim, false
    #|asset: lockwire-runtime-substrate, lockwire-backend, afate/lockwire, BackendProfile, lockwire/Lockwire.mbt
    #|asset: axis-object-contracts, object-contract-set, afate/isocontract, axis_authority_contracts, isocontract/contract.mbt
    #|asset: cia402-enable-fault-reset, protocol-contract, afate/concord, axis_authority_protocol, concord/Concord.mbt
    #|runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
    #|device: cell-0, Imported cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
    #|task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
    #|application: axis-control, Axis control, cell-0, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
    #|protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
    #|protocol_role: axis-control, cia402-enable-fault-reset, drive, cell-0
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
