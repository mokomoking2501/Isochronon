///|
fn exact_digest_argument(
  argument : String,
  prefix : String,
) -> String raise @production_admission.ProductionAdmissionError {
  let value = argument[prefix.length():].to_owned()
  if value.length() != 64 ||
    !value.all(char => {
      (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')
    }) {
    raise @production_admission.InvalidProductionAdmission(
      "CLI digest:" + prefix,
    )
  }
  value
}

///|
fn production_digest_arguments() -> (Array[String], Array[String]) raise @production_admission.ProductionAdmissionError {
  let claims : Array[String] = []
  let dispositions : Array[String] = []
  for index, argument in @env.args() {
    if index == 0 {
      continue
    }
    if argument.has_prefix("--claim=") {
      claims.push(exact_digest_argument(argument, "--claim="))
    } else if argument.has_prefix("--disposition=") {
      dispositions.push(exact_digest_argument(argument, "--disposition="))
    } else {
      raise @production_admission.InvalidProductionAdmission(
        "unknown CLI argument",
      )
    }
  }
  if claims.is_empty() {
    raise @production_admission.InvalidProductionAdmission(
      "at least one exact claim digest is required",
    )
  }
  (claims, dispositions)
}

///|
fn execute_ar7c() -> String raise @production_admission.ProductionAdmissionError {
  let (claims, dispositions) = production_digest_arguments()
  let now_ns = @os_native.native_utc_now_ns() catch {
    error =>
      raise @production_admission.InvalidProductionAdmission(
        "UTC clock: \{Repr(error)}",
      )
  }
  let session_id = "ar7c-" + now_ns.to_string()
  let target = @ar7v_lib.Ar7vTarget::fixed(
    session_id~,
    verifier_path=@contract.ar7v_verifier_path,
    verifier_sha256=@deployment.ar7v_verifier_sha256,
  ) catch {
    error =>
      raise @production_admission.InvalidProductionAdmission(
        "fixed target: \{Repr(error)}",
      )
  }
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error =>
      raise @production_admission.ArtifactGraphRejected(
        "CAS root: \{Repr(error)}",
      )
  }
  let storage = @storage.FileStorage::new(filesystem)
  let policy = @deployment.ar7v_production_assurance_policy() catch {
    error =>
      raise @production_admission.AssuranceGrantRejected(
        "policy: \{Repr(error)}",
      )
  }
  let trust = @deployment.ar7v_production_trust_bundle() catch {
    error =>
      raise @production_admission.ClaimGraphRejected("trust: \{Repr(error)}")
  }
  let effects = [
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
    @activation.MutateVolatileExternalState,
  ]
  let request = @production_admission.ProductionAdmissionRequest::new(
    runnable=target.runnable(),
    operation=@contract.ar7v_identity_scope_operation,
    environment=@contract.ar7v_target_identity,
    provider_operation_id=target.composition().operation_id(),
    backend_id=try! @model.backend_id("native.npcap"),
    effects~,
    claim_digests=claims,
    disposition_digests=dispositions,
    now_ns~,
  )
  let selection = @production_admission.ProductionRunSelectionSlot::new(
    resolved_backend_binding_digest=target.binding().digest().to_hex(),
    run_configuration_digest=target.run_configuration().digest().to_hex(),
    target_identity=@contract.ar7v_target_identity,
  )
  let permit = @activation.RunPermit::new(
    purpose=@isoassurance.ProductionRun,
    activated_pin=target.runnable().activated().pin(),
    runnable_digest=target.runnable().pin().digest_hex(),
    backend_id=request.backend_id(),
    subject=@activation.RunPermitSubject::provider_operation(
      request.provider_operation_id(),
    ),
    resolved_backend_binding_digest=selection.resolved_backend_binding_digest(),
    run_configuration_digest=selection.run_configuration_digest(),
    target_identity=selection.target_identity(),
    effects~,
    expires_at_ns=now_ns + 5_000_000_000L,
    nonce=session_id,
  ) catch {
    error =>
      raise @production_admission.ProductionPermitRejected(
        "construct: \{Repr(error)}",
      )
  }
  let result = @production_admission.admit_production_run(
    storage, policy, trust, request, selection, permit,
  )
  let app = @composition.default_workbench_application() catch {
    error =>
      raise @production_admission.InvalidProductionAdmission(
        "Workbench composition: \{Repr(error)}",
      )
  }
  let projection = app.observe_production_admission(result) catch {
    error =>
      raise @production_admission.InvalidProductionAdmission(
        "Workbench projection: \{Repr(error)}",
      )
  }
  @api.encode_production_admission_response(projection)
}

///|
fn main {
  println(
    execute_ar7c() catch {
      error => abort("AR7C production admission failed: \{Repr(error)}")
    },
  )
}
