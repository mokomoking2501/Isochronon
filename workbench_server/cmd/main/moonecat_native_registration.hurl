GET {{base_url}}/api/project
HTTP 200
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
jsonpath "$.actions[?(@.action == 'EtherCatVerifyRun')].enabled" == true
jsonpath "$.actions[?(@.action == 'EtherCatStartRun')].enabled" == false

GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.available" == false
jsonpath "$.authorization_status" == "not-observed"

POST {{base_url}}/api/ethercat/action
Content-Type: application/json
{"schema":"isochronon.workbench.ethercat-action.v1","request_id":"hurl-native-start-gate","action":"EtherCatStartRun","expected_project_revision_digest":"{{project_revision_digest}}","expected_runnable_digest":"{{runnable_digest}}","expected_operation_digest":"{{operation_digest}}","target_identity":"{{target_identity}}"}
HTTP 200
[Asserts]
jsonpath "$.disposition" == "EtherCatActionBlocked"
jsonpath "$.executed" == false

POST {{base_url}}/api/ethercat/action
Content-Type: application/json
{"schema":"isochronon.workbench.ethercat-action.v1","request_id":"hurl-native-forged-authority","action":"EtherCatVerifyRun","expected_project_revision_digest":"{{project_revision_digest}}","expected_runnable_digest":"{{runnable_digest}}","expected_operation_digest":"{{operation_digest}}","target_identity":"{{target_identity}}","permit_digest":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"}
HTTP 400
[Asserts]
jsonpath "$.code" == "invalid-request"

GET {{base_url}}/frontend.js
HTTP 200
[Asserts]
header "Content-Encoding" == "gzip"
header "Content-Type" startsWith "text/javascript"
