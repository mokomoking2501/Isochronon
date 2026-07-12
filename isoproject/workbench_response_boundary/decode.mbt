///|
/// Result of the endpoint-aware response gate used before browser state writes.
/// Canonical JSON is present only after typed decoding and owner predicates pass.
pub(all) struct WorkbenchTypedResponseDecode {
  schema : String
  endpoint_id : String
  http_status : Int
  accepted : Bool
  state_write_allowed : Bool
  canonical_json : String
  issues : Array[String]
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchTypedResponseDecode::to_json_text(
  self : WorkbenchTypedResponseDecode,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchTypedResponseDecode::passes_no_live_boundary(
  self : WorkbenchTypedResponseDecode,
) -> Bool {
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (if self.accepted {
    self.schema == "isoproject.workbench.typed-response-decode.v1" &&
    self.endpoint_id.length() > 0 &&
    self.http_status > 0 &&
    self.canonical_json.length() > 0 &&
    self.issues.is_empty()
  } else {
    !self.state_write_allowed &&
    self.canonical_json.is_empty() &&
    !self.issues.is_empty()
  })
}

///|
pub fn workbench_decode_state_response(
  endpoint_id : String,
  http_status : Int,
  text : String,
) -> WorkbenchTypedResponseDecode {
  guard @shared.workbench_api_endpoint_by_id(endpoint_id) is Some(endpoint) else {
    return rejected(endpoint_id, http_status, "unknown-endpoint")
  }
  if !endpoint.accepts_status(http_status) {
    return rejected(endpoint_id, http_status, "undeclared-http-status")
  }
  let json = @json.parse(text[:]) catch {
    _ => return rejected(endpoint_id, http_status, "invalid-json")
  }
  match endpoint {
    @shared.WorkbenchContract => {
      let value : @shared.WorkbenchApiContractManifest = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.Interfaces | @shared.InterfacesRefresh => {
      let value : @interfaces.WorkbenchInterfaceDiscoverySnapshot = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_open_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectDocument => {
      let value : @document.WorkbenchProjectDocumentResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectPreview => {
      let value : @document.WorkbenchProjectDocumentPreviewResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectArtifactImport => {
      let value : @artifact.WorkbenchOfflineArtifactBundleImportResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectActivate => {
      let value : @document.WorkbenchProjectActivationResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectTree => {
      let value : @view.WorkbenchProjectTreeResource = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectLibraries => {
      let value : @libraries.WorkbenchLibraryRegistryResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectRunPlans => {
      let value : @run_plans.WorkbenchRunPlanResource = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectValidation => {
      let value : @validation.WorkbenchProjectValidationResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectCapabilities => {
      let value : @capabilities.WorkbenchCapabilityMatrixResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectContractRequirements => {
      let value : @contract_requirements.WorkbenchContractRequirementResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProjectProtocolSessions => {
      let value : @protocol_sessions.WorkbenchProtocolSessionResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.Tasks => {
      let value : @view.WorkbenchTaskResource = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeResources =>
      decode_runtime_resources(endpoint_id, http_status, json)
    @shared.RuntimeSnapshot => {
      let value : @runtime.WorkbenchRuntimeSnapshot = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_evidence_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeDiagnostics => {
      let value : @runtime.WorkbenchRuntimeDiagnosticsResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_evidence_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeEvidence => {
      let value : @runtime.WorkbenchRuntimeEvidenceResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_evidence_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeContracts => {
      let value : @contract_monitor.WorkbenchContractMonitorResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeProtocols => {
      let value : @protocol_monitor.WorkbenchProtocolMonitorResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeRunner => {
      let value : @runner.WorkbenchRunnerResource = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeRunnerStart | @shared.RuntimeRunnerStop => {
      let value : @runner.WorkbenchRunnerActionResponse = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeRunnerStream =>
      decode_runner_stream(endpoint_id, http_status, json)
    @shared.RuntimeObservations => {
      let value : @runtime.WorkbenchRuntimeIngestResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_evidence_boundary(),
        value.to_json_text(),
      )
    }
    @shared.RuntimeContractObservations => {
      let value : @contract_monitor.WorkbenchContractMonitorIngestResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningReports => {
      let value : @report.WorkbenchCommissioningReportCollection = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningReportGenerate => {
      let value : @report.WorkbenchCommissioningReportActionResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningArtifactBundles => {
      let value : @artifact.WorkbenchOfflineArtifactBundleResource = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningArtifactBundleGenerate => {
      let value : @artifact.WorkbenchOfflineArtifactBundleActionResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningArtifactBundleVerify => {
      let value : @artifact.WorkbenchOfflineArtifactBundleVerifyResponse = @json.from_json(
        json,
      ) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.passes_no_live_boundary(),
        value.to_json_text(),
      )
    }
    @shared.ProfinetScan
    | @shared.MoonEcatScan
    | @shared.LiveCommissioning
    | @shared.DiagnosticsCapture => {
      let value : @view.WorkbenchLiveActionResponse = @json.from_json(json) catch {
        _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
      }
      finish(
        endpoint_id,
        http_status,
        value.schema == endpoint.response_schema() &&
        value.http_status == http_status &&
        value.path == endpoint.path() &&
        value.passes_no_execution_boundary(),
        value.to_json_text(),
      )
    }
    @shared.CommissioningReportExport =>
      decode_report_export_error(endpoint_id, http_status, json)
    @shared.CommissioningArtifactBundleExport =>
      decode_artifact_export_error(endpoint_id, http_status, json)
    @shared.WorkbenchPlan | @shared.WorkbenchLiveRoute =>
      rejected(endpoint_id, http_status, "non-json-media-owner")
  }
}

///|
fn decode_runtime_resources(
  endpoint_id : String,
  http_status : Int,
  json : Json,
) -> WorkbenchTypedResponseDecode {
  let value : @runtime.WorkbenchRuntimeResourceBundle = @json.from_json(json) catch {
    _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
  }
  finish(
    endpoint_id,
    http_status,
    value.schema == @shared.RuntimeResources.response_schema() &&
    value.snapshot.schema == @shared.RuntimeResources.response_schema(index=1) &&
    value.diagnostics.schema ==
    @shared.RuntimeResources.response_schema(index=2) &&
    value.evidence.schema == @shared.RuntimeResources.response_schema(index=3) &&
    value.passes_no_evidence_boundary(),
    value.to_json_text(),
  )
}

///|
fn decode_runner_stream(
  endpoint_id : String,
  http_status : Int,
  json : Json,
) -> WorkbenchTypedResponseDecode {
  if http_status != 101 {
    return rejected(endpoint_id, http_status, "stream-upgrade-error-not-state")
  }
  let event : @runner.WorkbenchRunnerEvent = @json.from_json(json) catch {
    _ => {
      let gap : @runner.WorkbenchRunnerGap = @json.from_json(json) catch {
        _ =>
          return rejected(
            endpoint_id, http_status, "typed-stream-decode-failed",
          )
      }
      return finish(
        endpoint_id,
        http_status,
        gap.schema == @shared.RuntimeRunnerStream.response_schema(index=1) &&
        gap.passes_no_live_boundary(),
        gap.to_json_text(),
      )
    }
  }
  finish(
    endpoint_id,
    http_status,
    event.schema == @shared.RuntimeRunnerStream.response_schema() &&
    event.passes_no_live_boundary(),
    event.to_json_text(),
  )
}

///|
fn decode_report_export_error(
  endpoint_id : String,
  http_status : Int,
  json : Json,
) -> WorkbenchTypedResponseDecode {
  if http_status == 200 {
    return rejected(endpoint_id, http_status, "attachment-media-owner")
  }
  let value : @report.WorkbenchCommissioningReportExportError = @json.from_json(
    json,
  ) catch {
    _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
  }
  finish_with_state_policy(
    endpoint_id,
    http_status,
    value.schema == @shared.CommissioningReportExport.response_schema(index=1) &&
    value.http_status == http_status &&
    value.passes_no_live_boundary(),
    false,
    value.to_json_text(),
  )
}

///|
fn decode_artifact_export_error(
  endpoint_id : String,
  http_status : Int,
  json : Json,
) -> WorkbenchTypedResponseDecode {
  if http_status == 200 {
    return rejected(endpoint_id, http_status, "attachment-media-owner")
  }
  let value : @artifact.WorkbenchOfflineArtifactBundleExportError = @json.from_json(
    json,
  ) catch {
    _ => return rejected(endpoint_id, http_status, "typed-decode-failed")
  }
  finish_with_state_policy(
    endpoint_id,
    http_status,
    value.schema ==
    @shared.CommissioningArtifactBundleExport.response_schema(index=1) &&
    value.http_status == http_status &&
    value.passes_no_live_boundary(),
    false,
    value.to_json_text(),
  )
}

///|
fn finish(
  endpoint_id : String,
  http_status : Int,
  valid : Bool,
  canonical_json : String,
) -> WorkbenchTypedResponseDecode {
  finish_with_state_policy(
    endpoint_id, http_status, valid, true, canonical_json,
  )
}

///|
fn finish_with_state_policy(
  endpoint_id : String,
  http_status : Int,
  valid : Bool,
  state_write_allowed : Bool,
  canonical_json : String,
) -> WorkbenchTypedResponseDecode {
  if !valid {
    return rejected(endpoint_id, http_status, "response-boundary-mismatch")
  }
  {
    schema: "isoproject.workbench.typed-response-decode.v1",
    endpoint_id,
    http_status,
    accepted: true,
    state_write_allowed,
    canonical_json,
    issues: [],
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn rejected(
  endpoint_id : String,
  http_status : Int,
  issue : String,
) -> WorkbenchTypedResponseDecode {
  {
    schema: "isoproject.workbench.typed-response-decode.v1",
    endpoint_id,
    http_status,
    accepted: false,
    state_write_allowed: false,
    canonical_json: "",
    issues: [issue],
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}
