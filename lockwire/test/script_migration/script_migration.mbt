///|
/// MoonBit migration ledger for the D77 evidence/checker scripts.
///
/// This package turns the "script is thin, test suite owns correctness"
/// boundary into an executable contract. It does not read PowerShell files,
/// inspect the filesystem, calculate SHA256, invoke TShark, or prove live I/O.

///|
pub(all) enum ScriptMigrationRole {
  Generator
  Checker
  Runner
} derive(Eq, Debug)

///|
pub(all) enum ScriptResidualKind {
  ExecuteCommand
  CollectArtifact
  ReadFile
  ComputeSha256
  ExtractExternalFact
  InvokeExternalTool
  PermissionGate
  WorkspaceDiscovery
  LiveIoGate
  CorrectnessOracle
} derive(Eq, Debug)

///|
pub(all) struct ScriptMigrationDescriptor {
  script_path : String
  role : ScriptMigrationRole
  moonbit_owner_package : String
  moonbit_oracle_count : Int
  residuals : Array[ScriptResidualKind]
  claims_live_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ScriptMigrationReport {
  descriptor_count : Int
  required_script_count : Int
  top_level_runner_count : Int
  missing_required_script_count : Int
  missing_top_level_runner_count : Int
  duplicate_script_count : Int
  missing_moonbit_owner_count : Int
  forbidden_script_oracle_count : Int
  empty_residual_count : Int
  live_evidence_claim_count : Int
  external_residual_count : Int
  replaces_script_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_external_tooling : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn d77_script_migration_report(
  descriptors : Array[ScriptMigrationDescriptor],
) -> ScriptMigrationReport {
  {
    descriptor_count: descriptors.length(),
    required_script_count: d77_required_script_paths().length(),
    top_level_runner_count: count_top_level_runners(descriptors),
    missing_required_script_count: count_missing_required_scripts(descriptors),
    missing_top_level_runner_count: count_missing_top_level_runners(descriptors),
    duplicate_script_count: count_duplicate_scripts(descriptors),
    missing_moonbit_owner_count: count_missing_moonbit_owners(descriptors),
    forbidden_script_oracle_count: count_forbidden_script_oracles(descriptors),
    empty_residual_count: count_empty_residuals(descriptors),
    live_evidence_claim_count: count_live_evidence_claims(descriptors),
    external_residual_count: count_external_residuals(descriptors),
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    live_io_evidence: false,
  }
}

///|
pub fn ScriptMigrationReport::passes(self : ScriptMigrationReport) -> Bool {
  self.descriptor_count == self.required_script_count &&
  self.required_script_count > 0 &&
  self.top_level_runner_count == d77_top_level_runner_paths().length() &&
  self.missing_required_script_count == 0 &&
  self.missing_top_level_runner_count == 0 &&
  self.duplicate_script_count == 0 &&
  self.missing_moonbit_owner_count == 0 &&
  self.forbidden_script_oracle_count == 0 &&
  self.empty_residual_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  self.external_residual_count > 0 &&
  !self.replaces_script_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_external_tooling &&
  !self.live_io_evidence
}

///|
pub fn d77_script_migration_descriptors() -> Array[ScriptMigrationDescriptor] {
  [
    runner("scripts/run-native.ps1", "lockwire/test/script_migration"),
    runner("scripts/run-linux.ps1", "lockwire/test/script_migration"),
    runner("scripts/run-stm32.ps1", "lockwire/test/script_migration"),
    runner(
      "scripts/provider-harness-run-plan.ps1", "fieldbus_core/provider_handoff_evidence",
    ),
    runner(
      "scripts/provider-harness-exec.ps1", "fieldbus_core/provider_handoff_evidence",
    ),
    checker(
      "scripts/check-provider-harness-handoff-manifest.ps1", "fieldbus_core/provider_handoff_evidence",
      3,
    ),
    generator(
      "scripts/provider-harness-handoff-manifest.ps1", "fieldbus_core/provider_handoff_evidence",
    ),
    checker(
      "scripts/check-multitarget-link-evidence-handoff-suite.ps1", "lockwire/test/multitarget_suite",
      3,
    ),
    generator(
      "scripts/multitarget-link-evidence-handoff-suite.ps1", "lockwire/test/multitarget_suite",
    ),
    checker(
      "scripts/check-link-readiness-handoff-target-plan.ps1", "lockwire/test/target_handoff",
      3,
    ),
    generator(
      "scripts/link-readiness-handoff-target-plan.ps1", "lockwire/test/target_handoff",
    ),
    checker(
      "scripts/check-native-live-evidence-plan.ps1", "lockwire/test/live_plan", 2,
    ),
    generator(
      "scripts/native-live-evidence-plan.ps1", "lockwire/test/live_plan",
    ),
    checker(
      "scripts/check-threadx-board-evidence-summary.ps1", "lockwire/test/threadx_board",
      1,
    ),
    generator(
      "scripts/threadx-board-evidence-summary-template.ps1", "lockwire/test/threadx_board",
    ),
    checker(
      "scripts/check-threadx-board-evidence-handoff-plan.ps1", "lockwire/test/threadx_handoff",
      3,
    ),
    generator(
      "scripts/threadx-board-evidence-handoff-plan.ps1", "lockwire/test/threadx_handoff",
    ),
    checker(
      "scripts/check-native-preflight-manifest.ps1", "lockwire/test/native_preflight",
      5,
    ),
    runner(
      "scripts/native-live-preflight.ps1", "lockwire/test/native_preflight",
    ),
    runner("scripts/native-readiness-gate.ps1", "lockwire/test/readiness_gate"),
    runner("scripts/m5-native-wasm-diff.ps1", "lockwire/test/native_wasm_diff"),
    checker("scripts/check-native-pcap-artifact.ps1", "lockwire/test/pcap", 1),
    checker("scripts/check-native-pcap-tshark.ps1", "lockwire/test/tshark", 1),
    checker(
      "scripts/check-native-stub-catalog.ps1", "lockwire/test/native_stub_catalog",
      8,
    ),
    checker(
      "scripts/check-package-boundaries.ps1", "lockwire/test/package_boundary", 1,
    ),
    checker(
      "scripts/check-native-live-evidence-bundle.ps1", "lockwire/test/bundle", 3,
    ),
    generator("scripts/native-live-evidence-bundle.ps1", "lockwire/test/bundle"),
    runner(
      "scripts/run-native-live-evidence-bundle.ps1", "lockwire/test/guarded",
    ),
    checker(
      "scripts/check-native-live-evidence-guarded-run.ps1", "lockwire/test/guarded",
      2,
    ),
    checker(
      "scripts/check-native-live-evidence-session.ps1", "lockwire/test/session",
      3,
    ),
    generator(
      "scripts/native-live-evidence-session.ps1", "lockwire/test/session",
    ),
    checker(
      "scripts/check-native-live-evidence-handoff-plan.ps1", "lockwire/test/handoff",
      3,
    ),
    generator(
      "scripts/native-live-evidence-handoff-plan.ps1", "lockwire/test/handoff",
    ),
    runner(
      "scripts/run-native-live-evidence-handoff.ps1", "lockwire/test/handoff_run",
    ),
    checker(
      "scripts/check-bottom-layer-live-verification-kit.ps1", "lockwire/test/verification_kit",
      4,
    ),
    generator(
      "scripts/bottom-layer-live-verification-kit.ps1", "lockwire/test/verification_kit",
    ),
    checker(
      "scripts/check-bottom-layer-live-evidence-completion.ps1", "lockwire/test/completion",
      4,
    ),
    generator(
      "scripts/bottom-layer-live-evidence-completion.ps1", "lockwire/test/completion",
    ),
    checker(
      "scripts/check-bottom-layer-live-evidence-request.ps1", "lockwire/test/request",
      3,
    ),
    generator(
      "scripts/bottom-layer-live-evidence-request.ps1", "lockwire/test/request",
    ),
    checker(
      "scripts/check-bottom-layer-live-evidence-transcript.ps1", "lockwire/test/transcript",
      4,
    ),
    generator(
      "scripts/bottom-layer-live-evidence-transcript-template.ps1", "lockwire/test/transcript",
    ),
    checker(
      "scripts/check-bottom-layer-live-evidence-intake-closeout.ps1", "lockwire/test/intake_closeout",
      4,
    ),
    generator(
      "scripts/bottom-layer-live-evidence-intake-closeout.ps1", "lockwire/test/intake_closeout",
    ),
  ]
}

///|
pub fn d77_required_script_paths() -> Array[String] {
  [
    "scripts/run-native.ps1", "scripts/run-linux.ps1", "scripts/run-stm32.ps1", "scripts/provider-harness-run-plan.ps1",
    "scripts/provider-harness-exec.ps1", "scripts/check-provider-harness-handoff-manifest.ps1",
    "scripts/provider-harness-handoff-manifest.ps1", "scripts/check-multitarget-link-evidence-handoff-suite.ps1",
    "scripts/multitarget-link-evidence-handoff-suite.ps1", "scripts/check-link-readiness-handoff-target-plan.ps1",
    "scripts/link-readiness-handoff-target-plan.ps1", "scripts/check-native-live-evidence-plan.ps1",
    "scripts/native-live-evidence-plan.ps1", "scripts/check-threadx-board-evidence-summary.ps1",
    "scripts/threadx-board-evidence-summary-template.ps1", "scripts/check-threadx-board-evidence-handoff-plan.ps1",
    "scripts/threadx-board-evidence-handoff-plan.ps1", "scripts/check-native-preflight-manifest.ps1",
    "scripts/native-live-preflight.ps1", "scripts/native-readiness-gate.ps1", "scripts/m5-native-wasm-diff.ps1",
    "scripts/check-native-pcap-artifact.ps1", "scripts/check-native-pcap-tshark.ps1",
    "scripts/check-native-stub-catalog.ps1", "scripts/check-package-boundaries.ps1",
    "scripts/check-native-live-evidence-bundle.ps1", "scripts/native-live-evidence-bundle.ps1",
    "scripts/run-native-live-evidence-bundle.ps1", "scripts/check-native-live-evidence-guarded-run.ps1",
    "scripts/check-native-live-evidence-session.ps1", "scripts/native-live-evidence-session.ps1",
    "scripts/check-native-live-evidence-handoff-plan.ps1", "scripts/native-live-evidence-handoff-plan.ps1",
    "scripts/run-native-live-evidence-handoff.ps1", "scripts/check-bottom-layer-live-verification-kit.ps1",
    "scripts/bottom-layer-live-verification-kit.ps1", "scripts/check-bottom-layer-live-evidence-completion.ps1",
    "scripts/bottom-layer-live-evidence-completion.ps1", "scripts/check-bottom-layer-live-evidence-request.ps1",
    "scripts/bottom-layer-live-evidence-request.ps1", "scripts/check-bottom-layer-live-evidence-transcript.ps1",
    "scripts/bottom-layer-live-evidence-transcript-template.ps1", "scripts/check-bottom-layer-live-evidence-intake-closeout.ps1",
    "scripts/bottom-layer-live-evidence-intake-closeout.ps1",
  ]
}

///|
pub fn d77_top_level_runner_paths() -> Array[String] {
  ["scripts/run-native.ps1", "scripts/run-linux.ps1", "scripts/run-stm32.ps1"]
}

///|
fn checker(
  script_path : String,
  owner : String,
  oracle_count : Int,
) -> ScriptMigrationDescriptor {
  {
    script_path,
    role: Checker,
    moonbit_owner_package: owner,
    moonbit_oracle_count: oracle_count,
    residuals: checker_residuals(),
    claims_live_evidence: false,
  }
}

///|
fn generator(script_path : String, owner : String) -> ScriptMigrationDescriptor {
  {
    script_path,
    role: Generator,
    moonbit_owner_package: owner,
    moonbit_oracle_count: 1,
    residuals: generator_residuals(),
    claims_live_evidence: false,
  }
}

///|
fn runner(script_path : String, owner : String) -> ScriptMigrationDescriptor {
  {
    script_path,
    role: Runner,
    moonbit_owner_package: owner,
    moonbit_oracle_count: 1,
    residuals: runner_residuals(),
    claims_live_evidence: false,
  }
}

///|
fn checker_residuals() -> Array[ScriptResidualKind] {
  [ReadFile, ComputeSha256, ExtractExternalFact, CollectArtifact]
}

///|
fn generator_residuals() -> Array[ScriptResidualKind] {
  [ExecuteCommand, CollectArtifact, ComputeSha256, ReadFile]
}

///|
fn runner_residuals() -> Array[ScriptResidualKind] {
  [ExecuteCommand, CollectArtifact, PermissionGate, LiveIoGate]
}

///|
fn count_missing_required_scripts(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for required in d77_required_script_paths() {
    if count_script_path(descriptors, required) != 1 {
      count += 1
    }
  }
  count
}

///|
fn count_duplicate_scripts(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if count_script_path(descriptors, descriptor.script_path) != 1 {
      count += 1
    }
  }
  count
}

///|
fn count_top_level_runners(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.role == Runner &&
      is_top_level_runner_path(descriptor.script_path) {
      count += 1
    }
  }
  count
}

