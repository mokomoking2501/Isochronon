# The backend owns only the mount shell; the JS member owns the full UI.
GET {{base_url}}/
HTTP 200
[Asserts]
header "Content-Type" contains "text/html"
body contains "id=\"workbench-root\""
body contains "src=\"/frontend.js\""
body not contains "id=\"project-tree\""
body not contains "/workbench-contract.js"

GET {{base_url}}/frontend.js
Accept-Encoding: gzip
HTTP 200
[Asserts]
header "Content-Type" contains "text/javascript"
header "Content-Encoding" == "gzip"
header "Vary" contains "Accept-Encoding"
header "Cache-Control" == "no-cache"
body contains "IsoProjectWorkbenchApiContract"
body contains "IsoProjectWorkbenchApiRequests"
body contains "IsoProjectWorkbenchApiResponses"
body contains "projectActivate"
body contains "runnerStart"
body contains "liveAction"
body contains "commissioningReportGenerate"
body contains "offlineArtifactBundleGenerate"
body contains "workbench frontend document template is incomplete"
body contains "API_REQUESTS.projectActivate"
body contains "API_REQUESTS.runnerStart"
body contains "API_REQUESTS.liveAction"
body contains "API_REQUESTS.commissioningReportGenerate"
body contains "API_REQUESTS.offlineArtifactBundleGenerate"
body contains "apiFetch(\"commissioning-report-export\""
body contains "apiFetch(\"commissioning-artifact-verify\""
body contains "apiFetch(\"project-artifact-import\""
body contains "fetchResource(\"project-libraries\")"
body contains "library-asset-body"
body contains "fetchResource(\"project-run-plans\")"
body contains "run-plan-profile-body"
body contains "fetchResource(\"project-validation\")"
body contains "validation-binding-body"
body contains "fetchResource(\"project-capabilities\")"
body contains "capability-device-body"
body contains "fetchResource(\"project-contract-requirements\")"
body contains "contract-requirement-body"
body contains "fetchResource(\"project-protocol-sessions\")"
body contains "protocol-edge-body"
body contains "protocol-projection-body"
body contains "protocol-local-step-body"
body contains "fetchResource(\"runtime-protocols\")"
body contains "protocol-runtime-rule-body"
body contains "protocol-runtime-event-body"
body contains "protocol-runtime-role-body"
body contains "protocol-runtime-violation-body"
body contains "fetchResource(\"project-tree\")"
body contains "method: endpoint.http_method"
body contains "headers[\"Content-Type\"] = endpoint.request_media_type"
body contains "endpoint.status_codes.includes(response.status)"
body contains "typed response rejected"
body contains "decodeRunnerFrame"
body not contains "response.json()"
body not contains "JSON.parse(message.data)"
body not contains "/workbench-contract.js"
body not contains "/workbench.js"

GET {{base_url}}/workbench-contract.js
HTTP 404
[Asserts]
body contains "status=not-found"

