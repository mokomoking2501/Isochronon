GET {{base_url}}/api/project
HTTP 200
[Captures]
activated_digest: jsonpath "$.activated_digest"
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.project.v1"
jsonpath "$.project_id" == "moonecat-full-run"
jsonpath "$.revision" == "1"
jsonpath "$.assignments" count == 0

GET {{base_url}}/api/ethercat
HTTP 200
[Captures]
project_revision_digest: jsonpath "$.project_revision_digest"
runnable_digest: jsonpath "$.runnable_digest"
operation_digest: jsonpath "$.run_control.operation_digest"
target_identity: jsonpath "$.target_identity"
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.ethercat.v1"
jsonpath "$.active_project_selected" == true
jsonpath "$.run_control.operation_id" == "moonecat.run-cyclic"
jsonpath "$.run_control.selected_mode" == "native"
jsonpath "$.actions" count == 15
jsonpath "$.actions[?(@.action == 'EtherCatVerifyRun')].enabled" == true

GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.available" == false
jsonpath "$.authorization_status" == "not-observed"

POST {{base_url}}/api/ethercat/action
Content-Type: application/json
{"schema":"isochronon.workbench.ethercat-action.v1","request_id":"hurl-moonecat-verify","action":"EtherCatVerifyRun","expected_project_revision_digest":"{{project_revision_digest}}","expected_runnable_digest":"{{runnable_digest}}","expected_operation_digest":"{{operation_digest}}","target_identity":"{{target_identity}}"}
HTTP 200
[Captures]
verification_session_id: jsonpath "$.session_id"
verification_bundle_digest: jsonpath "$.artifact_digest"
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.ethercat-action-response.v1"
jsonpath "$.action" == "EtherCatVerifyRun"
jsonpath "$.disposition" == "EtherCatActionCompleted"
jsonpath "$.executed" == true
jsonpath "$.gates" count == 12
jsonpath "$.gates[0].passed" == true
jsonpath "$.gates[1].passed" == true
jsonpath "$.gates[2].passed" == true
jsonpath "$.gates[3].passed" == true
jsonpath "$.gates[4].passed" == true
jsonpath "$.gates[5].passed" == true
jsonpath "$.gates[6].passed" == true
jsonpath "$.gates[7].passed" == true
jsonpath "$.gates[8].passed" == true
jsonpath "$.gates[9].passed" == true
jsonpath "$.gates[10].passed" == true
jsonpath "$.gates[11].passed" == true

GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.verification-run.v3"
jsonpath "$.available" == true
jsonpath "$.session_id" == "{{verification_session_id}}"
jsonpath "$.authorization_status" == "accepted"
jsonpath "$.runnable_digest" == "{{runnable_digest}}"
jsonpath "$.operation_id" == "moonecat.run-cyclic"
jsonpath "$.target_identity" == "{{target_identity}}"
jsonpath "$.terminal" == "completed"
jsonpath "$.bundle_digest" == "{{verification_bundle_digest}}"
jsonpath "$.failure_stage" not exists
jsonpath "$.assessments" count == 9
jsonpath "$.assessments[?(@.status == 'incomplete')]" count == 9
jsonpath "$.claims" count == 0
jsonpath "$.evidence_artifacts[?(@.owner == 'mokomoking2501/MoonECAT/isochronon_provider')].owner" == "mokomoking2501/MoonECAT/isochronon_provider"
jsonpath "$.evidence_artifacts[?(@.owner == 'lockwire.trace')].owner" == "lockwire.trace"
jsonpath "$.stages" count == 8

POST {{base_url}}/api/ethercat/action
Content-Type: application/json
{"schema":"isochronon.workbench.ethercat-action.v1","request_id":"hurl-moonecat-verify","action":"EtherCatVerifyRun","expected_project_revision_digest":"{{project_revision_digest}}","expected_runnable_digest":"{{runnable_digest}}","expected_operation_digest":"{{operation_digest}}","target_identity":"{{target_identity}}"}
HTTP 200
[Asserts]
jsonpath "$.disposition" == "EtherCatActionBlocked"
jsonpath "$.executed" == false
jsonpath "$.gates[?(@.gate == 'request-replay')].passed" == false

POST {{base_url}}/api/ethercat/action
Content-Type: application/json
{"schema":"isochronon.workbench.ethercat-action.v1","request_id":"hurl-forged-authority","action":"EtherCatVerifyRun","expected_project_revision_digest":"{{project_revision_digest}}","expected_runnable_digest":"{{runnable_digest}}","expected_operation_digest":"{{operation_digest}}","target_identity":"{{target_identity}}","permit_digest":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","grant_digest":"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}
HTTP 400
[Asserts]
jsonpath "$.code" == "invalid-request"

POST {{base_url}}/api/run/start
Content-Type: application/json
{"schema":"isochronon.workbench.start-run.v1","session_id":"wrong-production-entry","expected_activated_digest":"{{activated_digest}}"}
HTTP 409
[Asserts]
jsonpath "$.code" == "invalid-state"

GET {{base_url}}/frontend.js
HTTP 200
[Asserts]
header "Content-Encoding" == "gzip"
header "Content-Type" startsWith "text/javascript"
