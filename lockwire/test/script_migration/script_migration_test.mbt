///|
test "script migration ledger accepts the current no-live wrapper surface" {
  let report = d77_script_migration_report(d77_script_migration_descriptors())
  assert_true(report.passes())
  assert_eq(report.descriptor_count, report.required_script_count)
  assert_eq(report.top_level_runner_count, 3)
  assert_eq(report.missing_required_script_count, 0)
  assert_eq(report.forbidden_script_oracle_count, 0)
  assert_eq(report.accepted_assurance_claim_emission_count, 0)
  assert_false(report.live_io_evidence)
}

///|
test "script surface transition tracks wrappers without inventing evidence" {
  let report = d77_script_surface_transition_report(
    d77_required_script_paths(),
    d77_script_migration_descriptors(),
  )
  assert_true(report.passes())
  assert_eq(report.retained_top_level_runner_count, 3)
  assert_eq(report.accepted_assurance_claim_emission_count, 0)
  assert_false(report.final_collapse_complete)
}

///|
test "script migration rejects missing and unknown script facts" {
  let missing = d77_required_script_paths()
  ignore(missing.remove(missing.length() - 1))
  let missing_report = d77_script_surface_transition_report(
    missing,
    d77_script_migration_descriptors(),
  )
  assert_false(missing_report.passes())
  assert_eq(missing_report.missing_script_fact_count, 1)

  let unknown = d77_required_script_paths()
  unknown.push("scripts/unknown-self-proof.ps1")
  let unknown_report = d77_script_surface_transition_report(
    unknown,
    d77_script_migration_descriptors(),
  )
  assert_false(unknown_report.passes())
  assert_eq(unknown_report.unexpected_script_count, 1)
}

///|
test "script migration rejects correctness oracle and live claim in wrapper" {
  let correctness = d77_script_migration_descriptors()
  correctness[3] = {
    ..correctness[3],
    residuals: [ReadFile, CorrectnessOracle],
  }
  let correctness_report = d77_script_migration_report(correctness)
  assert_false(correctness_report.passes())
  assert_eq(correctness_report.forbidden_script_oracle_count, 1)

  let live = d77_script_migration_descriptors()
  live[3] = { ..live[3], emits_accepted_assurance_claim: true }
  let live_report = d77_script_migration_report(live)
  assert_false(live_report.passes())
  assert_eq(live_report.accepted_assurance_claim_emission_count, 1)
}

///|
test "thin runner summary accepts execute-and-collect without provider self proof" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json("run-native", "readiness"),
  )
  assert_true(report.passes())
  assert_eq(report.command_count, 1)
  assert_eq(report.artifact_count, 1)
  assert_eq(report.live_command_count, 0)
  assert_eq(report.live_device_command_count, 0)
  assert_false(report.live_io_evidence)
}

///|
test "thin runner summary rejects live command and malformed input" {
  let live = thin_runner_summary_policy_report_from_json(
    thin_runner_json("run-native", "readiness", live=true),
  )
  assert_false(live.passes())
  assert_eq(live.command_shape_failure_count, 1)
  let malformed = thin_runner_summary_policy_report_from_json("{")
  assert_false(malformed.passes())
  assert_eq(malformed.parse_error_count, 1)
}

///|
test "thin runner stdout and file facts bind exact collected bytes" {
  let json = thin_runner_json("run-native", "readiness")
  let stdout = thin_runner_summary_stdout_policy_report_from_json(json, [
    "thin_runner=run-native", "status=passed", "summary_path=C:/out/run-native-summary.json",
  ])
  assert_true(stdout.passes())
  let file_facts = thin_runner_summary_file_fact_policy_report_from_json(json, {
    command_stream_facts: [
      {
        command_name: "contract gate",
        stream: "stdout",
        path: "C:/out/command.stdout.txt",
        present: true,
        bytes: 4,
        sha256: "stdout-sha",
      },
      {
        command_name: "contract gate",
        stream: "stderr",
        path: "C:/out/command.stderr.txt",
        present: true,
        bytes: 0,
        sha256: "stderr-sha",
      },
    ],
    artifact_facts: [
      {
        label: "contract artifact",
        path: "C:/out/artifact.json",
        present: true,
        bytes: 8,
        sha256: "artifact-sha",
      },
    ],
  })
  assert_true(file_facts.passes())
}

///|
test "thin runner suite requires exactly native linux and stm32 summaries" {
  let evidence = [
    thin_runner_evidence("run-native", "readiness"),
    thin_runner_evidence("run-linux", "target-handoff"),
    thin_runner_evidence("run-stm32", "threadx-board-handoff"),
  ]
  let report = thin_runner_summary_suite_policy_report(evidence)
  assert_true(report.passes())
  let duplicate = evidence.copy()
  duplicate.push(evidence[0])
  assert_false(thin_runner_summary_suite_policy_report(duplicate).passes())
}

///|
fn thin_runner_evidence(
  runner : String,
  profile : String,
) -> ThinRunnerSummaryEvidence {
  {
    summary_json: thin_runner_json(runner, profile),
    stdout_lines: [
      "thin_runner=\{runner}",
      "status=passed",
      "summary_path=C:/out/\{runner}-summary.json",
    ],
    file_facts: {
      command_stream_facts: [
        {
          command_name: "contract gate",
          stream: "stdout",
          path: "C:/out/command.stdout.txt",
          present: true,
          bytes: 4,
          sha256: "stdout-sha",
        },
        {
          command_name: "contract gate",
          stream: "stderr",
          path: "C:/out/command.stderr.txt",
          present: true,
          bytes: 0,
          sha256: "stderr-sha",
        },
      ],
      artifact_facts: [
        {
          label: "contract artifact",
          path: "C:/out/artifact.json",
          present: true,
          bytes: 8,
          sha256: "artifact-sha",
        },
      ],
    },
  }
}

///|
fn thin_runner_json(
  runner : String,
  profile : String,
  live? : Bool = false,
) -> String {
  "{\"schema\":\"lockwire.thin-runner.v1\"," +
  "\"runner\":\"\{runner}\"," +
  "\"profile\":\"\{profile}\"," +
  "\"status\":\"passed\"," +
  "\"workspace_root\":\"C:/workspace\"," +
  "\"out_dir\":\"C:/out\"," +
  "\"script_boundary\":\"execute-and-collect\"," +
  "\"adds_correctness_oracle\":false," +
  "\"accepted_assurance_claim_emitted\":false," +
  "\"error\":\"\"," +
  "\"commands\":[{" +
  "\"name\":\"contract gate\"," +
  "\"exit_code\":0," +
  "\"args\":[\"--check\"]," +
  "\"stdout_path\":\"C:/out/command.stdout.txt\"," +
  "\"stdout_bytes\":4," +
  "\"stdout_sha256\":\"stdout-sha\"," +
  "\"stderr_path\":\"C:/out/command.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"stderr-sha\"," +
  "\"may_open_nic_when_run\":\{live}," +
  "\"may_open_device_when_run\":false}]," +
  "\"artifacts\":[{" +
  "\"label\":\"contract artifact\"," +
  "\"path\":\"C:/out/artifact.json\"," +
  "\"present\":true," +
  "\"bytes\":8," +
  "\"sha256\":\"artifact-sha\"}]}"
}