GET {{base_url}}/api/workbench/contract
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.api-contract.v1"
jsonpath "$.endpoint_count" == 40
jsonpath "$.endpoints[0].id" == "workbench-plan"
jsonpath "$.endpoints[1].id" == "workbench-contract"
jsonpath "$.endpoints[5].id" == "project-preview"
jsonpath "$.endpoints[5].http_method" == "POST"
jsonpath "$.endpoints[5].request_media_type" == "text/plain; charset=utf-8"
jsonpath "$.endpoints[5].status_codes[2]" == 413
jsonpath "$.endpoints[6].id" == "project-artifact-import"
jsonpath "$.endpoints[6].http_method" == "POST"
jsonpath "$.endpoints[6].status_codes[2]" == 409
jsonpath "$.endpoints[6].status_codes[3]" == 413
jsonpath "$.endpoints[15].id" == "runtime-protocols"
jsonpath "$.endpoints[15].path" == "/api/runtime/protocols"
jsonpath "$.endpoints[22].id" == "commissioning-reports"
jsonpath "$.endpoints[23].id" == "commissioning-report-generate"
jsonpath "$.endpoints[23].status_codes[1]" == 201
jsonpath "$.endpoints[24].id" == "commissioning-report-export"
jsonpath "$.endpoints[24].status_codes[2]" == 404
jsonpath "$.endpoints[25].id" == "commissioning-artifacts"
jsonpath "$.endpoints[26].id" == "commissioning-artifact-generate"
jsonpath "$.endpoints[26].status_codes[1]" == 201
jsonpath "$.endpoints[27].id" == "commissioning-artifact-export"
jsonpath "$.endpoints[28].id" == "commissioning-artifact-verify"
jsonpath "$.endpoints[28].status_codes[3]" == 413
jsonpath "$.endpoints[33].id" == "project-libraries"
jsonpath "$.endpoints[33].http_method" == "GET"
jsonpath "$.endpoints[33].path" == "/api/project/libraries"
jsonpath "$.endpoints[34].id" == "project-run-plans"
jsonpath "$.endpoints[34].http_method" == "GET"
jsonpath "$.endpoints[34].path" == "/api/project/run-plans"
jsonpath "$.endpoints[35].id" == "project-validation"
jsonpath "$.endpoints[35].http_method" == "GET"
jsonpath "$.endpoints[35].path" == "/api/project/validation"
jsonpath "$.endpoints[36].id" == "project-capabilities"
jsonpath "$.endpoints[36].http_method" == "GET"
jsonpath "$.endpoints[36].path" == "/api/project/capabilities"
jsonpath "$.endpoints[37].id" == "project-contract-requirements"
jsonpath "$.endpoints[37].http_method" == "GET"
jsonpath "$.endpoints[37].path" == "/api/project/contract-requirements"
jsonpath "$.endpoints[38].id" == "project-protocol-sessions"
jsonpath "$.endpoints[38].http_method" == "GET"
jsonpath "$.endpoints[38].path" == "/api/project/protocol-sessions"
jsonpath "$.endpoints[39].id" == "workbench-live-route"
jsonpath "$.server_executes_live_io_now" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Runtime protocol plan is revision-bound and not executed before a runner.
GET {{base_url}}/api/runtime/protocols
HTTP 200
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.protocol-monitor.v5"
jsonpath "$.status" == "not-observed"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.static_plan_ready" == true
jsonpath "$.adapter_manifest_registry_status" == "valid"
jsonpath "$.adapter_manifest_registry_digest" != ""
jsonpath "$.manifest_bundle_status" == "valid"
jsonpath "$.workbench_composition_generation" == 1
jsonpath "$.manifest_bundle_catalog_digest" != ""
jsonpath "$.manifest_bundle_resolution_digest" != ""
jsonpath "$.adapter_manifest_count" == 1
jsonpath "$.valid_adapter_manifest_count" == 1
jsonpath "$.invalid_adapter_manifest_count" == 0
jsonpath "$.adapter_manifest_provider_count" == 1
jsonpath "$.adapter_manifest_issue_count" == 0
jsonpath "$.adapter_binding_digest" != ""
jsonpath "$.adapter_binding_count" == 1
jsonpath "$.valid_adapter_binding_count" == 1
jsonpath "$.invalid_adapter_binding_count" == 0
jsonpath "$.adapter_binding_issue_count" == 0
jsonpath "$.catalog_status" == "valid"
jsonpath "$.project_session_count" == 1
jsonpath "$.catalog_mapping_count" == 1
jsonpath "$.ready_mapping_count" == 1
jsonpath "$.invalid_mapping_count" == 0
jsonpath "$.catalog_mapping_rule_count" == 9
jsonpath "$.catalog_issue_count" == 0
jsonpath "$.mapping_id" == "axis-control-cia402-axis-authority"
jsonpath "$.manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.manifest_provider_id" == "mokomoking2501/fieldbus_core/cia402_scenario_loop"
jsonpath "$.manifest_digest" != ""
jsonpath "$.manifest_bundle_asset_id" == "cia402-deterministic-runtime-adapter-manifest"
jsonpath "$.manifest_source_package_id" == "mokomoking2501/fieldbus_core/cia402_scenario_loop"
jsonpath "$.manifest_source_symbol" == "cia402_protocol_runtime_adapter_manifest_asset"
jsonpath "$.project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.application_id" == "axis-control"
jsonpath "$.asset_id" == "cia402-enable-fault-reset"
jsonpath "$.protocol_id" == "AxisAuthority"
jsonpath "$.trace_source_id" == "cia402-deterministic-runner"
jsonpath "$.mapping_rule_count" == 9
jsonpath "$.expected_global_edge_count" == 4
jsonpath "$.monitor_count" == 2
jsonpath "$.adapter_manifests[0].schema" == "isoproject.protocol-runtime-adapter-manifest.v2"
jsonpath "$.adapter_manifests[0].version" == 2
jsonpath "$.adapter_manifests[0].manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.adapter_manifests[0].provider_id" == "mokomoking2501/fieldbus_core/cia402_scenario_loop"
jsonpath "$.adapter_manifests[0].status" == "valid"
jsonpath "$.adapter_manifests[0].mapping_count" == 1
jsonpath "$.adapter_manifests[0].mapping_rule_count" == 9
jsonpath "$.adapter_bindings[0].id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.adapter_bindings[0].provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.adapter_bindings[0].manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.adapter_bindings[0].manifest_provider_id" == "mokomoking2501/fieldbus_core/cia402_scenario_loop"
jsonpath "$.adapter_bindings[0].trace_source_id" == "cia402-deterministic-runner"
jsonpath "$.adapter_bindings[0].mapping_id" == "axis-control-cia402-axis-authority"
jsonpath "$.adapter_bindings[0].status" == "valid"
jsonpath "$.mapping_plans[0].status" == "ready"
jsonpath "$.mapping_plans[0].manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.mapping_plans[0].manifest_provider_id" == "mokomoking2501/fieldbus_core/cia402_scenario_loop"
jsonpath "$.mapping_plans[0].project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.mapping_plans[0].provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.mapping_plans[0].manifest_bundle_asset_id" == "cia402-deterministic-runtime-adapter-manifest"
jsonpath "$.mapping_plans[0].manifest_source_symbol" == "cia402_protocol_runtime_adapter_manifest_asset"
jsonpath "$.mapping_plans[0].workbench_composition_generation" == 1
jsonpath "$.mapping_plans[0].covered_global_edge_count" == 4
jsonpath "$.mapping_plans[0].source_session_prefix" == "cia402-project-1-session-"
jsonpath "$.session_epochs[0].project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.session_epochs[0].provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.mapping_rules[0].from_role" == "controller"
jsonpath "$.mapping_rules[0].from_device_id" == "cell-0"
jsonpath "$.mapping_rules[0].to_role" == "drive"
jsonpath "$.mapping_rules[0].to_device_id" == "axis-1"
jsonpath "$.session_epochs[0].status" == "not-observed"
jsonpath "$.session_epochs[0].manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.session_epochs[0].monitor_sequence" == 0
jsonpath "$.evaluation_performed" == false
jsonpath "$.protocol_executed" == false
jsonpath "$.trace_source_verified" == false
jsonpath "$.live_evidence_claim" == false

