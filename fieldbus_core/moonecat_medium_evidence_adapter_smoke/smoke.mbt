///|
/// Provider-selected smoke for the MoonECAT medium evidence adapter.

///|
pub(all) struct MoonEcatMediumEvidenceAdapterSmokeReport {
  provider_id : String
  provider_kind : String
  source_covers_sixpack : Bool
  adapter_passes : Bool
  trace_event_count : Int
  conformance_passes : Bool
  live_claimed : Bool
} derive(Eq, Debug)

///|
pub fn run_moonecat_medium_evidence_adapter_smoke() -> MoonEcatMediumEvidenceAdapterSmokeReport {
  let source = @medium_evidence_slot.describe_medium_evidence()
  let adapter = @moonecat_medium_evidence_adapter.moonecat_medium_evidence_adapter_report(
    source,
  )
  {
    provider_id: source.provider_id,
    provider_kind: source.provider_kind,
    source_covers_sixpack: source.covers_sixpack(),
    adapter_passes: adapter.passes(),
    trace_event_count: adapter.trace_event_count,
    conformance_passes: adapter.conformance_passes,
    live_claimed: source.live_claimed || adapter.live_claimed,
  }
}
