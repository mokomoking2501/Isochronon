GET {{base_url}}/api/project
HTTP 200
[Captures]
initial_activated_digest: jsonpath "$.activated_digest"
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.project.v1"
jsonpath "$.revision" == "1"
jsonpath "$.assignments" count == 1
jsonpath "$.rejection_messages" count == 0

GET {{base_url}}/api/host
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.host.v2"
jsonpath "$.provider_count" == 2
jsonpath "$.backend_count" == 1
jsonpath "$.listener_bound" == true

GET {{base_url}}/api/run?cursor=1
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.run.v1"
jsonpath "$.state" == "RunIdle"

GET {{base_url}}/api/artifact
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.artifact.v2"
jsonpath "$.available" == false

GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.verification-run.v3"
jsonpath "$.available" == false
jsonpath "$.authorization_status" == "not-observed"
jsonpath "$.failure_stage" not exists
jsonpath "$.failure_detail" not exists
jsonpath "$.assessments" count == 0
jsonpath "$.claims" count == 0
jsonpath "$.evidence_artifacts" count == 0
jsonpath "$.interface_evidence" not exists
jsonpath "$.capture_evidence" not exists
jsonpath "$.related_grants" count == 0
jsonpath "$.stages" count == 0

GET {{base_url}}/api/production-admission
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.production-admission.v1"
jsonpath "$.available" == false
jsonpath "$.status" == "not-observed"
jsonpath "$.receipt_digest" not exists
jsonpath "$.grant_claim_digests" count == 0
jsonpath "$.grant" not exists
jsonpath "$.permit" not exists

POST {{base_url}}/api/production-admission
Content-Type: application/json
{}
HTTP 404
[Asserts]
jsonpath "$.code" == "not-found"

POST {{base_url}}/api/project/replace
Content-Type: application/json
file,replace-project-valid.json;
HTTP 200
[Captures]
activated_digest: jsonpath "$.activated_digest"
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.project.v1"
jsonpath "$.project_name" == "Workbench Multi Protocol Replacement"
jsonpath "$.revision" == "2"
variable "activated_digest" != "{{initial_activated_digest}}"
jsonpath "$.activation_state" == "ProjectActivated"
jsonpath "$.assignments" count == 1
jsonpath "$.rejection_messages" count == 0

POST {{base_url}}/api/project/replace
Content-Type: application/json
file,replace-project-valid.json;
HTTP 409
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.error.v1"
jsonpath "$.code" == "revision-conflict"

POST {{base_url}}/api/project/replace
Content-Type: application/json
{"schema":"isochronon.workbench.replace-project.v1","expected_revision":"2","preset_id":"selected","canonical_project_document":"{}"}
HTTP 422
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.error.v1"
jsonpath "$.code" == "project-rejected"

POST {{base_url}}/api/project/replace
Content-Type: application/json
{"schema":"wrong","expected_revision":"2","preset_id":"selected","canonical_project_document":"{}"}
HTTP 400
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.error.v1"
jsonpath "$.code" == "invalid-request"

GET {{base_url}}/api/project
HTTP 200
[Asserts]
jsonpath "$.project_name" == "Workbench Multi Protocol Replacement"
jsonpath "$.revision" == "2"
jsonpath "$.activated_digest" == "{{activated_digest}}"
jsonpath "$.assignments" count == 1
jsonpath "$.rejection_messages" count == 0

POST {{base_url}}/api/run/start
Content-Type: application/json
{"schema":"isochronon.workbench.start-run.v1","session_id":"hurl-selected-runner","expected_activated_digest":"{{activated_digest}}"}
HTTP 202
[Asserts]
jsonpath "$.state" == "RunActive"
jsonpath "$.assignment_count" == 1

POST {{base_url}}/api/run/start
Content-Type: application/json
{"schema":"isochronon.workbench.start-run.v1","session_id":"hurl-conflict","expected_activated_digest":"{{activated_digest}}"}
HTTP 409
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.error.v1"
jsonpath "$.code" == "session-conflict"

POST {{base_url}}/api/run/poll
Content-Type: application/json
{"schema":"isochronon.workbench.poll-run.v1","session_id":"hurl-selected-runner"}
HTTP 200
[Asserts]
jsonpath "$.state" == "RunActive"

POST {{base_url}}/api/run/poll
Content-Type: application/json
{"schema":"isochronon.workbench.poll-run.v1","session_id":"hurl-selected-runner"}
HTTP 200
[Asserts]
jsonpath "$.state" == "RunCompleted"
jsonpath "$.terminal_artifact_digest" exists
jsonpath "$.dropped_before_cursor" == 0

GET {{base_url}}/api/artifact
HTTP 200
[Asserts]
jsonpath "$.available" == true
jsonpath "$.complete" == true
jsonpath "$.terminal_kind" == "completed"
jsonpath "$.provider_contributions" count == 1
jsonpath "$.conformance_verdicts" count == 1
jsonpath "$.assurance.assessments" count == 0
jsonpath "$.assurance.claims" count == 0
jsonpath "$.assurance.grants" count == 0

POST {{base_url}}/api/run/start
Content-Type: application/json
{"schema":"isochronon.workbench.start-run.v1","session_id":"hurl-cancel","expected_activated_digest":"{{activated_digest}}"}
HTTP 202

POST {{base_url}}/api/run/cancel
Content-Type: application/json
{"schema":"isochronon.workbench.cancel-run.v1","session_id":"hurl-cancel","reason":"hurl-cancelled"}
HTTP 200
[Asserts]
jsonpath "$.state" == "RunCancelled"

GET {{base_url}}/api/artifact
HTTP 200
[Asserts]
jsonpath "$.available" == true
jsonpath "$.complete" == false
jsonpath "$.terminal_kind" == "cancelled"
jsonpath "$.provider_contributions" count == 1
jsonpath "$.assurance.assessments" count == 0
jsonpath "$.assurance.claims" count == 0
jsonpath "$.assurance.grants" count == 0

POST {{base_url}}/api/run/poll
Content-Type: application/json
{"schema":"wrong","session_id":"hurl-cancel"}
HTTP 400
[Asserts]
jsonpath "$.code" == "invalid-request"

GET {{base_url}}/api/endpoint-manifest
HTTP 404
[Asserts]
jsonpath "$.code" == "not-found"

GET {{base_url}}/frontend.js
HTTP 200
[Asserts]
header "Content-Encoding" == "gzip"
header "Content-Type" startsWith "text/javascript"
