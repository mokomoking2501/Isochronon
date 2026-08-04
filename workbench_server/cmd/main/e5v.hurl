GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.verification-run.v3"
jsonpath "$.available" == true
jsonpath "$.session_id" == "ar7v-12978000000000"
jsonpath "$.authorization_status" == "accepted"
jsonpath "$.permit_digest" == "911c855346b4e5370583b4bcb614bab0178fa8a17667e6bf1f4f5850fdb7f1b2"
jsonpath "$.runnable_digest" == "60058b150f509193285ae52084e544ddf377b769e9b0cca4e5dfef610488611a"
jsonpath "$.operation_id" == "inspect-bus-identity"
jsonpath "$.target_identity" == "windows-npcap.i226v-2"
jsonpath "$.terminal" == "completed"
jsonpath "$.failure_stage" not exists
jsonpath "$.failure_detail" not exists
jsonpath "$.bundle_digest" == "25924f480b886c319b9136a542d918a5a8a695041ec9959b46af7b0a791d0b61"
jsonpath "$.assessments" count == 2
jsonpath "$.assessments[0].assessment_digest" == "58d2677188aa99d6a8eb8c309f753fa978d4e7cea7a5edd2e5f4435e1fe3256b"
jsonpath "$.assessments[1].assessment_digest" == "d3949231505127b9afdaa90c03ae2e9e85ee06fb1141c38cf937bc34a216dd42"
jsonpath "$.claims" count == 2
jsonpath "$.claims[0].claim_digest" == "b93a8a9f195fa0c5cbd532ac92916f260605835cf2f643ec93f835a4a82deaaa"
jsonpath "$.claims[1].claim_digest" == "a306058a889c60f1d908de9098a0f69140d319cd058279bf50b36fb132350a3d"
jsonpath "$.evidence_artifacts" count == 4
jsonpath "$.evidence_artifacts[0].owner" == "lockwire.capture.pcapng"
jsonpath "$.evidence_artifacts[1].owner" == "lockwire.native.npcap.environment"
jsonpath "$.evidence_artifacts[2].owner" == "lockwire.trace"
jsonpath "$.evidence_artifacts[3].owner" == "mokomoking2501/MoonECAT/isochronon_provider"
jsonpath "$.interface_evidence.evidence_digest" == "e1aeae6399b2d2f5f10b81f5b8ccaf0319d1ce6eae565e7bcfe4bf0247be8d4c"
jsonpath "$.interface_evidence.target_identity" == "windows-npcap.i226v-2"
jsonpath "$.interface_evidence.interface_index" == 11
jsonpath "$.interface_evidence.current_mac" == "c8:ff:bf:03:53:af"
jsonpath "$.interface_evidence.permanent_mac" == "c8:ff:bf:03:53:af"
jsonpath "$.interface_evidence.link_up" == true
jsonpath "$.interface_evidence.transmit_speed_bps" == "100000000"
jsonpath "$.interface_evidence.receive_speed_bps" == "100000000"
jsonpath "$.capture_evidence.capture_digest" == "b5228e8d80185d24a9fae9a483f993a09a7b058700460b69465afc2fbb8b5967"
jsonpath "$.capture_evidence.trace_digest" == "26d08265eb23d1a17421038ee07fa431b4886d48a9f7b3005930cd799881adbd"
jsonpath "$.capture_evidence.mapping_digest" == "c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f"
jsonpath "$.capture_evidence.packet_count" == 24
jsonpath "$.capture_evidence.trace_event_count" == 125
jsonpath "$.capture_evidence.mapped_io_event_count" == 36
jsonpath "$.capture_evidence.zero_loss" == true
jsonpath "$.capture_evidence.all_packets_consumed" == true
jsonpath "$.related_grants" count == 1
jsonpath "$.related_grants[0].grant_digest" == "652184ff267fabef58ce49438b317561d2915c902afc9a89842a8575133824cc"
jsonpath "$.related_grants[0].policy_digest" == "7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4"
jsonpath "$.related_grants[0].claim_digests" count == 2
jsonpath "$.related_grants[0].issued_at_ns" == "1785817297887169100"
jsonpath "$.related_grants[0].expires_at_ns" == "1785817357887169100"
jsonpath "$.stages" count == 8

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

POST {{base_url}}/api/verification
Content-Type: application/json
{}
HTTP 404
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.error.v1"
jsonpath "$.code" == "not-found"

GET {{base_url}}/frontend.js
HTTP 200
[Asserts]
header "Content-Encoding" == "gzip"
header "Content-Type" startsWith "text/javascript"
