///|
test "production vocabulary accepts protocol neutral source" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/runtime/runtime.mbt",
      content: "pub fn backend_catalog() -> Unit { () }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "lockwire/runtime/pkg.generated.mbti",
      content: "pub fn backend_catalog() -> Unit",
      generated_interface_required: true,
      generated_interface_present: true,
    },
    {
      path: "lockwire/pkg.generated.mbti",
      content: neutral_root_interface(),
      generated_interface_required: true,
      generated_interface_present: true,
    },
  ])
  assert_true(report.passes())
  assert_eq(report.production_source_count, 3)
  assert_eq(report.violation_count, 0)
  assert_eq(report.generated_interface_requirement_count, 2)
  assert_eq(report.missing_generated_interface_count, 0)
  assert_eq(report.root_facade_interface_count, 1)
  assert_eq(report.root_facade_structural_violation_count, 0)
}

///|
test "production vocabulary rejects provider and protocol names" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/sim/fixture.mbt",
      content: "fn profinet_fixture { println(\"EtherCAT WKC\") }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "lockwire/pkg.generated.mbti",
      content: neutral_root_interface(),
      generated_interface_required: true,
      generated_interface_present: true,
    },
  ])
  assert_false(report.passes())
  assert_eq(report.violation_count, 3)
  assert_eq(report.violation_paths, ["lockwire/sim/fixture.mbt"])
}

///|
test "production vocabulary narrowly exempts tests and evidence tooling" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/sim/sim_test.mbt",
      content: "test { inspect(\"PROFINET EtherCAT\") }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "lockwire/test/verification_kit/verification_kit.mbt",
      content: "let provider = \"moonecat\"",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "lockwire/core/core.mbt",
      content: "pub fn package_id() -> String { \"lockwire/core\" }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "lockwire/pkg.generated.mbti",
      content: neutral_root_interface(),
      generated_interface_required: true,
      generated_interface_present: true,
    },
  ])
  assert_true(report.passes())
  assert_eq(report.production_source_count, 2)
  assert_eq(report.exempt_source_count, 2)
}

///|
test "production vocabulary fails closed without generated interfaces" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/core/core.mbt",
      content: "pub fn package_id() -> String { \"lockwire/core\" }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
  ])
  assert_false(report.passes())
  assert_eq(report.generated_interface_requirement_count, 0)
  assert_eq(report.root_facade_interface_count, 0)
}

///|
test "production vocabulary rejects a missing required interface" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/pkg.generated.mbti",
      content: "",
      generated_interface_required: true,
      generated_interface_present: false,
    },
  ])
  assert_false(report.passes())
  assert_eq(report.missing_generated_interface_count, 1)
}

///|
test "root facade structural guard rejects fixtures and concrete imports" {
  let report = @package_boundary.lockwire_production_vocabulary_report([
    {
      path: "lockwire/pkg.generated.mbti",
      content: neutral_root_interface() +
      "\n  \"mokomoking2501/lockwire/live_transport\",\n" +
      "pub fn manual_smoke_fixture() -> Unit\n",
      generated_interface_required: true,
      generated_interface_present: true,
    },
  ])
  assert_false(report.passes())
  assert_true(report.root_facade_structural_violation_count >= 3)
  assert_eq(report.root_facade_structural_violation_paths, [
    "lockwire/pkg.generated.mbti",
  ])
}

///|
test "production vocabulary json parser fails closed" {
  let malformed = @package_boundary.lockwire_production_vocabulary_report_from_json(
    "{",
  )
  assert_false(malformed.passes())
  let report = @package_boundary.lockwire_production_vocabulary_report_from_json(
    "[{\"path\":\"lockwire/pkg.generated.mbti\",\"content\":\"package \\\"mokomoking2501/lockwire\\\"\\nimport {\\n  \\\"mokomoking2501/lockwire/capture/pcapng\\\",\\n  \\\"mokomoking2501/lockwire/clock\\\",\\n  \\\"mokomoking2501/lockwire/core\\\",\\n  \\\"mokomoking2501/lockwire/fault\\\",\\n  \\\"mokomoking2501/lockwire/resource\\\",\\n  \\\"mokomoking2501/lockwire/runtime\\\",\\n  \\\"mokomoking2501/lockwire/scenario\\\",\\n  \\\"mokomoking2501/lockwire/sim\\\",\\n  \\\"mokomoking2501/lockwire/trace\\\",\\n}\",\"generated_interface_required\":true,\"generated_interface_present\":true}]",
  )
  assert_true(report.passes())
}