///|
fn count_missing_top_level_runners(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for required in d77_top_level_runner_paths() {
    let mut matched = false
    for descriptor in descriptors {
      if descriptor.script_path == required && descriptor.role == Runner {
        matched = true
      }
    }
    if !matched {
      count += 1
    }
  }
  count
}

///|
fn is_top_level_runner_path(path : String) -> Bool {
  d77_top_level_runner_paths().any(fn(required) { required == path })
}

///|
fn count_missing_moonbit_owners(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.moonbit_owner_package == "" ||
      descriptor.moonbit_oracle_count <= 0 {
      count += 1
    }
  }
  count
}

///|
fn count_forbidden_script_oracles(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.residuals.any(fn(kind) { kind == CorrectnessOracle }) {
      count += 1
    }
  }
  count
}

///|
fn count_empty_residuals(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.residuals.length() == 0 {
      count += 1
    }
  }
  count
}

///|
fn count_live_evidence_claims(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.claims_live_evidence {
      count += 1
    }
  }
  count
}

///|
fn count_external_residuals(
  descriptors : ArrayView[ScriptMigrationDescriptor],
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    for residual in descriptor.residuals {
      if residual != CorrectnessOracle {
        count += 1
      }
    }
  }
  count
}

///|
fn count_script_path(
  descriptors : ArrayView[ScriptMigrationDescriptor],
  path : String,
) -> Int {
  let mut count = 0
  for descriptor in descriptors {
    if descriptor.script_path == path {
      count += 1
    }
  }
  count
}
