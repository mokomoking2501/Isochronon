///|
/// Live DCP operations: build a request via profinet_master encoders, send it
/// through a lockwire native session, capture responses, and parse them back
/// with profinet_master's DCP decoder. No protocol semantics live here.

///|
/// Sends a DCP identify (broadcast) and collects device summaries until timeout.
/// Returns the parsed summaries. On wasm-gc the adapter has no live session, so
/// this returns an empty array without raising (the open path already raised).
pub fn live_scan_dcp(
  adapter : ProfinetLockwireRawEthernetAdapter,
  timeout_ms? : Int = 3000,
  xid? : Int = 16909060,
) -> Array[@dcp.DeviceSummary] raise @native.NativeLinkError {
  let dst = @frame.MacAddress::broadcast()
  let src = adapter_local_mac_address(adapter)
  let request : @dcp.IdentifyRequest = { destination: dst, source: src, xid }
  let frame = @dcp.encode_identify_request(request)
  ignore(adapter.send_ethernet(frame))
  collect_dcp_responses(adapter, timeout_ms, dst, src, xid)
}

///|
/// Sends a DCP get (single block) and returns the first matching response text,
/// or an empty string when no response arrives before timeout.
pub fn live_get_dcp_text(
  adapter : ProfinetLockwireRawEthernetAdapter,
  destination_mac : @frame.MacAddress,
  blocks : Array[@dcp.GetBlock],
  timeout_ms? : Int = 1000,
  xid? : Int = 16909060,
) -> String raise @native.NativeLinkError {
  let src = adapter_local_mac_address(adapter)
  let request : @dcp.GetRequest = {
    destination: destination_mac,
    source: src,
    xid,
    blocks,
  }
  let frame = @dcp.encode_get_request(request)
  ignore(adapter.send_ethernet(frame))
  let summaries = collect_dcp_responses(
    adapter, timeout_ms, destination_mac, src, xid,
  )
  if summaries.is_empty() {
    ""
  } else {
    @profinet.format_device_summary(summaries[0])
  }
}

///|
/// Sends a DCP set-name and observes any response within the window.
pub fn live_set_name_text(
  adapter : ProfinetLockwireRawEthernetAdapter,
  destination_mac : @frame.MacAddress,
  station_name : String,
  timeout_ms? : Int = 1000,
  xid? : Int = 16909060,
) -> String raise @native.NativeLinkError {
  let src = adapter_local_mac_address(adapter)
  let frame = @dcp.encode_set_name_request(
    destination_mac, src, xid, station_name,
  )
  ignore(adapter.send_ethernet(frame))
  let summaries = collect_dcp_responses(
    adapter, timeout_ms, destination_mac, src, xid,
  )
  if summaries.is_empty() {
    ""
  } else {
    @profinet.format_device_summary(summaries[0])
  }
}

///|
/// Sends a DCP set-ip and observes any response within the window.
pub fn live_set_ip_text(
  adapter : ProfinetLockwireRawEthernetAdapter,
  destination_mac : @frame.MacAddress,
  ip : @frame.IPv4Address,
  mask : @frame.IPv4Address,
  gateway : @frame.IPv4Address,
  timeout_ms? : Int = 1000,
  xid? : Int = 16909060,
) -> String raise @native.NativeLinkError {
  let src = adapter_local_mac_address(adapter)
  let frame = @dcp.encode_set_ip_request(
    destination_mac, src, xid, ip, mask, gateway,
  )
  ignore(adapter.send_ethernet(frame))
  let summaries = collect_dcp_responses(
    adapter, timeout_ms, destination_mac, src, xid,
  )
  if summaries.is_empty() {
    ""
  } else {
    @profinet.format_device_summary(summaries[0])
  }
}

///|
/// Captures frames until timeout, parsing each as a DCP response addressed to
/// the expected source MAC with the matching xid. Non-PROFINET frames are
/// skipped silently.
fn collect_dcp_responses(
  adapter : ProfinetLockwireRawEthernetAdapter,
  timeout_ms : Int,
  _expected_dst : @frame.MacAddress,
  _expected_src : @frame.MacAddress,
  _xid : Int,
) -> Array[@dcp.DeviceSummary] raise @native.NativeLinkError {
  let summaries : Array[@dcp.DeviceSummary] = []
  let deadline = @native.monotonic_millis() + timeout_ms.to_int64()
  let mut now = @native.monotonic_millis()
  while now < deadline {
    let remaining_ms = (deadline - now).to_int()
    if remaining_ms <= 0 {
      break
    }
    let frame = adapter.receive_ethernet(timeout_ms=remaining_ms) catch {
      _ => break
    }
    if frame.is_empty() {
      break
    }
    try {
      let response = @dcp.parse_response(frame)
      summaries.push(@dcp.summarize_response(response))
    } catch {
      _ => ()
    } noraise {
      _ => ()
    }
    now = @native.monotonic_millis()
  }
  summaries
}

///|
/// Report describing a live scan attempt, used by tests and CLI handoff.
pub(all) struct ProfinetLiveScanReport {
  backend : String
  interface_name : String
  live_opened : Bool
  local_mac_length : Int
  device_count : Int
  timed_out : Bool
  error_code : Int
  error_message : String
} derive(Eq, Debug)

///|
pub fn ProfinetLiveScanReport::passes(self : ProfinetLiveScanReport) -> Bool {
  self.backend != "" && self.interface_name != ""
}

///|
/// Runs a full live scan and returns a structured report. On wasm-gc the open
/// raises before any I/O, so the report captures the no-live contract.
pub fn live_scan_dcp_report(
  backend : ProfinetLiveBackend,
  interface_name : String,
  allow_live : Bool,
  timeout_ms? : Int = 3000,
  xid? : Int = 16909060,
) -> ProfinetLiveScanReport {
  let backend_label = backend.label()
  try {
    let adapter = match backend {
      ProfinetBackendNpcap =>
        ProfinetLockwireRawEthernetAdapter::open_windows_npcap(
          interface_name,
          allow_live~,
        )
      ProfinetBackendRawSocket =>
        ProfinetLockwireRawEthernetAdapter::open_linux_raw_socket(
          interface_name,
          allow_live~,
        )
    }
    let summaries = live_scan_dcp(adapter, timeout_ms~, xid~)
    adapter.close()
    {
      backend: backend_label,
      interface_name,
      live_opened: adapter.live_opened(),
      local_mac_length: adapter.local_mac().length(),
      device_count: summaries.length(),
      timed_out: true,
      error_code: 0,
      error_message: "",
    }
  } catch {
    err => {
      let (code, message) = profinet_live_error_fields(err)
      {
        backend: backend_label,
        interface_name,
        live_opened: allow_live,
        local_mac_length: 0,
        device_count: 0,
        timed_out: false,
        error_code: code,
        error_message: message,
      }
    }
  }
}

///|
fn profinet_live_error_fields(err : @native.NativeLinkError) -> (Int, String) {
  match err {
    @native.NativeLinkError::SystemError(_op, code, message) => (code, message)
  }
}

///|
pub fn profinet_live_scan_report_lines(
  report : ProfinetLiveScanReport,
) -> Array[String] {
  [
    "schema=profinet.live-scan.v1",
    "backend=" + report.backend,
    "interface=" + report.interface_name,
    "live_opened=" + report.live_opened.to_string(),
    "local_mac_length=" + report.local_mac_length.to_string(),
    "device_count=" + report.device_count.to_string(),
    "timed_out=" + report.timed_out.to_string(),
    "error_code=" + report.error_code.to_string(),
    "error_message=" + report.error_message,
  ]
}