///|
fn valid_isoproject_vocabulary_sources() -> Array[LockwireProductionSource] {
  [
    {
      path: "isoproject/pkg.generated.mbti",
      content: "ProjectDocument ProjectInspection ActivatedProjectRevision RunnableRevision RunProfilePlan RunnerAssignment",
      generated_interface_required: true,
      generated_interface_present: true,
    },
    {
      path: "isoproject/storage/storage.mbt",
      content: "pub(open) trait ProjectRevisionStore\n" +
      "pub(open) trait RunJournalStore\n" +
      "pub(open) trait ArtifactStore\n",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "isoproject/storage/filesystem.mbt",
      content: "pub(open) trait StorageFileSystem\n",
      generated_interface_required: false,
      generated_interface_present: true,
    },
    {
      path: "isoproject/model/model.mbt",
      content: "pub struct ProjectDocument { priv name : String }",
      generated_interface_required: false,
      generated_interface_present: true,
    },
  ]
}

///|
test "IsoProject vocabulary fixes root facade and exactly three persistent ports" {
  let report = @package_boundary.isoproject_production_vocabulary_report(
    valid_isoproject_vocabulary_sources(),
  )
  assert_true(report.passes())
  assert_eq(report.root_facade_interface_count, 1)
  assert_eq(report.persistent_trait_count, 3)
  assert_eq(report.persistent_trait_shape_violation_count, 0)
}

///|
test "IsoProject vocabulary rejects retired model and a fourth persistent port" {
  let sources = valid_isoproject_vocabulary_sources()
  sources[1] = {
    path: "isoproject/storage/storage.mbt",
    content: "pub(open) trait ProjectRevisionStore\n" +
    "pub(open) trait RunJournalStore\n" +
    "pub(open) trait ArtifactStore\n" +
    "pub(open) trait ExtraStore\n",
    generated_interface_required: false,
    generated_interface_present: true,
  }
  sources.push({
    path: "isoproject/model/retired.mbt",
    content: "pub struct RuntimeProfile { lockwire_backend : String, observation_source_id : String }",
    generated_interface_required: false,
    generated_interface_present: true,
  })
  let report = @package_boundary.isoproject_production_vocabulary_report(
    sources,
  )
  assert_false(report.passes())
  assert_eq(report.persistent_trait_shape_violation_count, 1)
  assert_eq(report.retired_surface_violation_count, 3)
}

///|
test "IsoProject vocabulary rejects a domain store hidden beside filesystem capability" {
  let sources = valid_isoproject_vocabulary_sources()
  sources[2] = {
    path: "isoproject/storage/filesystem.mbt",
    content: "pub(open) trait StorageFileSystem\n" +
    "pub(open) trait HiddenDomainStore\n",
    generated_interface_required: false,
    generated_interface_present: true,
  }
  let report = @package_boundary.isoproject_production_vocabulary_report(
    sources,
  )
  assert_false(report.passes())
  assert_eq(report.persistent_trait_count, 3)
  assert_eq(report.persistent_trait_shape_violation_count, 1)
}

///|
fn neutral_root_interface() -> String {
  "package \"mokomoking2501/lockwire\"\n" +
  "import {\n" +
  "  \"mokomoking2501/lockwire/capture/pcapng\",\n" +
  "  \"mokomoking2501/lockwire/clock\",\n" +
  "  \"mokomoking2501/lockwire/core\",\n" +
  "  \"mokomoking2501/lockwire/fault\",\n" +
  "  \"mokomoking2501/lockwire/resource\",\n" +
  "  \"mokomoking2501/lockwire/runtime\",\n" +
  "  \"mokomoking2501/lockwire/scenario\",\n" +
  "  \"mokomoking2501/lockwire/sim\",\n" +
  "  \"mokomoking2501/lockwire/trace\",\n" +
  "}\n" +
  "pub fn package_ids() -> Array[String]\n"
}
