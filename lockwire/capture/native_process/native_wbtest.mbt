///|
test "native process port rejects an unverifiable fixed tool before spawn" {
  let tool = try! @pcapng.HostToolIdentity::windows_dumpcap(
    absolute_path="C:\\isochronon-missing-tool\\dumpcap.exe",
    version="0.0.0",
    sha256="0000000000000000000000000000000000000000000000000000000000000000",
  )
  assert_true(!native_host_tool_identity_matches(tool))
  let filter = try! @pcapng.ProviderCaptureFilterAsset::new(
    provider_id="fixture.provider",
    operation_id="inspect-bus-identity",
    asset_id="fixture-filter-v1",
    canonical_bpf="ether broadcast",
  )
  let plan = try! @pcapng.DumpcapCapturePlan::new(
    tool~,
    policy=try! @pcapng.PcapngCapturePolicy::verification_target(
      "\\Device\\NPF_{11111111-2222-3333-4444-555555555555}",
    ),
    capture_filter=filter,
  )
  let port = NativeHostProcessPort::new()
  try
    @pcapng.HostProcessPort::spawn(
      port,
      plan.request(
        @clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="native-monotonic"),
          ns=9223372036854775807L,
        ),
      ),
    )
  catch {
    @pcapng.InvalidProcessPlan(_) => ()
    error => fail("unexpected native process rejection: \{Repr(error)}")
  } noraise {
    _ => fail("native process adapter accepted an unverifiable executable")
  }
}