# Protocol Contract roles and message edges resolve through explicit catalogs.
GET {{base_url}}/api/project/protocol-sessions
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.protocol-sessions.v1"
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.declaration_checked" == true
jsonpath "$.assessment.session_binding_count" == 1
jsonpath "$.assessment.resolved_session_count" == 1
jsonpath "$.assessment.declared_role_count" == 2
jsonpath "$.assessment.resolved_role_count" == 2
jsonpath "$.assessment.message_edge_count" == 4
jsonpath "$.assessment.compatible_edge_count" == 4
jsonpath "$.assessment.incompatible_edge_count" == 0
jsonpath "$.assessment.projection_count" == 2
jsonpath "$.assessment.ready_projection_count" == 2
jsonpath "$.assessment.projected_step_count" == 8
jsonpath "$.assessment.monitor_ready_step_count" == 8
jsonpath "$.assessment.projections[0].role" == "drive"
jsonpath "$.assessment.projections[0].trace_node_id" == "axis-1"
jsonpath "$.assessment.projections[0].terminal_labels[0]" == "axis.lifecycle.fault"
jsonpath "$.assessment.local_steps[0].direction" == "send"
jsonpath "$.assessment.local_steps[0].peer_role" == "controller"
jsonpath "$.assessment.local_steps[0].peer_device_id" == "cell-0"
jsonpath "$.assessment.projection_generated" == true
jsonpath "$.assessment.monitor_executed" == false
jsonpath "$.assessment.trace_source_verified" == false
jsonpath "$.assessment.issue_count" == 0
jsonpath "$.assessment.protocol_source_verified" == false
jsonpath "$.assessment.object_source_verified" == false
jsonpath "$.assessment.provider_runtime_verified" == false
jsonpath "$.assessment.capability_verified" == false
jsonpath "$.assessment.protocol_executed" == false
jsonpath "$.assessment.server_opens_nic_now" == false
jsonpath "$.assessment.live_evidence_claim" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Active project validation preserves lint and binding inspection without I/O.
GET {{base_url}}/api/project/validation
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.project-validation.v1"
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.lint_status" == "pass"
jsonpath "$.model_lint_issue_count" == 0
jsonpath "$.inspection_issue_count" == 0
jsonpath "$.declaration_count" == 15
jsonpath "$.binding_count" == 13
jsonpath "$.resolved_binding_count" == 13
jsonpath "$.unresolved_binding_count" == 0
jsonpath "$.source_files_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.runtime_observation_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Declared capability vectors drive derived timing and partition obligations.
GET {{base_url}}/api/project/capabilities
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.capability-matrix.v1"
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.device_count" == 2
jsonpath "$.declared_capability_count" == 2
jsonpath "$.missing_capability_count" == 0
jsonpath "$.strong_e2_count" == 2
jsonpath "$.bounded_delay_count" == 2
jsonpath "$.partition_possible_count" == 0
jsonpath "$.physical_sync_count" == 2
jsonpath "$.hard_deadline_binding_count" == 1
jsonpath "$.issue_count" == 0
jsonpath "$.capability_observed" == false
jsonpath "$.capability_verified" == false
jsonpath "$.source_files_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Object Contract requirements resolve through the explicit declaration catalog.
GET {{base_url}}/api/project/contract-requirements
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.contract-requirements.v1"
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.declaration_checked" == true
jsonpath "$.assessment.object_set_binding_count" == 1
jsonpath "$.assessment.resolved_registry_count" == 1
jsonpath "$.assessment.unresolved_registry_count" == 0
jsonpath "$.assessment.requirement_count" == 4
jsonpath "$.assessment.bounded_requirement_count" == 4
jsonpath "$.assessment.physical_clock_requirement_count" == 0
jsonpath "$.assessment.compatible_requirement_count" == 4
jsonpath "$.assessment.incompatible_requirement_count" == 0
jsonpath "$.assessment.issue_count" == 0
jsonpath "$.assessment.registry_source_verified" == false
jsonpath "$.assessment.provider_runtime_verified" == false
jsonpath "$.assessment.capability_observed" == false
jsonpath "$.assessment.capability_verified" == false
jsonpath "$.assessment.server_opens_nic_now" == false
jsonpath "$.assessment.live_evidence_claim" == false
jsonpath "$.source_files_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# E3 run plan inspection is generated but never executed by this route.
GET {{base_url}}/api/project/run-plans
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.run-plans.v1"
jsonpath "$.status" == "warning"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.seed" == 901
jsonpath "$.plan_generated" == true
jsonpath "$.declaration_checked" == true
jsonpath "$.declaration_valid" == true
jsonpath "$.profile_count" == 2
jsonpath "$.task_binding_count" == 1
jsonpath "$.application_binding_count" == 1
jsonpath "$.provider_binding_count" == 1
jsonpath "$.object_contract_status" == "valid"
jsonpath "$.object_contract_binding_count" == 1
jsonpath "$.object_contract_requirement_count" == 4
jsonpath "$.compatible_object_contract_requirement_count" == 4
jsonpath "$.object_contract_issue_count" == 0
jsonpath "$.protocol_session_status" == "valid"
jsonpath "$.protocol_session_binding_count" == 1
jsonpath "$.protocol_session_role_count" == 2
jsonpath "$.protocol_session_edge_count" == 4
jsonpath "$.compatible_protocol_edge_count" == 4
jsonpath "$.incompatible_protocol_edge_count" == 0
jsonpath "$.protocol_projection_count" == 2
jsonpath "$.ready_protocol_projection_count" == 2
jsonpath "$.protocol_projected_step_count" == 8
jsonpath "$.protocol_monitor_ready_step_count" == 8
jsonpath "$.protocol_session_issue_count" == 0
jsonpath "$.artifact_count" == 9
jsonpath "$.offline_artifact_count" == 9
jsonpath "$.issue_count" == 1
jsonpath "$.runtime_executed" == false
jsonpath "$.provider_connected" == false
jsonpath "$.artifact_files_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Library registry inspection proves declaration consistency only.
GET {{base_url}}/api/project/libraries
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.library-registry.v3"
jsonpath "$.manifest_bundle_status" == "valid"
jsonpath "$.workbench_composition_generation" == 1
jsonpath "$.manifest_bundle_asset_count" == 1
jsonpath "$.selected_manifest_bundle_asset_count" == 1
jsonpath "$.manifest_bundle_selections[0].manifest_source_symbol" == "cia402_protocol_runtime_adapter_manifest_asset"
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 1
jsonpath "$.declaration_checked" == true
jsonpath "$.declaration_valid" == true
jsonpath "$.package_count" == 4
jsonpath "$.asset_count" == 5
jsonpath "$.provider_slot_count" == 3
jsonpath "$.protocol_adapter_binding_count" == 1
jsonpath "$.valid_protocol_adapter_binding_count" == 1
jsonpath "$.invalid_protocol_adapter_binding_count" == 0
jsonpath "$.protocol_adapter_bindings[0].id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.protocol_adapter_bindings[0].provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.protocol_adapter_bindings[0].status" == "valid"
jsonpath "$.application_usage_count" == 4
jsonpath "$.issue_count" == 0
jsonpath "$.workspace_package_verified" == false
jsonpath "$.symbol_link_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Offline artifact bundle state is revision-bound and initially empty.
GET {{base_url}}/api/commissioning/artifacts
HTTP 200
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.offline-artifacts.v2"
jsonpath "$.status" == "empty"
jsonpath "$.project_revision" == 1
jsonpath "$.bundle_sequence" == 0
jsonpath "$.integrity_verified" == false
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/commissioning/artifacts
Content-Type: application/json
```
{
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.offline-artifact-action.v2"
jsonpath "$.status" == "invalid-json"
jsonpath "$.resource.status" == "empty"

POST {{base_url}}/api/commissioning/artifacts
Content-Type: application/json
{
  "project_id": "",
  "project_revision": 0,
  "report_sequence": 0,
  "source_session_id": "",
  "report_digest": ""
}
HTTP 422
[Asserts]
jsonpath "$.status" == "validation-error"
jsonpath "$.issues" count == 5
jsonpath "$.resource.status" == "empty"

POST {{base_url}}/api/commissioning/artifacts
Content-Type: application/json
{
  "project_id": "iso.demo.axis",
  "project_revision": 1,
  "report_sequence": 1,
  "source_session_id": "missing-session",
  "report_digest": "missing-digest"
}
HTTP 404
[Asserts]
jsonpath "$.status" == "not-found"
jsonpath "$.resource.status" == "empty"

POST {{base_url}}/api/commissioning/artifacts/verify
Content-Type: application/json
```
{
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.offline-artifact-verify.v1"
jsonpath "$.status" == "invalid-json"
jsonpath "$.integrity_verified" == false

# Detached project import rejects malformed and unsupported bundles without a preview.
POST {{base_url}}/api/project/document/import-artifact
Content-Type: application/json
```
{
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.offline-artifact-import.v2"
jsonpath "$.status" == "invalid-json"
jsonpath "$.detached_integrity_verified" == false
jsonpath "$.preview" not exists
jsonpath "$.active_project_revision" == 1
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/import-artifact
Content-Type: application/json
{
  "schema": "unsupported.bundle.v1",
  "manifest": {
    "schema": "unsupported.manifest.v1",
    "project_id": "iso.detached",
    "project_revision": 7,
    "project_document_digest": "digest",
    "plan_id": "plan",
    "plan_seed": 1,
    "report_sequence": 1,
    "report_digest": "report",
    "source_session_id": "session",
    "bundle_sequence": 1,
    "member_count": 0,
    "payload_byte_count": 0,
    "bundle_integrity_digest": "bundle",
    "members": [],
    "commissioning_complete": false,
    "runtime_observation_verified": false,
    "trace_source_verified": false,
    "live_evidence_claim": false
  },
  "payload": {
    "project_document_text": "",
    "run_test_plan_text": "",
    "commissioning_report_export_text": ""
  },
  "server_executes_live_io_now": false,
  "server_opens_nic_now": false,
  "live_evidence_claim": false
}
HTTP 422
[Asserts]
jsonpath "$.status" == "unsupported-schema"
jsonpath "$.detached_integrity_verified" == false
jsonpath "$.source_project_id" == "iso.detached"
jsonpath "$.source_project_revision" == 7
jsonpath "$.preview" not exists
jsonpath "$.active_project_revision" == 1
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/commissioning/artifacts/export?project_revision=0&report_sequence=0&source_session_id=&bundle_integrity_digest=
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.offline-artifact-export-error.v1"
jsonpath "$.status" == "invalid-query"

GET {{base_url}}/api/commissioning/artifacts/export?project_revision=1&report_sequence=1&source_session_id=missing-session&bundle_integrity_digest=missing-digest
HTTP 404
[Asserts]
jsonpath "$.status" == "not-found"

# Initial active project is the state anchor for the rest of this file.
GET {{base_url}}/api/project/document
HTTP 200
[Captures]
project_text: jsonpath "$.document_text"
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.schema" == "isoproject.workbench.project-document.v3"
jsonpath "$.workbench_composition_generation" == 1
jsonpath "$.manifest_bundle_catalog_digest" != ""
jsonpath "$.manifest_bundle_resolution_digest" != ""
jsonpath "$.status" == "active"
jsonpath "$.project_revision" == 1
jsonpath "$.summary.project_id" == "iso.demo.axis"
jsonpath "$.summary.deterministic_runner_compatible" == true
jsonpath "$.summary.protocol_adapter_binding_count" == 1
jsonpath "$.summary.valid_protocol_adapter_binding_count" == 1
jsonpath "$.summary.protocol_adapter_binding_issue_count" == 0
jsonpath "$.summary.protocol_adapter_binding_digest" != ""
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/tree
HTTP 200
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.project-tree.v1"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.live_observed" == false

GET {{base_url}}/api/runtime
HTTP 200
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.runtime-resources.v1"
jsonpath "$.snapshot.sequence" == 0
jsonpath "$.snapshot.not_observed_count" == 1
jsonpath "$.runtime_observation_verified" == false
jsonpath "$.live_evidence_claim" == false

# Report collection is revision-bound and initially empty.
GET {{base_url}}/api/commissioning/reports
HTTP 200
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.commissioning-reports.v2"
jsonpath "$.status" == "empty"
jsonpath "$.project_revision" == 1
jsonpath "$.report_count" == 0
jsonpath "$.history_capacity" == 16
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/commissioning/reports
Content-Type: application/json
```
{
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.commissioning-report-action.v2"
jsonpath "$.status" == "invalid-json"
jsonpath "$.resource.report_count" == 0
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/commissioning/reports
Content-Type: application/json
{
  "project_id": "",
  "project_revision": 0,
  "source_session_id": ""
}
HTTP 422
[Asserts]
jsonpath "$.status" == "validation-error"
jsonpath "$.issues" count == 3
jsonpath "$.resource.report_count" == 0

# A real local runner session is active but has not reached a reportable terminal state.
POST {{base_url}}/api/runtime/runner/start
Content-Type: application/json
{
  "project_id": "iso.demo.axis",
  "project_revision": 1,
  "seed": 44,
  "variant": "nominal",
  "pace_ms": 1000
}
HTTP 202
[Captures]
report_session: jsonpath "$.resource.source_session_id"
[Asserts]
jsonpath "$.status" == "accepted"
jsonpath "$.resource.actual_runner_executed" == false

POST {{base_url}}/api/commissioning/reports
Content-Type: application/json
{
  "project_id": "iso.demo.axis",
  "project_revision": 1,
  "source_session_id": "{{report_session}}"
}
HTTP 422
[Asserts]
jsonpath "$.status" == "not-ready"
jsonpath "$.resource.report_count" == 0
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/runtime/runner/stop
HTTP 202
[Asserts]
jsonpath "$.status" == "stopped"
jsonpath "$.resource.project_protocol_status" == "not-observed"
jsonpath "$.resource.protocol_monitor_sequence" == 0
jsonpath "$.resource.protocol_adapter_binding_id" == ""
jsonpath "$.resource.protocol_provider_slot_id" == ""

GET {{base_url}}/api/runtime/protocols
HTTP 200
[Asserts]
jsonpath "$.status" == "not-observed"
jsonpath "$.monitor_sequence" == 0
jsonpath "$.catalog_status" == "valid"
jsonpath "$.adapter_manifest_registry_status" == "valid"
jsonpath "$.adapter_manifest_count" == 1
jsonpath "$.mapping_id" == "axis-control-cia402-axis-authority"
jsonpath "$.manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.session_epochs[0].status" == "not-observed"
jsonpath "$.session_epochs[0].monitor_sequence" == 0
jsonpath "$.evaluation_performed" == false

POST {{base_url}}/api/commissioning/reports
Content-Type: application/json
{
  "project_id": "iso.demo.axis",
  "project_revision": 1,
  "source_session_id": "wrong-session"
}
HTTP 409
[Asserts]
jsonpath "$.status" == "stale-context"
jsonpath "$.resource.report_count" == 0

GET {{base_url}}/api/commissioning/reports/export?project_revision=0&sequence=0&source_session_id=
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.commissioning-report-export-error.v1"
jsonpath "$.status" == "invalid-query"
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/commissioning/reports/export?project_revision=1&sequence=1&source_session_id=missing-session
HTTP 404
[Asserts]
jsonpath "$.status" == "not-found"
jsonpath "$.report_sequence" == 1
jsonpath "$.live_evidence_claim" == false

# Malformed JSON is a typed 400 and never executes live I/O.
POST {{base_url}}/api/provider/profinet/scan
Content-Type: application/json
```
{"adapter":
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.live-action.v1"
jsonpath "$.status" == "invalid-json"
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Shared project activation validation runs before project-store state checks.
POST {{base_url}}/api/project/document/activate
Content-Type: application/json
{
  "preview_sequence": 0,
  "preview_digest": ""
}
HTTP 422
[Asserts]
jsonpath "$.status" == "validation-error"
jsonpath "$.issue_count" == 2
jsonpath "$.current.project_revision" == 1
jsonpath "$.live_evidence_claim" == false

# The no-live gate is checked before interface shape and returns 403.
POST {{base_url}}/api/provider/profinet/scan
Content-Type: application/json
{
  "adapter": "windows-npcap",
  "interface_name": "",
  "confirm_interface_name": "",
  "allow_live": false,
  "artifact_dir": "_build/isoproject-workbench"
}
HTTP 403
[Asserts]
jsonpath "$.status" == "refused"
jsonpath "$.gate_status" == "no-live"
jsonpath "$.command_handoff_ready" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Armed but incomplete input is blocked as 422 without opening a NIC.
POST {{base_url}}/api/commissioning/live
Content-Type: application/json
{
  "adapter": "windows-npcap",
  "interface_name": "",
  "confirm_interface_name": "",
  "allow_live": true,
  "artifact_dir": "_build/isoproject-workbench"
}
HTTP 422
[Asserts]
jsonpath "$.status" == "blocked"
jsonpath "$.gate_status" == "blocked-missing-interface"
jsonpath "$.command_handoff_ready" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Shared live-action validation is part of the armed domain gate.
POST {{base_url}}/api/diagnostics/capture
Content-Type: application/json
{
  "adapter": "windows-npcap",
  "interface_name": "\\Device\\NPF_{E5C7_HURL}",
  "confirm_interface_name": "\\Device\\NPF_{E5C7_HURL}",
  "allow_live": true,
  "artifact_dir": ""
}
HTTP 422
[Asserts]
jsonpath "$.status" == "blocked"
jsonpath "$.gate_status" == "blocked-validation"
jsonpath "$.blocker" contains "artifact_dir"
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Exact confirmation yields a command handoff only; the server still does no I/O.
POST {{base_url}}/api/diagnostics/capture
Content-Type: application/json
{
  "adapter": "windows-npcap",
  "interface_name": "\\Device\\NPF_{E5C7_HURL}",
  "confirm_interface_name": "\\Device\\NPF_{E5C7_HURL}",
  "allow_live": true,
  "artifact_dir": "_build/isoproject-workbench"
}
HTTP 202
[Asserts]
jsonpath "$.status" == "handoff-ready"
jsonpath "$.command_handoff_ready" == true
jsonpath "$.route_may_open_nic_when_executed" == true
jsonpath "$.server_executes_live_io_now" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

# Preview distinguishes parse, lint, and bounded-body failures.
POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
{
```
HTTP 400
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.project-preview.v3"
jsonpath "$.workbench_composition_generation" == 1
jsonpath "$.manifest_bundle_catalog_digest" != ""
jsonpath "$.manifest_bundle_resolution_digest" != ""
jsonpath "$.status" == "parse-error"
jsonpath "$.activation_ready" == false
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
project: iso.hurl.invalid
name: Hurl invalid runtime project
root_id: cell-0
provider: sim-provider, lockwire-sim
provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop
protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, 1916893670832332974:4829
asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
device: cell-0, Hurl cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
device: axis-1, Hurl axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, true, true, false, physical
task: fast-cycle, missing-profile, 1000000, 5, 1000000, sim
application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
```
HTTP 422
[Asserts]
jsonpath "$.status" == "lint-invalid"
jsonpath "$.activation_ready" == false
jsonpath "$.issues[0].code" == "unknown-runtime-profile"
jsonpath "$.live_evidence_claim" == false

# Object Contract timing requirements participate in the activation lint gate.
POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
project: iso.hurl.contract-mismatch
name: Hurl Object Contract mismatch
root_id: cell-0
provider: sim-provider, lockwire-sim
provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop
protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, 1916893670832332974:4829
asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
device: cell-0, Hurl cell, workcell, sim-provider, sim-wasm, , true, false, false, true, causal
device: axis-1, Hurl axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, false, false, true, causal
task: fast-cycle, sim-wasm, 1000000, 5, , sim
application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
```
HTTP 422
[Captures]
contract_mismatch_sequence: jsonpath "$.preview_sequence"
contract_mismatch_digest: jsonpath "$.document_digest"
[Asserts]
jsonpath "$.status" == "lint-invalid"
jsonpath "$.activation_ready" == false
jsonpath "$.summary.unresolved_object_contract_registry_count" == 0
jsonpath "$.summary.incompatible_object_contract_binding_count" == 4
body contains "object-bounded-timing-on-unbounded-link"
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/activate
Content-Type: application/json
{
  "preview_sequence": {{contract_mismatch_sequence}},
  "preview_digest": "{{contract_mismatch_digest}}"
}
HTTP 422
[Asserts]
jsonpath "$.status" == "preview-invalid"
jsonpath "$.activated" == false
jsonpath "$.current.project_revision" == 1
jsonpath "$.live_evidence_claim" == false

# Protocol session role capabilities participate in the activation lint gate.
POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
project: iso.hurl.protocol-mismatch
name: Hurl Protocol Contract mismatch
root_id: cell-0
provider: sim-provider, lockwire-sim
provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop
protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, 1916893670832332974:4829
asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
device: cell-0, Hurl cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
device: axis-1, Hurl axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, true, true, false, physical
device: edge-weak, Weak edge, edge, sim-provider, sim-wasm, cell-0, false, false, false, true, causal
task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
protocol_role: axis-control, cia402-enable-fault-reset, controller, edge-weak
protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
```
HTTP 422
[Captures]
protocol_mismatch_sequence: jsonpath "$.preview_sequence"
protocol_mismatch_digest: jsonpath "$.document_digest"
[Asserts]
jsonpath "$.status" == "lint-invalid"
jsonpath "$.activation_ready" == false
jsonpath "$.summary.unresolved_protocol_session_count" == 0
jsonpath "$.summary.incompatible_protocol_edge_count" == 4
jsonpath "$.issues[0].code" == "protocol-bounded-message-on-unbounded-sender"
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/activate
Content-Type: application/json
{
  "preview_sequence": {{protocol_mismatch_sequence}},
  "preview_digest": "{{protocol_mismatch_digest}}"
}
HTTP 422
[Asserts]
jsonpath "$.status" == "preview-invalid"
jsonpath "$.activated" == false
jsonpath "$.current.project_revision" == 1
jsonpath "$.live_evidence_claim" == false

# Project adapter manifest digest participates in preview readiness.
POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
project: iso.hurl.stale-adapter-binding
name: Hurl stale adapter binding
root_id: cell-0
provider: sim-provider, lockwire-sim
provider: cia402-scenario-provider, mokomoking2501/fieldbus_core/cia402_scenario_loop
protocol_adapter_binding: axis-control-cia402-runtime-adapter, axis-control, cia402-enable-fault-reset, cia402-scenario-provider, cia402-deterministic-runtime-adapter, cia402-deterministic-runner, stale-manifest-digest
asset: lockwire-runtime-substrate, lockwire-backend, mokomoking2501/lockwire, BackendProfile, lockwire/Lockwire.mbt
asset: axis-object-contracts, object-contract-set, mokomoking2501/isocontract, axis_authority_contracts, isocontract/contract.mbt
asset: cia402-enable-fault-reset, protocol-contract, mokomoking2501/concord, axis_authority_protocol, concord/Concord.mbt
runtime: sim-wasm, sim-wasm, wasm-sim, trace.timeline, offline-only, false
device: cell-0, Hurl cell, workcell, sim-provider, sim-wasm, , true, true, true, false, physical
device: axis-1, Hurl axis, cia402-axis, sim-provider, sim-wasm, cell-0, true, true, true, false, physical
task: fast-cycle, sim-wasm, 1000000, 5, 1000000, sim
application: axis-control, Axis control, axis-1, fast-cycle, axis-object-contracts, cia402-enable-fault-reset, lockwire-runtime-substrate
protocol_role: axis-control, cia402-enable-fault-reset, controller, cell-0
protocol_role: axis-control, cia402-enable-fault-reset, drive, axis-1
```
HTTP 422
[Asserts]
jsonpath "$.status" == "lint-invalid"
jsonpath "$.activation_ready" == false
jsonpath "$.summary.protocol_adapter_binding_count" == 1
jsonpath "$.summary.invalid_protocol_adapter_binding_count" == 1
body contains "stale-project-adapter-manifest-digest"
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
Connection: close
file,oversized-project.txt;
HTTP 413
[Asserts]
jsonpath "$.status" == "too-large"
jsonpath "$.input_byte_count" == 65537
jsonpath "$.issues[0].code" == "document-too-large"
jsonpath "$.live_evidence_claim" == false

# A ready preview is captured and bound to activation by sequence plus digest.
POST {{base_url}}/api/project/document/preview
Content-Type: text/plain; charset=utf-8
```
{{project_text}}
```
HTTP 200
[Captures]
preview_sequence: jsonpath "$.preview_sequence"
preview_digest: jsonpath "$.document_digest"
[Asserts]
jsonpath "$.status" == "preview-ready"
jsonpath "$.base_project_revision" == 1
jsonpath "$.activation_ready" == true
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/activate
Content-Type: application/json
{
  "preview_sequence": {{preview_sequence}},
  "preview_digest": "wrong-digest"
}
HTTP 409
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.project-activation.v3"
jsonpath "$.status" == "stale-preview"
jsonpath "$.activated" == false
jsonpath "$.current.project_revision" == 1
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/project/document/activate
Content-Type: application/json
{
  "preview_sequence": {{preview_sequence}},
  "preview_digest": "{{preview_digest}}"
}
HTTP 202
[Asserts]
jsonpath "$.status" == "activated"
jsonpath "$.activated" == true
jsonpath "$.project_tree_reset" == true
jsonpath "$.runtime_store_reset" == true
jsonpath "$.contract_monitor_reset" == true
jsonpath "$.runner_store_reset" == true
jsonpath "$.report_store_reset" == true
jsonpath "$.artifact_bundle_store_reset" == true
jsonpath "$.current.project_revision" == 2
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/document
HTTP 200
[Asserts]
jsonpath "$.project_revision" == 2
jsonpath "$.summary.project_id" == "iso.demo.axis"

GET {{base_url}}/api/project/libraries
HTTP 200
[Asserts]
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.asset_count" == 5
jsonpath "$.provider_slot_count" == 3
jsonpath "$.protocol_adapter_binding_count" == 1
jsonpath "$.valid_protocol_adapter_binding_count" == 1
jsonpath "$.protocol_adapter_bindings[0].status" == "valid"
jsonpath "$.workspace_package_verified" == false
jsonpath "$.symbol_link_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/run-plans
HTTP 200
[Asserts]
jsonpath "$.status" == "warning"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.profile_count" == 2
jsonpath "$.object_contract_status" == "valid"
jsonpath "$.object_contract_binding_count" == 1
jsonpath "$.object_contract_requirement_count" == 4
jsonpath "$.object_contract_issue_count" == 0
jsonpath "$.artifact_count" == 9
jsonpath "$.runtime_executed" == false
jsonpath "$.provider_connected" == false
jsonpath "$.artifact_files_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/validation
HTTP 200
[Asserts]
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.declaration_count" == 15
jsonpath "$.binding_count" == 13
jsonpath "$.resolved_binding_count" == 13
jsonpath "$.issue_count" == 0
jsonpath "$.source_files_verified" == false
jsonpath "$.provider_runtime_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/capabilities
HTTP 200
[Asserts]
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.device_count" == 2
jsonpath "$.declared_capability_count" == 2
jsonpath "$.strong_e2_count" == 2
jsonpath "$.issue_count" == 0
jsonpath "$.capability_observed" == false
jsonpath "$.capability_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/contract-requirements
HTTP 200
[Asserts]
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.assessment.object_set_binding_count" == 1
jsonpath "$.assessment.resolved_registry_count" == 1
jsonpath "$.assessment.requirement_count" == 4
jsonpath "$.assessment.compatible_requirement_count" == 4
jsonpath "$.assessment.issue_count" == 0
jsonpath "$.assessment.capability_observed" == false
jsonpath "$.assessment.capability_verified" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/project/protocol-sessions
HTTP 200
[Asserts]
jsonpath "$.status" == "valid"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.assessment.session_binding_count" == 1
jsonpath "$.assessment.declared_role_count" == 2
jsonpath "$.assessment.message_edge_count" == 4
jsonpath "$.assessment.compatible_edge_count" == 4
jsonpath "$.assessment.projection_count" == 2
jsonpath "$.assessment.ready_projection_count" == 2
jsonpath "$.assessment.projected_step_count" == 8
jsonpath "$.assessment.monitor_ready_step_count" == 8
jsonpath "$.assessment.projection_generated" == true
jsonpath "$.assessment.monitor_executed" == false
jsonpath "$.assessment.trace_source_verified" == false
jsonpath "$.assessment.issue_count" == 0
jsonpath "$.assessment.capability_verified" == false
jsonpath "$.assessment.protocol_executed" == false
jsonpath "$.server_opens_nic_now" == false
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/runtime/protocols
HTTP 200
[Asserts]
jsonpath "$.status" == "not-observed"
jsonpath "$.project_id" == "iso.demo.axis"
jsonpath "$.project_revision" == 2
jsonpath "$.monitor_sequence" == 0
jsonpath "$.static_plan_ready" == true
jsonpath "$.adapter_manifest_registry_status" == "valid"
jsonpath "$.adapter_manifest_count" == 1
jsonpath "$.adapter_manifest_issue_count" == 0
jsonpath "$.catalog_status" == "valid"
jsonpath "$.catalog_mapping_count" == 1
jsonpath "$.ready_mapping_count" == 1
jsonpath "$.mapping_id" == "axis-control-cia402-axis-authority"
jsonpath "$.manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.mapping_plans[0].manifest_id" == "cia402-deterministic-runtime-adapter"
jsonpath "$.mapping_plans[0].project_binding_id" == "axis-control-cia402-runtime-adapter"
jsonpath "$.mapping_plans[0].provider_slot_id" == "cia402-scenario-provider"
jsonpath "$.mapping_plans[0].source_session_prefix" == "cia402-project-2-session-"
jsonpath "$.session_epochs[0].status" == "not-observed"
jsonpath "$.evaluation_performed" == false
jsonpath "$.trace_source_verified" == false

GET {{base_url}}/api/commissioning/reports
HTTP 200
[Asserts]
jsonpath "$.status" == "empty"
jsonpath "$.project_revision" == 2
jsonpath "$.report_count" == 0
jsonpath "$.live_evidence_claim" == false

GET {{base_url}}/api/commissioning/artifacts
HTTP 200
[Asserts]
jsonpath "$.status" == "empty"
jsonpath "$.project_revision" == 2
jsonpath "$.bundle_sequence" == 0
jsonpath "$.live_evidence_claim" == false

# Old stream and start revisions cannot cross the activation boundary.
GET {{base_url}}/api/runtime/runner/stream?after=0&revision=1
HTTP 409
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.runner-stream-error.v1"
jsonpath "$.status" == "project-revision-mismatch"
jsonpath "$.project_revision" == 2
jsonpath "$.live_evidence_claim" == false

POST {{base_url}}/api/runtime/runner/start
Content-Type: application/json
{
  "project_id": "iso.demo.axis",
  "project_revision": 1,
  "seed": 77,
  "variant": "nominal",
  "pace_ms": 20
}
HTTP 422
[Asserts]
jsonpath "$.schema" == "isoproject.workbench.runner-action.v2"
jsonpath "$.status" == "validation-error"
jsonpath "$.issues[0]" contains "project_revision"
jsonpath "$.resource.project_revision" == 2
jsonpath "$.live_evidence_claim" == false

# Legacy route remains a deliberate 403 refusal even after the shared migration.
POST {{base_url}}/api/workbench/live-route
HTTP 403
[Asserts]
body contains "status=refused"
body contains "server_route_may_open_nic_now=false"
body contains "live_evidence_claim=false"
