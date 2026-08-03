GET {{base_url}}/api/verification
HTTP 200
[Asserts]
jsonpath "$.schema" == "isochronon.workbench.verification-run.v3"
jsonpath "$.available" == true
jsonpath "$.session_id" == "ar7v-67621984000000"
jsonpath "$.authorization_status" == "accepted"
jsonpath "$.permit_digest" == "48ef8d13421a4dce09a3ba60d6670611cfbdcd7e4f175e1d10e6b14716c37de3"
jsonpath "$.runnable_digest" == "60058b150f509193285ae52084e544ddf377b769e9b0cca4e5dfef610488611a"
jsonpath "$.operation_id" == "inspect-bus-identity"
jsonpath "$.target_identity" == "windows-npcap.i226v-2"
jsonpath "$.terminal" == "completed"
jsonpath "$.failure_stage" not exists
jsonpath "$.failure_detail" not exists
jsonpath "$.bundle_digest" == "cfc37e9864e9a6403004fcac65a389ec7cb9858f1defc6523c224164f639c43a"
jsonpath "$.assessments" count == 2
jsonpath "$.assessments[0].assessment_digest" == "4c480a3c9dd6b056212047caa9e50bde770e80e9a30287ef52e3cdb082434166"
jsonpath "$.assessments[1].assessment_digest" == "ec4c280333187cdd623792858f885b8bb8ffd59b1676174c128995daec89891c"
jsonpath "$.claims" count == 2
jsonpath "$.claims[0].claim_digest" == "ad30865d7a90748f2faf09f1618185850186f1c06f3bb8b1e01017436a037b81"
jsonpath "$.claims[1].claim_digest" == "cd9b7fd72b474965cfa272374428bd9b4ecfd11a5599adb73c08df90a9203987"
jsonpath "$.evidence_artifacts" count == 4
jsonpath "$.evidence_artifacts[0].owner" == "lockwire.capture.pcapng"
jsonpath "$.evidence_artifacts[1].owner" == "lockwire.native.npcap.environment"
jsonpath "$.evidence_artifacts[2].owner" == "lockwire.trace"
jsonpath "$.evidence_artifacts[3].owner" == "mokomoking2501/MoonECAT/isochronon_provider"
jsonpath "$.interface_evidence.evidence_digest" == "e438265c1a25bf6e8ab2ca51de33444d02f774972e5a4173ece7e460cdb56068"
jsonpath "$.interface_evidence.target_identity" == "windows-npcap.i226v-2"
jsonpath "$.interface_evidence.interface_index" == 14
jsonpath "$.interface_evidence.current_mac" == "c8:ff:bf:03:53:af"
jsonpath "$.interface_evidence.permanent_mac" == "c8:ff:bf:03:53:af"
jsonpath "$.interface_evidence.link_up" == true
jsonpath "$.interface_evidence.transmit_speed_bps" == "100000000"
jsonpath "$.interface_evidence.receive_speed_bps" == "100000000"
jsonpath "$.capture_evidence.capture_digest" == "284a1578ed14abe8b2910fb4e7b54566ca82866690f6034600686ea0e91185d0"
jsonpath "$.capture_evidence.trace_digest" == "bb994d73a6a0a4a42eea2ac9716d5a16fa71ecac298161d7c87582164c8f1bc1"
jsonpath "$.capture_evidence.mapping_digest" == "c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f"
jsonpath "$.capture_evidence.packet_count" == 24
jsonpath "$.capture_evidence.trace_event_count" == 125
jsonpath "$.capture_evidence.mapped_io_event_count" == 36
jsonpath "$.capture_evidence.zero_loss" == true
jsonpath "$.capture_evidence.all_packets_consumed" == true
jsonpath "$.related_grants" count == 1
jsonpath "$.related_grants[0].grant_digest" == "ccb16c8119a2c9eec74a92421c56fc81ee1310bb44556f8b1e0c56c0624f4cab"
jsonpath "$.related_grants[0].policy_digest" == "7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4"
jsonpath "$.related_grants[0].claim_digests" count == 2
jsonpath "$.related_grants[0].issued_at_ns" == "1785788818270343500"
jsonpath "$.related_grants[0].expires_at_ns" == "1785788878270343500"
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
